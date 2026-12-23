CREATE OR REFRESH MATERIALIZED VIEW dim_set_histo (
    set_id STRING NOT NULL COMMENT 'Business key : identifiant de l’extension',
    name STRING COMMENT 'Nom de l’extension (version historisée)',
    release_date DATE COMMENT 'Date de sortie',
    series_id STRING COMMENT 'Série parente — clé vers dim_serie.id',
    legal_standard BOOLEAN COMMENT 'Légal en format Standard — attribut historisé',
    legal_expanded BOOLEAN COMMENT 'Légal en format Étendu — attribut historisé',
    valid_from TIMESTAMP COMMENT 'Début de validité de la version (= horodatage du chargement)',
    valid_to TIMESTAMP COMMENT 'Fin de validité de la version (NULL = version courante)',
    is_current BOOLEAN COMMENT 'TRUE pour la version courante de l’extension',
    CONSTRAINT pk_dim_set_histo PRIMARY KEY (set_id, valid_from)
)
COMMENT 'Historique des extensions (SCD2 lisible) — une ligne par version. Source : dim_set_scd2'
AS
SELECT set_id, name, release_date, series_id, legal_standard, legal_expanded,
       __START_AT AS valid_from, __END_AT AS valid_to, __END_AT IS NULL AS is_current
FROM dim_set_scd2;
