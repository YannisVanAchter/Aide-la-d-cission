CREATE OR REFRESH MATERIALIZED VIEW dim_card (
    id STRING NOT NULL COMMENT 'Identifiant de la carte',
    name STRING NOT NULL COMMENT 'Nom de la carte',
    category STRING COMMENT 'Catégorie : Pokemon / Trainer / Energy',
    rarity STRING COMMENT 'Rareté (Common, Rare…)',
    regulation_mark STRING COMMENT 'Marque de régulation (A, D, G…)',
    local_id STRING COMMENT 'Numéro local dans l’extension',
    updated TIMESTAMP COMMENT 'Date de mise à jour source de la carte',
    set_id STRING COMMENT 'Extension — clé vers dim_set.id',
    set_name STRING COMMENT 'Nom de l’extension (dénormalisé)',
    serie_id STRING COMMENT 'Série — clé vers dim_serie.id (dénormalisée)',
    serie_name STRING COMMENT 'Nom de la série (dénormalisé)',
    dex_id INT COMMENT 'Numéro Pokédex (cartes Pokemon)',
    hp INT COMMENT 'Points de vie (cartes Pokemon)',
    types STRING COMMENT 'Type(s) d’énergie (cartes Pokemon)',
    stage STRING COMMENT 'Stade d’évolution (Basic, Stage 1…)',
    evolve_from STRING COMMENT 'Carte dont celle-ci évolue (dénormalisée depuis silver)',
    level STRING COMMENT 'Niveau (cartes Pokemon)',
    trainer_type STRING COMMENT 'Type de dresseur (cartes Trainer)',
    effect STRING COMMENT 'Effet de la carte (Trainer / Energy)',
    energy_type BIGINT COMMENT 'Type d’énergie — clé vers silver.energytype.id',
    CONSTRAINT pk_dim_card PRIMARY KEY (id)
)
COMMENT 'Dimension Carte dénormalisée — PK : id, FK logiques : set_id -> dim_set.id, serie_id -> dim_serie.id. Sources : silver.card, pokemon_card, trainer_card, energy_card, _set, serie'
AS
SELECT
    c.id, c.name, c.category, c.rarity, c.regulation_mark, c.local_id, c.updated,
    c.set_id,
    s.name  AS set_name,
    s.series_id AS serie_id,
    se.name AS serie_name,
    p.dex_id, p.hp, p.types, p.stage, p.evolve_from, p.level,
    t.trainer_type,
    COALESCE(t.effect, e.effect) AS effect,
    e.energy_type
FROM workspace.silver.card c
LEFT JOIN workspace.silver._set s   ON s.id = c.set_id
LEFT JOIN workspace.silver.serie se ON se.id = s.series_id
LEFT JOIN workspace.silver.pokemon_card p ON p.card_id = c.id
LEFT JOIN workspace.silver.trainer_card t ON t.card_id = c.id
LEFT JOIN workspace.silver.energy_card e  ON e.card_id = c.id;
