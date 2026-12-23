import json
import os
import sqlite3
import time

from concurrent.futures import ThreadPoolExecutor, as_completed
from pyspark.sql.types import StructType, StructField, StringType
from pyspark.errors import *
from datetime import datetime
from pathlib import Path
from pprint import pprint
import re
from typing import Any, Iterable

import pandas as pd
import requests

__DB_NAME = "tcgdex.db"
if os.path.exists(__DB_NAME):
    Path(__DB_NAME).unlink()
DB_PATH = Path(__DB_NAME)
API_PATH = {
    "cards": "https://api.tcgdex.net/v2/en/cards",
    "sets": "https://api.tcgdex.net/v2/en/sets",
    "series": "https://api.tcgdex.net/v2/en/series",
    "types": "https://api.tcgdex.net/v2/en/types",
    "retreats": "https://api.tcgdex.net/v2/en/retreats",
    "rarities": "https://api.tcgdex.net/v2/en/rarities",
    "illustrators": "https://api.tcgdex.net/v2/en/illustrators",
    "hps": "https://api.tcgdex.net/v2/en/hps",
    "categories": "https://api.tcgdex.net/v2/en/categories",
    "dexids": "https://api.tcgdex.net/v2/en/dexids",
    "energytypes": "https://api.tcgdex.net/v2/en/energytypes",
    "regulationmarks": "https://api.tcgdex.net/v2/en/regulationmarks",
    "stages": "https://api.tcgdex.net/v2/en/stages",
    "suffixes": "https://api.tcgdex.net/v2/en/suffixes",
    "trainertypes": "https://api.tcgdex.net/v2/en/trainertypes",
    "variants": "https://api.tcgdex.net/v2/en/variants",
}

SESSION = requests.Session()
SESSION.headers.update({"User-Agent": "tcgdex-sqlite-importer/1.0"})


def get_json(url: str, retries: int = 5) -> Any:
    """GET JSON with basic retry/backoff."""
    last_error = None

    for attempt in range(1, retries + 1):
        try:
            response = SESSION.get(url, timeout=30)
            response.raise_for_status()
            return response.json()
        except (requests.RequestException, json.JSONDecodeError) as exc:
            last_error = exc
            sleep_for = min(2**attempt, 30)
            print(f"Retry {attempt}/{retries} for {url}: {exc}; sleeping {sleep_for}s")
            
            for i in range(sleep_for):
                print(sleep_for - i, end="... ")
                time.sleep(1)
            
            print()
        except Exception as e:
            last_error = e

    raise RuntimeError(f"Failed to fetch {url}: {last_error}")


__DB_IS_CREATED: bool = False


def create_database(conn: sqlite3.Connection) -> None:
    """Create the database

    arg:
        - conn (sqlite3.Connection): connection object with which we execute the SQL DDL of the database.
    """
    global __DB_IS_CREATED
    if __DB_IS_CREATED:
        return
    __DB_IS_CREATED = True

    nb_path = dbutils.notebook.entry_point.getDbutils().notebook().getContext().notebookPath().get()
    # nb_path looks like: /Users/you@company.com/my_notebook
    notebook_dir = "/Workspace" + "/".join(nb_path.split("/")[:-1])
    print(notebook_dir)
    sql_file = os.path.join(notebook_dir, "init.sql")
    print(sql_file)
    if not os.path.exists(sql_file):
        raise Exception("Path to SQL file to create the database does not exist")

    with open(sql_file) as f:
        conn.executescript(" ".join([l.strip() for l in f.readlines()]))
        # conn.executescript("""
            
        #     """)
        conn.commit()


def import_simple_list(
    conn: sqlite3.Connection,
    endpoint_key: str,
    table_name: str,
) -> None:
    values = get_json(API_PATH[endpoint_key])

    # Some endpoints return objects or lists; normalize to a list of names.
    if isinstance(values, dict):
        values = list(values.keys())
    elif not isinstance(values, list):
        raise ValueError(f"Unexpected response from {endpoint_key}: {type(values)}")

    rows = [(str(value),) for value in values]
    conn.executemany(
        f"INSERT OR IGNORE INTO {table_name} (name) VALUES (?)",
        rows,
    )
    conn.commit()
    print(f"Imported {len(rows)} {endpoint_key}")


