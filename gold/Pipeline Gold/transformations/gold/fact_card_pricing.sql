CREATE OR REFRESH MATERIALIZED VIEW fact_card_pricing (
    card_id STRING NOT NULL COMMENT 'Carte — clé vers dim_card.id',
    pricing_id BIGINT NOT NULL COMMENT 'Relevé de prix (identifiant silver)',
    updated_tcgplayer TIMESTAMP COMMENT 'Date du relevé TCGPlayer (NULL : source TCGPlayer vide dans bronze)',
    updated_cardmarket TIMESTAMP COMMENT 'Date du relevé CardMarket',
    tcg_normal DOUBLE COMMENT 'MESURE : prix normal TCGPlayer (NULL : source vide)',
    tcg_holo DOUBLE COMMENT 'MESURE : prix holo TCGPlayer (NULL : source vide)',
    tcg_first DOUBLE COMMENT 'MESURE : prix 1re édition TCGPlayer (NULL : source vide)',
    cm_normal DOUBLE COMMENT 'MESURE : prix moyen (CardMarket)',
    cm_trend_holo DOUBLE COMMENT 'MESURE : tendance holo (CardMarket)',
    cm_low DOUBLE COMMENT 'MESURE : prix bas (CardMarket)',
    cm_trend DOUBLE COMMENT 'MESURE : tendance (CardMarket)',
    cm_avg_holo DOUBLE COMMENT 'MESURE : prix moyen holo (CardMarket)',
    CONSTRAINT pk_fact_card_pricing PRIMARY KEY (card_id, pricing_id)
)
COMMENT 'Table de faits Prix — grain : (carte, relevé). PK : (card_id, pricing_id), FK logique : card_id -> dim_card.id. Sources : silver.card_pricing, silver.pricing (relevés CardMarket, un lot par chargement)'
AS
SELECT
    cp.card_id,
    cp.pricing_id,
    p.updated_tcgplayer,
    p.updated_cardmarket,
    p.tcg_normal, p.tcg_holo, p.tcg_first,
    p.cm_normal, p.cm_trend_holo,
    p.cm_low, p.cm_trend, p.cm_avg_holo
FROM workspace.silver.card_pricing cp
INNER JOIN workspace.silver.pricing p ON p.id = cp.pricing_id;
