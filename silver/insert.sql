INSERT INTO workspace.silver.serie
SELECT DISTINCT TRIM(id) AS id, TRIM(name) AS name
FROM workspace.bronze.serie
WHERE ID IS NOT NULL;

INSERT INTO workspace.silver._set
SELECT DISTINCT TRIM(id) AS id, TRIM(name) AS name, release_date, series_id, legal_standard, legal_expanded
FROM workspace.bronze._set
WHERE id IS NOT NULL;

INSERT INTO workspace.silver.card
SELECT DISTINCT TRIM(id)       AS id,
                TRIM(name)     AS name,
                category,
                rarity,
                set_id,
                regulationMark AS regulation_mark,
                localId        AS local_id,
                updated
FROM workspace.bronze.card
WHERE id IS NOT NULL
  AND name IS NOT NULL;

INSERT INTO workspace.silver.pokemon_card
SELECT DISTINCT card_id, dex_id, hp, types, evolveForm, level, stage, weakness, resistance
FROM workspace.bronze.PokemonCard;

INSERT INTO workspace.silver.Item
SELECT DISTINCT card_id, name, effect
FROM workspace.bronze.Item;

INSERT INTO workspace.silver.attacks
SELECT DISTINCT id, name, cost, effect, damage
FROM workspace.bronze.Attacks;

INSERT INTO workspace.silver.PokemonAttack
SELECT DISTINCT card_id, attack_id
FROM workspace.bronze.PokemonAttack;

INSERT INTO workspace.silver.weakness
SELECT DISTINCT id, type, effect, damage
FROM workspace.bronze.Weakness;

INSERT INTO workspace.silver.trainer_card
SELECT DISTINCT card_id, effect, trainerType
FROM workspace.bronze.TrainerCard;

INSERT INTO workspace.silver.resistance
SELECT DISTINCT id, type, effect
FROM workspace.bronze.Resistance;

INSERT INTO workspace.silver.EnergyType
SELECT DISTINCT id, basic, special
FROM workspace.bronze.EnergyType;

INSERT INTO workspace.silver.energy_card
SELECT DISTINCT card_id, effect, energyType
FROM workspace.bronze.EnergyCard;

INSERT INTO workspace.silver.booster
SELECT DISTINCT id, name, card_id FROM workspace.bronze.Booster;

INSERT INTO workspace.silver.card_booster
SELECT DISTINCT card_id, id FROM workspace.bronze.Booster;

INSERT INTO workspace.silver.variant
SELECT card_id, first_edition, holo, normal, reverse
FROM workspace.bronze.Variant;

INSERT INTO workspace.silver.pricing
SELECT
    ROW_NUMBER() OVER (ORDER BY p.card_id, p.tcg_player_pricing, p.card_market_pricing),
    t.updated,
    m.updated
FROM workspace.bronze.Pricing p
         JOIN workspace.bronze.TCGPlayerPricing t ON p.tcg_player_pricing = t.id
         JOIN workspace.bronze.CardMarketPricing m ON p.card_market_pricing = m.id;

INSERT INTO workspace.silver.card_pricing
SELECT
    ROW_NUMBER() OVER (ORDER BY p.card_id, p.tcg_player_pricing, p.card_market_pricing),
    p.card_id
FROM workspace.bronze.Pricing p
         JOIN workspace.bronze.TCGPlayerPricing t ON p.tcg_player_pricing = t.id
         JOIN workspace.bronze.CardMarketPricing m ON p.card_market_pricing = m.id;