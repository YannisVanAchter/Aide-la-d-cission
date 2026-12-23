CREATE OR REFRESH MATERIALIZED VIEW dim_serie (
    id STRING NOT NULL COMMENT 'Identifiant de la série (ex. sv = Scarlet & Violet)',
    name STRING NOT NULL COMMENT 'Nom lisible de la série',
    CONSTRAINT pk_dim_serie PRIMARY KEY (id)
)
COMMENT 'Dimension Série — PK : id. Source : workspace.silver.serie'
AS
SELECT id, name
FROM workspace.silver.serie;
