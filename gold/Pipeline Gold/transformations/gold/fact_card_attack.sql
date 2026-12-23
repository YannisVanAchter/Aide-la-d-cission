CREATE OR REFRESH MATERIALIZED VIEW fact_card_attack (
    card_id STRING NOT NULL COMMENT 'Carte — clé vers dim_card.id',
    attack_id BIGINT NOT NULL COMMENT 'Attaque (identifiant silver)',
    attack_name STRING COMMENT 'Nom de l’attaque',
    cost STRING COMMENT 'Coût en énergies',
    effect STRING COMMENT 'Effet de l’attaque',
    damage INT COMMENT 'MESURE : dégâts de base (NULL si non chiffrés)',
    CONSTRAINT pk_fact_card_attack PRIMARY KEY (card_id, attack_id)
)
COMMENT 'Table de faits Attaques — grain : (carte, attaque). PK : (card_id, attack_id), FK logique : card_id -> dim_card.id. Sources : silver.pokemonattack, silver.attacks'
AS
SELECT
    pa.card_id,
    pa.attack_id,
    a.name AS attack_name,
    a.cost,
    a.effect,
    try_cast(a.damage AS INT) AS damage
FROM workspace.silver.pokemonattack pa
INNER JOIN workspace.silver.attacks a ON a.id = pa.attack_id;
