DROP TABLE IF EXISTS Pricing;
DROP TABLE IF EXISTS CardMarketPricing;
DROP TABLE IF EXISTS TCGPlayerPricing;
DROP TABLE IF EXISTS VariantInfo;
DROP TABLE IF EXISTS Variant;
DROP TABLE IF EXISTS Booster;
DROP TABLE IF EXISTS PokemonAttack;
DROP TABLE IF EXISTS Item;
DROP TABLE IF EXISTS TrainerCard;
DROP TABLE IF EXISTS EnergyCard;
DROP TABLE IF EXISTS EnergyType;
DROP TABLE IF EXISTS PokemonCard;
DROP TABLE IF EXISTS Attacks;
DROP TABLE IF EXISTS Resistance;
DROP TABLE IF EXISTS Weakness;
DROP TABLE IF EXISTS Card;
DROP TABLE IF EXISTS _Set;
DROP TABLE IF EXISTS Serie;

CREATE TABLE Serie (
    id STRING NOT NULL,
    name STRING NOT NULL,
    logo STRING,
    CONSTRAINT pk_serie PRIMARY KEY (id)
);

CREATE TABLE _Set (
    id STRING NOT NULL,
    name STRING NOT NULL,
    logo STRING,
    release_date DATE,
    series_id STRING,
    card_count_first_edition INT,
    card_count_holo INT,
    card_count_normal INT,
    card_count_official INT,
    card_count_reverse INT,
    card_count_total INT,
    symbol STRING,
    legal_standard BOOLEAN,
    legal_expanded BOOLEAN,
    CONSTRAINT pk_set PRIMARY KEY (id),
    CONSTRAINT fk_series FOREIGN KEY (series_id) REFERENCES Serie(id)
    
);

CREATE TABLE Card (
    id STRING NOT NULL,
    name STRING NOT NULL,
    image STRING,
    category STRING NOT NULL,
    set_id STRING NOT NULL,
    localId STRING NOT NULL,
    rarity STRING NOT NULL,
    illustrator STRING NOT NULL,
    updated TIMESTAMP NOT NULL,
    regulationMark STRING NOT NULL,
    cardCountOfficial INT NOT NULL,
    cardCountTotal INT NOT NULL,
    stage STRING NOT NULL,
    CONSTRAINT pk_card PRIMARY KEY (id),
    CONSTRAINT fk_card_set FOREIGN KEY (set_id) REFERENCES _Set(id)
    
);

CREATE TABLE Resistance (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    type STRING NOT NULL,
    effect STRING NOT NULL
);

CREATE TABLE Weakness (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    type STRING NOT NULL,
    effect STRING NOT NULL,
    damage INT
);

CREATE TABLE PokemonCard (
    card_id STRING NOT NULL,
    dex_id INT NOT NULL,
    hp INT NOT NULL,
    types STRING NOT NULL,
    evolveForm STRING NOT NULL,
    description STRING NOT NULL,
    level INT NOT NULL,
    stage STRING NOT NULL,
    resistance BIGINT,
    weakness BIGINT,
    CONSTRAINT pk_pokemon_card PRIMARY KEY (card_id),
    CONSTRAINT fk_pokemon_card FOREIGN KEY (card_id) REFERENCES Card(id),
    CONSTRAINT fk_pokemon_resistance FOREIGN KEY (resistance) REFERENCES Resistance(id),
    CONSTRAINT fk_pokemon_weakness FOREIGN KEY (weakness) REFERENCES Weakness(id)
    
);

CREATE TABLE TrainerCard (
    card_id STRING NOT NULL,
    trainerType STRING,
    effect STRING,
    CONSTRAINT pk_trainer_card PRIMARY KEY (card_id),
    CONSTRAINT fk_trainer_card FOREIGN KEY (card_id) REFERENCES Card(id)
    
);

CREATE TABLE Item (
    card_id STRING NOT NULL,
    name STRING NOT NULL,
    effect STRING NOT NULL,
    CONSTRAINT pk_item PRIMARY KEY (card_id),
    CONSTRAINT fk_item_trainer FOREIGN KEY (card_id) REFERENCES TrainerCard(card_id)
    
);

CREATE TABLE Attacks (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    cost STRING NOT NULL,
    effect STRING,
    name STRING NOT NULL,
    damage INT
);