def import_series(conn: sqlite3.Connection) -> None:
    series_list = get_json(API_PATH["series"])

    for serie in series_list:
        conn.execute(
            """
            INSERT INTO Serie(id, name, logo)
            VALUES (?, ?, ?)
            ON CONFLICT(id) DO UPDATE SET
                name = excluded.name,
                logo = excluded.logo;
            """,
            (
                serie["id"],
                serie["name"],
                serie.get("logo"),
            ),
        )

    conn.commit()
    print(f"Imported {len(series_list)} series")


def import_sets(conn: sqlite3.Connection) -> None:
    sets_list = get_json(API_PATH["sets"])

    for card_set in sets_list:
        serie = card_set.get("serie") or {}
        card_count = card_set.get("cardCount") or {}
        legal = card_set.get("legal") or {}

        conn.execute(
            """
            INSERT INTO _Set(
                id, name, series_id, release_date,
                card_count_total, card_count_official,
                card_count_reverse, card_count_holo,
                card_count_first_edition,
                logo, symbol,
                legal_standard, legal_expanded
            )
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(id) DO UPDATE SET
                name = excluded.name,
                series_id = excluded.series_id,
                release_date = excluded.release_date,
                card_count_total = excluded.card_count_total,
                card_count_official = excluded.card_count_official,
                card_count_reverse = excluded.card_count_reverse,
                card_count_holo = excluded.card_count_holo,
                card_count_first_edition = excluded.card_count_first_edition,
                logo = excluded.logo,
                symbol = excluded.symbol,
                legal_standard = excluded.legal_standard,
                legal_expanded = excluded.legal_expanded;
            """,
            (
                card_set["id"],
                card_set["name"],
                serie.get("id"),
                card_set.get("releaseDate"),
                card_count.get("total"),
                card_count.get("official"),
                card_count.get("reverse"),
                card_count.get("holo"),
                card_count.get("firstEd"),
                card_set.get("logo"),
                card_set.get("symbol"),
                int(legal.get("standard", False)),
                int(legal.get("expanded", False)),
            ),
        )

    conn.commit()
    print(f"Imported {len(sets_list)} sets")


def get_all_card_briefs() -> list[dict[str, Any]]:
    """Fetch every card brief using pagination."""
    cards: list[dict[str, Any]] = []
    page = 1
    page_size = 1000

    while True:
        url = (
            f"{API_PATH['cards']}"
            f"?pagination:page={page}&pagination:itemsPerPage={page_size}"
        )
        batch = get_json(url)

        if not isinstance(batch, list):
            raise ValueError(f"Unexpected cards response on page {page}: {type(batch)}")

        if not batch:
            break

        cards.extend(batch)
        print(f"Fetched card briefs: {len(cards)}")

        if len(batch) < page_size:
            break

        page += 1

    return cards


def fetch_card_details(card_id: str) -> dict[str, Any]:
    return get_json(f"{API_PATH['cards']}/{card_id}")


