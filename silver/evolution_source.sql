MERGE INTO workspace.bronze._set t
USING (
    SELECT id FROM workspace.bronze._set WHERE legal_standard = 0 ORDER BY id DESC LIMIT 3
) s
ON t.id = s.id
WHEN MATCHED THEN UPDATE SET legal_standard = 1;

MERGE INTO workspace.bronze._set t
USING (
    SELECT id FROM workspace.bronze._set WHERE legal_expanded = 0 ORDER BY id ASC LIMIT 2
) s
ON t.id = s.id
WHEN MATCHED THEN UPDATE SET legal_expanded = 1;

UPDATE workspace.bronze.cardmarketpricing
SET updated    = concat(replace(date_format(current_timestamp(), 'yyyy-MM-dd HH:mm:ss.SSS'), ' ', 'T'), 'Z'),
    avg        = round(avg        * (1 + (abs(xxhash64(CAST(id AS STRING), updated)) % 9 - 4) * 0.04), 2),
    low        = round(low        * (1 + (abs(xxhash64(CAST(id AS STRING), updated)) % 9 - 4) * 0.04), 2),
    trend      = round(trend      * (1 + (abs(xxhash64(CAST(id AS STRING), updated)) % 9 - 4) * 0.04), 2),
    avgHolo    = round(avgHolo    * (1 + (abs(xxhash64(CAST(id AS STRING), updated)) % 9 - 4) * 0.04), 2),
    trendHolo  = round(trendHolo  * (1 + (abs(xxhash64(CAST(id AS STRING), updated)) % 9 - 4) * 0.04), 2);