CREATE TABLE PokemonAttack (
    card_id STRING NOT NULL,
    attack_id BIGINT NOT NULL,
    CONSTRAINT pk_pokemon_attack PRIMARY KEY (card_id, attack_id),
    CONSTRAINT fk_pa_pokemon FOREIGN KEY (card_id) REFERENCES PokemonCard(card_id),
    CONSTRAINT fk_pa_attack FOREIGN KEY (attack_id) REFERENCES Attacks(id)
    
);

CREATE TABLE EnergyType (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    basic STRING NOT NULL,
    special STRING NOT NULL
);

CREATE TABLE EnergyCard (
    card_id STRING NOT NULL,
    energyType BIGINT NOT NULL,
    effect STRING,
    CONSTRAINT pk_energy_card PRIMARY KEY (card_id),
    CONSTRAINT fk_energy_card FOREIGN KEY (card_id) REFERENCES Card(id),
    CONSTRAINT fk_energy_type FOREIGN KEY (energyType) REFERENCES EnergyType(id)
    
);

CREATE TABLE Booster (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name STRING NOT NULL,
    logo STRING,
    artwork_front STRING,
    artwork_back STRING,
    card_id STRING NOT NULL,
    CONSTRAINT fk_booster_card FOREIGN KEY (card_id) REFERENCES Card(id)
    
);

CREATE TABLE Variant (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    normal BOOLEAN NOT NULL,
    reverse BOOLEAN NOT NULL,
    holo BOOLEAN NOT NULL,
    first_edition BOOLEAN,
    card_id STRING NOT NULL,
    CONSTRAINT fk_variant_card FOREIGN KEY (card_id) REFERENCES Card(id)
    
);

CREATE TABLE VariantInfo (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    lowPrice DOUBLE NOT NULL,
    midPrice DOUBLE NOT NULL,
    highPrice DOUBLE NOT NULL,
    marketPrice DOUBLE NOT NULL,
    directLowPrice DOUBLE NOT NULL
);

CREATE TABLE TCGPlayerPricing (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    updated TIMESTAMP NOT NULL,
    unit STRING NOT NULL,
    normal DOUBLE NOT NULL,
    holofoil DOUBLE NOT NULL,
    reverseHolofoil DOUBLE NOT NULL,
    firstEdition BIGINT NOT NULL,
    firstEditionHolofoil BIGINT NOT NULL,
    unlimited BIGINT NOT NULL,
    unlimitedHolofoil BIGINT NOT NULL,
    CONSTRAINT fk_tcg_first FOREIGN KEY (firstEdition) REFERENCES VariantInfo(id),
    CONSTRAINT fk_tcg_first_holo FOREIGN KEY (firstEditionHolofoil) REFERENCES VariantInfo(id),
    CONSTRAINT fk_tcg_unlimited FOREIGN KEY (unlimited) REFERENCES VariantInfo(id),
    CONSTRAINT fk_tcg_unlimited_holo FOREIGN KEY (unlimitedHolofoil) REFERENCES VariantInfo(id)  
);

CREATE TABLE CardMarketPricing (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    updated TIMESTAMP NOT NULL,
    unit STRING NOT NULL,
    avg DOUBLE NOT NULL,
    low DOUBLE NOT NULL,
    trend DOUBLE NOT NULL,
    avg1 DOUBLE NOT NULL,
    avg7 DOUBLE NOT NULL,
    avg30 DOUBLE NOT NULL,
    avgHolo DOUBLE NOT NULL,
    lowHolo DOUBLE NOT NULL,
    trendHolo DOUBLE NOT NULL,
    avg1Holo DOUBLE NOT NULL,
    avg7Holo DOUBLE NOT NULL,
    avg30Holo DOUBLE NOT NULL
);

CREATE TABLE Pricing (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    card_id STRING NOT NULL,
    tcg_player_pricing BIGINT NOT NULL,
    card_market_pricing BIGINT NOT NULL,
    CONSTRAINT fk_pricing_card FOREIGN KEY (card_id) REFERENCES Card(id),
    CONSTRAINT fk_pricing_tcg FOREIGN KEY (tcg_player_pricing) REFERENCES TCGPlayerPricing(id),
    CONSTRAINT fk_pricing_cardmarket FOREIGN KEY (card_market_pricing) REFERENCES CardMarketPricing(id)   
);