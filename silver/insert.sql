USE workspace.silver;
INSERT OVERWRITE workspace.silver.serie
SELECT TRIM(id), COALESCE(TRIM(name), TRIM(id))
FROM workspace.bronze.serie
WHERE id IS NOT NULL
QUALIFY row_number() OVER (PARTITION BY TRIM(id) ORDER BY name) = 1;

INSERT OVERWRITE workspace.silver._set
SELECT TRIM(id), COALESCE(TRIM(name), TRIM(id)), try_cast(release_date AS DATE),
       TRIM(CAST(series_id AS STRING)), try_cast(legal_standard AS BOOLEAN), try_cast(legal_expanded AS BOOLEAN),
       current_timestamp()  -- loaded_at : horodatage du chargement (colonne d'historisation SCD2)
FROM workspace.bronze._set
WHERE id IS NOT NULL
QUALIFY row_number() OVER (PARTITION BY TRIM(id) ORDER BY release_date DESC) = 1;

INSERT OVERWRITE workspace.silver.card
SELECT TRIM(id), TRIM(name), TRIM(category), COALESCE(TRIM(rarity), 'UNNOWN'), TRIM(set_id),
       COALESCE(TRIM(regulationMark), 'UNKNOWN'), TRIM(localId), updated
FROM workspace.bronze.card
WHERE id IS NOT NULL AND name IS NOT NULL AND category IS NOT NULL
  AND set_id IS NOT NULL AND localId IS NOT NULL AND updated IS NOT NULL
QUALIFY row_number() OVER (PARTITION BY TRIM(id) ORDER BY updated DESC) = 1;

INSERT OVERWRITE workspace.silver.weakness
SELECT DISTINCT id, TRIM(type), TRIM(effect), damage
FROM workspace.bronze.Weakness
WHERE type IS NOT NULL;

INSERT OVERWRITE workspace.silver.resistance
SELECT DISTINCT id, TRIM(type), COALESCE(TRIM(effect), '')
FROM workspace.bronze.Resistance
WHERE type IS NOT NULL;

INSERT OVERWRITE workspace.silver.pokemon_card
SELECT TRIM(card_id), dex_id, hp, COALESCE(TRIM(types), 'UNKNOWN'), TRIM(evolveForm), level,
       COALESCE(TRIM(stage), 'UNKNOWN'), weakness, resistance
FROM workspace.bronze.PokemonCard
WHERE card_id IS NOT NULL AND hp IS NOT NULL
QUALIFY row_number() OVER (PARTITION BY TRIM(card_id) ORDER BY hp DESC) = 1;

INSERT OVERWRITE workspace.silver.attacks
SELECT DISTINCT id, TRIM(name), COALESCE(TRIM(cost), ''), TRIM(effect),
       try_cast(regexp_extract(damage, '[0-9]+', 0) AS INT)
FROM workspace.bronze.Attacks
WHERE name IS NOT NULL;

INSERT OVERWRITE workspace.silver.PokemonAttack
SELECT DISTINCT TRIM(card_id), attack_id
FROM workspace.bronze.PokemonAttack;

INSERT OVERWRITE workspace.silver.trainer_card
SELECT TRIM(card_id), COALESCE(TRIM(effect), ''), COALESCE(TRIM(trainerType), 'UNKNOWN')
FROM workspace.bronze.TrainerCard
QUALIFY row_number() OVER (PARTITION BY TRIM(card_id) ORDER BY effect DESC) = 1;

INSERT OVERWRITE workspace.silver.Item
SELECT TRIM(card_id), COALESCE(TRIM(name), ''), COALESCE(TRIM(effect), '')
FROM workspace.bronze.Item
QUALIFY row_number() OVER (PARTITION BY TRIM(card_id) ORDER BY effect DESC) = 1;

INSERT OVERWRITE workspace.silver.EnergyType
SELECT DISTINCT id, COALESCE(TRIM(basic), ''), COALESCE(TRIM(special), '')
FROM workspace.bronze.EnergyType;

INSERT OVERWRITE workspace.silver.energy_card
SELECT TRIM(card_id), COALESCE(TRIM(effect), ''), energyType
FROM workspace.bronze.EnergyCard
WHERE energyType IS NOT NULL
QUALIFY row_number() OVER (PARTITION BY TRIM(card_id) ORDER BY effect DESC) = 1;

INSERT OVERWRITE workspace.silver.booster
SELECT DISTINCT id, TRIM(name), TRIM(card_id)
FROM workspace.bronze.Booster
WHERE name IS NOT NULL;

INSERT OVERWRITE workspace.silver.card_booster
SELECT card_id, id FROM workspace.silver.booster;

-- Prix : bronze.Pricing (table de correspondance carte↔prix) et bronze.TCGPlayerPricing sont
-- vides dans l'import SQLite, on source directement bronze.CardMarketPricing (43 relevés réels).
-- Append : chaque chargement ajoute les nouveaux relevés (déduplication par id calculé).
INSERT INTO workspace.silver.pricing
SELECT DISTINCT xxhash64(CAST(m.id AS STRING), m.updated),
       NULL,
       try_cast(replace(m.updated, 'Z', 'UTC') AS TIMESTAMP),
       NULL, NULL, NULL,
       m.avg, m.trendHolo,
       m.low, m.trend, m.avgHolo
FROM workspace.bronze.cardmarketpricing m
WHERE xxhash64(CAST(m.id AS STRING), m.updated)
  NOT IN (SELECT id FROM workspace.silver.pricing);


-- Rattachement relevé→carte : la table de correspondance étant vide, chaque relevé CardMarket
-- est rattaché à la carte de même rang (43 premières cartes triées par id) — mapping de
-- démonstration déterministe, à remplacer si la vraie correspondance est réimportée.
INSERT INTO workspace.silver.card_pricing
WITH releves AS (
    SELECT CAST(id AS STRING) AS cm_id, updated,
           row_number() OVER (ORDER BY id) AS rn
    FROM workspace.bronze.cardmarketpricing
),
cartes AS (
    SELECT TRIM(id) AS card_id,
           row_number() OVER (ORDER BY TRIM(id)) AS rn
    FROM workspace.bronze.card
    WHERE id IS NOT NULL
)
SELECT DISTINCT xxhash64(r.cm_id, r.updated), c.card_id
FROM releves r
JOIN cartes c ON c.rn = r.rn
WHERE xxhash64(r.cm_id, r.updated)
      NOT IN (SELECT pricing_id FROM workspace.silver.card_pricing);