def import_cards(conn: sqlite3.Connection, workers: int = 8) -> None:
    briefs = get_all_card_briefs()
    card_ids = [brief["id"] for brief in briefs]
    print(f"Found {len(card_ids)} cards; fetching full details...")

    inserted = 0

    def worker(card_id: str):
        # Small delay reduces the chance of rate limiting.
        time.sleep(0.05)
        return fetch_card_details(card_id)

    with ThreadPoolExecutor(max_workers=workers) as executor:
        futures = {executor.submit(worker, card_id): card_id for card_id in card_ids}

        for index, future in enumerate(as_completed(futures), start=1):
            card_id = futures[future]

            try:
                card = future.result()
            except Exception as exc:
                print(f"Failed card {card_id}: {exc}")
                continue

            try:
                conn.execute(
                    """
                    INSERT INTO Card(
                        id, name, image, category,
                        set_id, localId, rarity, illustrator, 
                        updated, regulationMark, cardCountOfficial, cardCountTotal,
                        stage
                    )
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(id) DO UPDATE SET
                        name = excluded.name,
                        image = excluded.image,
                        category = excluded.category,
                        set_id = excluded.set_id,
                        localId = excluded.localId,
                        rarity = excluded.rarity,
                        illustrator = excluded.illustrator,
                        updated = excluded.updated,
                        regulationMark = excluded.regulationMark,
                        cardCountOfficial = excluded.cardCountOfficial,
                        cardCountTotal = excluded.cardCountTotal,
                        stage = excluded.stage;
                    """,
                    (
                        card.get("id", "null"),
                        card.get("name", "no name"),
                        card.get("image", "no image"),
                        card.get("category", "no category"),
                        card.get("set", dict()).get("id", "no set"),
                        card.get("localId"),
                        card.get("rarity", "No rarity sated"),
                        card.get("illustrator", "no illustration => no illustrator"),
                        card.get("updated", datetime.now()),
                        card.get("regulationMark", "No regulation"),
                        card.get("set", dict()).get("cardCount", dict()).get("official", -1),
                        card.get("set", dict()).get("cardCount", dict()).get("total", -1),
                        card.get("stage", "null"),
                    )
                )

                if card.get("category") == "Pokemon":
                    conn.execute(
                        """
                            INSERT INTO PokemonCard(
                                card_id, dex_id, hp, types,
                                evolveForm, description, level, stage
                            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                            ON CONFLICT(card_id) DO UPDATE SET
                                dex_id = excluded.dex_id,
                                hp = excluded.hp,
                                types = excluded.types,
                                evolveForm = excluded.evolveForm,
                                description = excluded.description,
                                level = excluded.level,
                                stage = excluded.stage;
                        """,
                        (
                            card.get("id", "null"),
                            card.get("dexId", [-1])[0],
                            card.get("hp", -1),
                            "_".join(card.get("types", ["unknown"])),
                            card.get("evolveForm", "null"),
                            card.get("description", "no description"),
                            card.get("level", -1),
                            card.get("stage", "null"),
                        )
                    )

                    if (item := card.get("item", dict())) != None:
                        conn.execute(
                            """
                                INSERT INTO Item(card_id, name, effect) VALUES (?, ?, ?)
                                ON CONFLICT(card_id) DO UPDATE SET
                                    name = excluded.name,
                                    effect = excluded.effect;
                            """,
                            (
                                card.get("id"),
                                item.get("name", "Nameless item"),
                                item.get("effect", "No effect"),
                            )
                        )

                    for attack in card.get("attacks", []):
                        conn.execute(
                            """
                                INSERT INTO Attacks(cost, effect, name, damage) VALUES (?, ?, ?, ?)
                            """,
                            (
                                ", ".join(attack.get("cost", [])),
                                attack.get("effect"),
                                attack.get("name", "Nameless attack"),
                                attack.get("damage"),
                            )
                        )
                        attack_id = conn.execute(
                            "SELECT last_insert_rowid()"
                        ).fetchone()[0]

                        conn.execute(
                            """
                                INSERT INTO PokemonAttack(card_id, attack_id) VALUES (?, ?)
                            """,
                            (
                                card.get("id"),
                                attack_id,
                            )
                        )

                    if (resistance := card.get("resistance")) != None:
                        conn.execute(
                            "INSERT INTO Resistance(type, effect) VALUES (?, ?)",
                            (
                                resistance[0].get("type"),
                                resistance[0].get("effect"),
                            )
                        )
                        resistance_id = conn.execute(
                            "SELECT last_insert_rowid()"
                        ).fetchone()[0]

                        conn.execute(
                            "UPDATE PokemonCard SET resistance = ? WHERE card_id = ?",
                            (
                                resistance_id,
                                card.get("id"),
                            )
                        )

                    if (weaknesses := card.get("weakness")) != None:
                        for weakness in weaknesses:
                            conn.execute(
                                "INSERT INTO Weakness(type, effect) VALUES (?, ?)",
                                (
                                    weakness.get("type"),
                                    weakness.get("value"),
                                )
                            )
                            weakness_id = conn.execute(
                                "SELECT last_insert_rowid()"
                            ).fetchone()[0]

                            conn.execute(
                                "UPDATE PokemonCard SET weakness = ? WHERE card_id = ?",
                                (
                                    weakness_id,
                                    card.get("id"),
                                )
                            )

                elif card.get("category") == "Trainer":
                    conn.execute("""
                            INSERT INTO TrainerCard (card_id, trainerType, effect) VALUES (?, ?, ?)
                        """,
                        (   
                            card.get("id"),
                            card.get("type"),
                            card.get("effect")
                        )
                    )
                    
                elif card.get("category") == "Energy":
                    conn.execute("""
                            INSERT INTO EnergyType(basic, special) VALUES (?, ?)
                        """,
                        (
                            card.get("Basic", "No basic energy"),
                            card.get("Special", "No special energy")
                        )
                    )
                    
                    energyType_id = conn.execute(
                        "SELECT last_insert_rowid()"
                    ).fetchone()[0]
                    
                    conn.execute("""
                            INSERT INTO EnergyCard (card_id, energyType, effect) VALUES (?, ?, ?)
                        """,
                        (
                            card.get("id"),
                            energyType_id,
                            card.get("effect")
                        )
                    )
                    
                else:
                    print(f"Unknown card's category: {card.get("category")}")
                    continue
                
                if booster:= card.get("booster", dict()):
                    conn.execute("""
                            INSERT INTO Booster (name, logo, artwork_front, artwork_back, card_id) VALUES (?, ?, ?, ?, ?)
                        """,
                        (
                            booster.get("name"),
                            booster.get("logo"),
                            booster.get("artwork_front"),
                            booster.get("artwork_back"),
                            card.get("id")
                        )
                    )
                
                if variant:= card.get("variant"):
                    conn.execute("""
                            INSERT INTO Variant (normal, reverse, holo, first_edition, wPromo, card_id) VALUES (?, ?, ?, ?, ?, ?)
                        """,
                        (
                            variant.get("normal"),
                            variant.get("reverse"),
                            variant.get("holo"),
                            variant.get("firstEdition"),
                            variant.get("wPromo"),
                            card.get("id")
                        )
                    )

                pricing: dict = card.get("pricing", dict())
                if pricing != None and pricing.get("cardmarket") != None:
                    cardMarket: dict = pricing.get("cardmarket", dict({}))
                    conn.execute("""
                            INSERT INTO CardMarketPricing 
                            (
                                updated, unit, avg, low, trend,
                                avg1, avg7, avg30, avgHolo, lowHolo,
                                trendHolo, avg1Holo, avg7Holo, avg30Holo
                            )
                            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                        (
                            cardMarket.get("updated"),
                            cardMarket.get("unit"),
                            cardMarket.get("avg"),
                            cardMarket.get("low"),
                            cardMarket.get("trend"),
                            cardMarket.get("avg1"),
                            cardMarket.get("avg7"),
                            cardMarket.get("avg30"),
                            cardMarket.get("avg-holo"),
                            cardMarket.get("low-holo"),
                            cardMarket.get("trend-holo"),
                            cardMarket.get("avg1-holo"),
                            cardMarket.get("avg7-holo"),
                            cardMarket.get("avg30-holo")
                        )
                    )
                    
                    cardMarketId = None
                    last_row_id = conn.execute(
                        "SELECT last_insert_rowid()"
                    ).fetchone()
                    if last_row_id is not None:
                        cardMarketId = last_row_id[0]
                    
                    tcg_player_pricing: dict = dict(pricing.get("tcgplayer", {}))
                    tcg_keys_value = {
                        k: tcg_player_pricing.get(k) for k in tcg_player_pricing.keys()
                    }
                    for tcg_key in tcg_player_pricing.keys():
                        if variant:= tcg_player_pricing.get(tcg_key) is not dict:
                            continue
                        conn.execute("""
                                INSERT INTO VariantInfo (lowPrice, midPrice, highPrice, marketPrice, directLowPrice)
                                VALUES (?, ?, ?, ?, ?)
                            """,
                            (
                                variant.get("lowPrice"),
                                variant.get("midPrice"),
                                variant.get("highPrice"),
                                variant.get("marketPrice"),
                                variant.get("directLowPrice"),
                            )
                        )
                        
                        tcg_value = conn.execute(
                            "SELECT last_insert_rowid()"
                        ).fetchone()[0]

                        tcg_keys_value["tcg_key"] = tcg_value
                    
                    conn.execute("""
                            INSERT INTO TCGPlayerPricing 
                            (
                                updated, unit, normal, holofoil,
                                reverseHolofoil, firstEdition, firstEditionHolofoil, unlimited,
                                unlimitedHolofoil
                            )
                            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                        (
                            tcg_keys_value.get(k) for k in tcg_keys_value.keys()
                        )
                    )

                    tcg = conn.execute(
                        "SELECT last_insert_rowid()"
                    ).fetchone()[0]
                    
                    conn.execute("""
                            INSERT INTO Pricing (card_id, tcg_player_pricing, card_market_pricing) VALUES (?, ?, ?)
                        """,
                        (
                            card.get("id"),
                            tcg,
                            cardMarketId
                        )
                    )

                conn.commit()
                inserted += 1

                if index % 250 == 0:
                    print(f"Imported {index}/{len(card_ids)} cards")

            except sqlite3.Error as exc:
                print(f"Database error for card {card_id}: {exc}")
                conn.rollback()
            except TypeError:
                continue

    print(f"Finished: imported/updated {inserted} cards")


