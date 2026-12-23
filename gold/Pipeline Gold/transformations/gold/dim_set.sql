CREATE OR REFRESH MATERIALIZED VIEW dim_set (
    id STRING NOT NULL COMMENT 'Identifiant de l’extension (ex. base1 = Base Set)',
    name STRING NOT NULL COMMENT 'Nom de l’extension',
    release_date DATE COMMENT 'Date de sortie (NULL : non renseignée dans la source)',
    series_id STRING COMMENT 'Série parente — clé vers dim_serie.id',
    legal_standard BOOLEAN COMMENT 'Légal en format Standard',
    legal_expanded BOOLEAN COMMENT 'Légal en format Étendu',
    CONSTRAINT pk_dim_set PRIMARY KEY (id)
)
COMMENT 'Dimension Extension — PK : id, FK logique : series_id -> dim_serie.id. Source : workspace.silver._set'
AS
SELECT id, name, release_date, series_id, legal_standard, legal_expanded
FROM workspace.silver._set;
