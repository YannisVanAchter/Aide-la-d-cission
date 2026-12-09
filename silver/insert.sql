INSERT INTO silver.serie
SELECT DISTINCT TRIM(id) AS id, TRIM(name) AS name
FROM bronze.serie
WHERE ID IS NOT NULL;

INSERT INTO silver._set
SELECT DISTINCT TRIM(id) AS id, TRIM(name) AS name, release_date, series_id, legal_standard, legal_expanded
FROM bronze._set
WHERE id IS NOT NULL;

INSERT INTO silver.card
SELECT DISTINCT TRIM(id)       AS id,
                TRIM(name)     AS name,
                category,
                rarity,
                set_id,
                regulationMark AS regulation_mark,
                localId        AS local_id,
                updated
FROM bronze.card
WHERE id IS NOT NULL
  AND name IS NOT NULL;

INSERT INTO silver.pokemon_card
SELECT DISTINCT card_id, dex_id, hp, types, evolveForm, level, stage, weakness, resistance
FROM bronze.PokemonCard;

INSERT INTO silver.Item
SELECT DISTINCT card_id, name, effect
FROM bronze.Item;

INSERT INTO silver.attacks
SELECT DISTINCT id, name, cost, effect, damage
FROM bronze.Attacks;

INSERT INTO silver.PokemonAttack
SELECT DISTINCT card_id, attack_id
FROM bronze.PokemonAttack;

INSERT INTO silver.weakness
SELECT DISTINCT id, type, effect, damage
FROM bronze.Weakness;

INSERT INTO silver.trainer_card
SELECT DISTINCT card_id, effect, trainerType
FROM bronze.TrainerCard;

INSERT INTO silver.resistance
SELECT DISTINCT id, type, effect
FROM bronze.Resistance;

INSERT INTO silver.EnergyType
SELECT DISTINCT id, basic, special
FROM bronze.EnergyType;

INSERT INTO silver.energy_card
SELECT DISTINCT card_id, effect, energyType
FROM bronze.EnergyCard;

INSERT INTO silver.booster
SELECT DISTINCT id, name, card_id FROM bronze.Booster;

INSERT INTO silver.card_booster
SELECT DISTINCT card_id, id FROM bronze.Booster;

INSERT INTO silver.variant
SELECT card_id, first_edition, holo, normal, reverse
FROM bronze.Variant;

INSERT INTO silver.pricing
SELECT
    ROW_NUMBER() OVER (ORDER BY p.card_id, p.tcg_player_pricing, p.card_market_pricing),
    t.updated,
    m.updated
FROM bronze.Pricing p
         JOIN bronze.TCGPlayerPricing t ON p.tcg_player_pricing = t.id
         JOIN bronze.CardMarketPricing m ON p.card_market_pricing = m.id;

INSERT INTO silver.card_pricing
SELECT
    ROW_NUMBER() OVER (ORDER BY p.card_id, p.tcg_player_pricing, p.card_market_pricing),
    p.card_id
FROM bronze.Pricing p
         JOIN bronze.TCGPlayerPricing t ON p.tcg_player_pricing = t.id
         JOIN bronze.CardMarketPricing m ON p.card_market_pricing = m.id;