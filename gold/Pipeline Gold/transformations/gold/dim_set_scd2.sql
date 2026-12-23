CREATE OR REFRESH STREAMING TABLE dim_set_scd2
COMMENT 'Dimension Extension historisée (SCD Type 2) — business key : set_id, validité __START_AT/__END_AT. Source : snapshots de workspace.silver._set (un par chargement)';

CREATE FLOW set_scd2_flow AS AUTO CDC INTO dim_set_scd2
FROM SNAPSHOT (
    SELECT TRIM(id) AS set_id, name, release_date, series_id, legal_standard, legal_expanded
    FROM workspace.silver._set
    WHERE loaded_at = (SELECT version FROM current_snapshot_version())
)
WITH VERSION (
    SELECT version FROM (
        SELECT MAX(loaded_at) AS version FROM workspace.silver._set
    )
    WHERE NOT EXISTS (SELECT 1 FROM last_snapshot_version())
       OR version > (SELECT version FROM last_snapshot_version())
)
KEYS (set_id)
STORED AS SCD TYPE 2
TRACK HISTORY ON (name, release_date, series_id, legal_standard, legal_expanded);
