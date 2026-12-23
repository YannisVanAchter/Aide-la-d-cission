import json
import sqlite3
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
from typing import Any, Iterable

# TODO: Create requirements.txt and place the requirements for request package with pip
import requests

DB_PATH = Path("tcgdex.db")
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
            sleep_for = min(2 ** attempt, 30)
            print(f"Retry {attempt}/{retries} for {url}: {exc}; sleeping {sleep_for}s")
            time.sleep(sleep_for)

    raise RuntimeError(f"Failed to fetch {url}: {last_error}")


def create_database(conn: sqlite3.Connection) -> None:
    conn.executescript(
        """
        PRAGMA foreign_keys = ON;

        CREATE TABLE Serie (
            id VARCHAR(10) PRIMARY KEY,
            name VARCHAR(255) NOT NULL,
            logo VARCHAR(255) NOT NULL
        );

        CREATE TABLE Set (
            id VARCHAR(10) PRIMARY KEY,
            name VARCHAR(255) NOT NULL,
            logo VARCHAR(255) NOT NULL,
            release_date DATE,
            series_id VARCHAR(10) NOT NULL,
            card_count_first_edition INTEGER,
            card_count_holo INTEGER,
            card_count_normal INTEGER,
            card_count_official INTEGER,
            card_count_reverse INTEGER,
            card_count_total INTEGER,
            symbol VARCHAR(255),
            legal_standard BOOLEAN,
            legal_expanded BOOLEAN,

            CONSTRAINT fk_series FOREIGN KEY (series_id) REFERENCES Serie(id)
        );

        CREATE TABLE Card (
            id VARCHAR(16) PRIMARY KEY,
            name VARCHAR(255) NOT NULL,
            image VARCHAR(255) NOT NULL,
            category VARCHAR(124) NOT NULL,
            set_id VARCHAR(10) NOT NULL,
            localId VARCHAR(8) NOT NULL,
            rarity VARCHAR(10) NOT NULL,
            illustrator VARCHAR(255) NOT NULL,
            updated DATETIME NOT NULL,
            regulationMark VARCHAR(1) NOT NULL,
            cardCountOfficial INTEGER NOT NULL,
            cardCountTotal INTEGER NOT NULL,
            stage VARCHAR(32) NOT NULL,

            CONSTRAINT fk_set FOREIGN KEY (set_id) REFERENCES Set(id)
        );

        CREATE TABLE PokemonCard (
            card_id VARCHAR(16) PRIMARY KEY,
            dex_id INTEGER NOT NULL,
            hp INTEGER NOT NULL,
            types VARCHAR(255) NOT NULL,
            evolveForm VARCHAR(255) NOT NULL,
            description VARCHAR(1024) NOT NULL,
            level INTEGER NOT NULL,
            stage VARCHAR(32) NOT NULL,
            
            FOREIGN KEY (card_id) REFERENCES Card(id)
        );

        CREATE TABLE Item (
            card_id VARCHAR(16) PRIMARY KEY,
            name VARCHAR(255) NOT NULL,
            effect VARCHAR(255) NOT NULL,

            FOREIGN KEY (card_id) REFERENCES PokemonCard(card_id)
        );

        CREATE TABLE Attacks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            cost VARCHAR(255) NOT NULL,
            effect VARCHAR(512) NOT NULL,
            name VARCHAR(255) NOT NULL,
            damage INTEGER,
        );

        CREATE TABLE PokemonAttack (
            card_id VARCHAR(16) NOT NULL,
            attack_id INTEGER NOT NULL,
            FOREIGN KEY (card_id) REFERENCES PokemonCard(card_id),
            FOREIGN KEY (attack_id) REFERENCES Attacks(id),

            UNIQUE (card_id, attack_id)
        );

        CREATE TABLE Resistance (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type VARCHAR(64) NOT NULL,
            effect VARCHAR(512) NOT NULL,
        );
        ALTER TABLE PokemonCard ADD COLUMN resistance INTEGER REFERENCES Resistance(id);

        CREATE TABLE Weakness (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type VARCHAR(64) NOT NULL,
            effect VARCHAR(512) NOT NULL,
            damage INTEGER,
        );
        ALTER TABLE PokemonCard ADD COLUMN weakness INTEGER REFERENCES Weakness(id);

        CREATE TABLE TrainerCard(
            card_id VARCHAR(16) PRIMARY KEY,
            trainerType VARCHAR(255) NOT NULL,
            effect VARCHAR(1024) NOT NULL,
            FOREIGN KEY (card_id) REFERENCES Card(id)
        );

        CREATE TABLE EnergyType (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            basic VARCHAR(255) NOT NULL,
            special VARCHAR(255) NOT NULL
        );

        CREATE TABLE EnergyCard(
            card_id VARCHAR(16) PRIMARY KEY,
            energyType INTEGER NOT NULL,
            effect VARCHAR(1024) NOT NULL,
            FOREIGN KEY (card_id) REFERENCES Card(id),
            FOREIGN KEY (energyType) REFERENCES EnergyType(id)
        );

        CREATE TABLE Booster (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name VARCHAR(255) NOT NULL,
            logo VARCHAR(255),
            artwork_front VARCHAR(255),
            artwork_back VARCHAR(255),
            card_id VARCHAR(16) NOT NULL,
            FOREIGN KEY (card_id) REFERENCES Card(id)
        );

        CREATE TABLE Variant (
            normal BOOLEAN NOT NULL,
            reverse BOOLEAN NOT NULL,
            holo BOOLEAN NOT NULL,
            first_edition BOOLEAN NOT NULL,
            card_id VARCHAR(16) NOT NULL,
            FOREIGN KEY (card_id) REFERENCES Card(id)
        );

        CREATE TABLE VariantInfo (
            id INTEEGER PRIMARY KEY AUTOINCREMENT,
            lowPrice INTEGER,
            midPrice INTEGER,
            highPrice INTEGER,
            marketPrice INTEGER,
            directLowPrice INTEGER
        );

        CREATE TABLE TCGPlayerPricing (
            
        );
        """
    )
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
        f"INSERT OR IGNORE INTO {table_name}(name) VALUES (?)",
        rows,
    )
    conn.commit()
    print(f"Imported {len(rows)} {endpoint_key}")


