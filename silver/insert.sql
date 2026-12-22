USE workspace.silver;
INSERT OVERWRITE workspace.silver.serie
SELECT TRIM(id), COALESCE(TRIM(name), TRIM(id))
FROM workspace.bronze.serie
WHERE id IS NOT NULL
QUALIFY row_number() OVER (PARTITION BY TRIM(id) ORDER BY name) = 1;

INSERT OVERWRITE workspace.silver._set
SELECT TRIM(id), COALESCE(TRIM(name), TRIM(id)), release_date, TRIM(series_id), legal_standard, legal_expanded
FROM workspace.bronze._set
WHERE id IS NOT NULL AND series_id IS NOT NULL
QUALIFY row_number() OVER (PARTITION BY TRIM(id) ORDER BY release_date DESC) = 1;

INSERT OVERWRITE workspace.silver.card
SELECT TRIM(id), TRIM(name), TRIM(category), COALESCE(TRIM(rarity), 'UNKNOWN'), TRIM(set_id),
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
SELECT DISTINCT id, TRIM(name), COALESCE(TRIM(cost), ''), TRIM(effect), damage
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

INSERT OVERWRITE workspace.silver.variant
SELECT TRIM(card_id),
       bool_or(COALESCE(first_edition, false)), bool_or(COALESCE(holo, false)),
       bool_or(COALESCE(normal, false)), bool_or(COALESCE(reverse, false))
FROM workspace.bronze.Variant
GROUP BY TRIM(card_id);

INSERT OVERWRITE workspace.silver.pricing
SELECT p.id, t.updated, m.updated
FROM workspace.bronze.Pricing p
LEFT JOIN workspace.bronze.TCGPlayerPricing t ON p.tcg_player_pricing = t.id
LEFT JOIN workspace.bronze.CardMarketPricing m ON p.card_market_pricing = m.id;

INSERT OVERWRITE workspace.silver.card_pricing
SELECT id, TRIM(card_id)
FROM workspace.bronze.Pricing;