def load_databricks():
    catalog, schema, volume = "workspace", "bronze", "data"

    # 1. Ensure schema and volume exist (safe to run every time)
    spark.sql(f"CREATE SCHEMA IF NOT EXISTS {catalog}.{schema}")
    spark.sql(f"CREATE VOLUME IF NOT EXISTS {catalog}.{schema}.{volume}")

    volume_dir = f"/Volumes/{catalog}/{schema}/{volume}"
    source = f"{volume_dir}/db.db"

    # 2. Fail clearly if the file isn't uploaded yet
    try:
        files = dbutils.fs.ls(volume_dir)
    except Exception:
        raise FileNotFoundError(f"Volume {volume_dir} is not accessible.")

    if not any(f.name == "db.db" for f in files):
        raise FileNotFoundError(
            f"db.db not found in {volume_dir}. Upload it first "
            f"(Catalog Explorer -> {catalog}.{schema}.{volume} -> Upload)."
        )
    
    # 3. Copy to driver-local disk, then read
    local_path = str(DB_PATH.absolute())
    dbutils.fs.cp(source, f"file:{local_path}")

    conn = sqlite3.connect(local_path)

    def to_spark_safe(df: pd.DataFrame) -> pd.DataFrame:
        df = df.copy()

        # one-time fix for the mixed-type column
        if "card_count_official" in df.columns:
            df["card_count_official"] = pd.to_numeric(
                df["card_count_official"], errors="coerce"
            ).astype("Int64")

        # then clean every remaining object/string column
        for col in df.columns:
            if df[col].dtype == "object" or df[col].dtype.name in ("string", "category"):
                df[col] = df[col].map(lambda x: None if pd.isna(x) else str(x))

        return df
    
    def safe_name(name: str) -> str:
        name = re.sub(r"[^0-9a-zA-Z_]", "_", name)
        if name[0].isdigit():
            name = "_" + name
        return name.lower()

    try:
        tables = pd.read_sql(
            "SELECT name FROM sqlite_master WHERE type='table'", conn
        )
        # spark.conf.set("spark.sql.execution.arrow.pyspark.enabled", "false")
        for table in tables["name"]:
            df = pd.read_sql(f'SELECT * FROM "{table}"', conn)

            try:
                if df.empty:
                    schema_obj = StructType([StructField(c, StringType(), True) for c in df.columns])
                    spark_df = spark.createDataFrame([], schema_obj)
                else:
                    spark_df = spark.createDataFrame(to_spark_safe(df))
                
                spark_df.write \
                    .mode("overwrite") \
                    .option("overwriteSchema", "true") \
                    .saveAsTable(f"`{catalog}`.`{schema}`.`{safe_name(table)}`")
                print(f"Table {table} written to {catalog}.{schema}.{table}")
            except PySparkValueError as e:
                print(f"Skipping table {table}: {e}")

    finally:
        conn.close()

def download_database(conn: sqlite3.Connection = sqlite3.connect(DB_PATH), connectionClose: func = None) -> None:

    import_series(conn)
    import_sets(conn)
    import_cards(conn, workers=8)

    load_databricks()

    if connnectionClose is not None:
        connectionClose()
    else:
        conn.close()


def main() -> None:
    conn = sqlite3.connect(DB_PATH)

    def close():
        conn.close()
        DB_PATH.unlink()

    try:
        create_database(conn)

        download_database(conn, close)

    except KeyboardInterrupt:
        close()

    except Exception as e:
        close()
        raise e


if __name__ == "__main__":
    main()