def import_series(conn: sqlite3.Connection) -> None:
    series_list = get_json(API_PATH["series"])

    for serie in series_list:
        conn.execute(
            """
            INSERT INTO series(id, name, logo)
            VALUES (?, ?, ?)
            ON CONFLICT(id) DO UPDATE SET
                name = excluded.name,
                logo = excluded.logo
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
            INSERT INTO sets(
                id, name, series_id, release_date,
                card_count_total, card_count_official,
                card_count_reverse, card_count_holo,
                card_count_first_edition,
                logo, symbol, tcg_online,
                legal_standard, legal_expanded
            )
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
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
                tcg_online = excluded.tcg_online,
                legal_standard = excluded.legal_standard,
                legal_expanded = excluded.legal_expanded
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
                card_set.get("tcgOnline"),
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


def normalize_card(card: dict[str, Any]) -> tuple[Any, ...]:
    variants = card.get("variants") or {}

    return (
        card["id"],
        str(card.get("localId", "")),
        card["name"],
        card["category"],
        card["set"]["id"],
        card.get("hp"),
        card.get("rarity"),
        card.get("illustrator"),
        card.get("image"),
        json.dumps(card.get("dexIds") or []),
        json.dumps(card.get("types") or []),
        card.get("evolveFrom"),
        card.get("description"),
        card.get("regulationMark"),
        card.get("stage"),
        card.get("suffix"),
        card.get("trainerType"),
        card.get("energyType"),
        card.get("retreat"),
        json.dumps(variants),
        card.get("updated"),
    )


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
                    INSERT INTO cards(
                        id, local_id, name, category, set_id,
                        hp, rarity, illustrator, image,
                        dex_ids, types, evolve_from, description,
                        regulation_mark, stage, suffix, trainer_type,
                        energy_type, retreat_cost, variants, updated
                    )
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(id) DO UPDATE SET
                        local_id = excluded.local_id,
                        name = excluded.name,
                        category = excluded.category,
                        set_id = excluded.set_id,
                        hp = excluded.hp,
                        rarity = excluded.rarity,
                        illustrator = excluded.illustrator,
                        image = excluded.image,
                        dex_ids = excluded.dex_ids,
                        types = excluded.types,
                        evolve_from = excluded.evolve_from,
                        description = excluded.description,
                        regulation_mark = excluded.regulation_mark,
                        stage = excluded.stage,
                        suffix = excluded.suffix,
                        trainer_type = excluded.trainer_type,
                        energy_type = excluded.energy_type,
                        retreat_cost = excluded.retreat_cost,
                        variants = excluded.variants,
                        updated = excluded.updated
                    """,
                    normalize_card(card),
                )

                # Normalize many-to-many Pokémon types.
                conn.execute(
                    "DELETE FROM card_card_types WHERE card_id = ?",
                    (card["id"],),
                )

                for card_type in card.get("types") or []:
                    conn.execute(
                        """
                        INSERT OR IGNORE INTO card_card_types(card_id, card_type)
                        VALUES (?, ?)
                        """,
                        (card["id"], card_type),
                    )

                conn.commit()
                inserted += 1

                if index % 250 == 0:
                    print(f"Imported {index}/{len(card_ids)} cards")

            except sqlite3.Error as exc:
                print(f"Database error for card {card_id}: {exc}")
                conn.rollback()

    print(f"Finished: imported/updated {inserted} cards")


def main() -> None:
    with sqlite3.connect(DB_PATH) as conn:
        create_database(conn)

        import_simple_list(conn, "categories", "categories")
        import_simple_list(conn, "types", "card_types")
        import_simple_list(conn, "rarities", "rarities")
        import_simple_list(conn, "illustrators", "illustrators")
        import_simple_list(conn, "regulationmarks", "regulation_marks")
        import_simple_list(conn, "stages", "stages")
        import_simple_list(conn, "trainertypes", "trainer_types")

        import_series(conn)
        import_sets(conn)
        import_cards(conn, workers=8)


if __name__ == "__main__":
    main()