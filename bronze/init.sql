PRAGMA foreign_keys = ON;

CREATE TABLE Serie (
    id VARCHAR(10) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    logo VARCHAR(255)
);

CREATE TABLE _Set (
    id VARCHAR(10) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    logo VARCHAR(255),
    release_date DATE,
    series_id VARCHAR(10),
    card_count_first_edition INTEGER,
    card_count_holo INTEGER,
    card_count_normal INTEGER,
    card_count_official INTEGER,
    card_count_reverse INTEGER,
    card_count_total INTEGER,
    symbol VARCHAR(255),
    legal_standard BOOLEAN,
    legal_expanded BOOLEAN,
    CONSTRAINT fk_series FOREIGN KEY (series_id) REFERENCES Serie (id)
);

CREATE TABLE Card (
    id VARCHAR(16) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    image VARCHAR(255),
    category VARCHAR(124) NOT NULL,
    set_id VARCHAR(10) NOT NULL,
    localId VARCHAR(8) NOT NULL,
    rarity VARCHAR(10) NOT NULL,
    illustrator VARCHAR(255) NOT NULL,
    updated DATETIME NOT NULL,
    regulationMark VARCHAR(1) NOT NULL,
    cardCountOfficial INTEGER NOT NULL,
    cardCountTotal INTEGER NOT NULL,
    stage VARCHAR(32) NOT NULL,
    CONSTRAINT fk_set FOREIGN KEY (set_id) REFERENCES _Set (id)
);

CREATE TABLE PokemonCard (
    card_id VARCHAR(16) PRIMARY KEY,
    dex_id INTEGER NOT NULL,
    hp INTEGER NOT NULL,
    types VARCHAR(255) NOT NULL,
    evolveForm VARCHAR(255) NOT NULL,
    description VARCHAR(1024) NOT NULL,
    level INTEGER NOT NULL,
    stage VARCHAR(32) NOT NULL,
    FOREIGN KEY (card_id) REFERENCES Card (id)
);

CREATE TABLE Item (
    card_id VARCHAR(16) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    effect VARCHAR(255) NOT NULL,
    FOREIGN KEY (card_id) REFERENCES PokemonCard (card_id)
);

CREATE TABLE Attacks (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    cost VARCHAR(255) NOT NULL,
    effect VARCHAR(512),
    name VARCHAR(255) NOT NULL,
    damage INTEGER
);

CREATE TABLE PokemonAttack (
    card_id VARCHAR(16) NOT NULL,
    attack_id INTEGER NOT NULL,
    FOREIGN KEY (card_id) REFERENCES PokemonCard (card_id),
    FOREIGN KEY (attack_id) REFERENCES Attacks (id),
    UNIQUE (card_id, attack_id)
);

CREATE TABLE Resistance (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    type VARCHAR(64) NOT NULL,
    effect VARCHAR(512) NOT NULL
);

ALTER TABLE PokemonCard
ADD COLUMN resistance INTEGER REFERENCES Resistance (id);

CREATE TABLE Weakness (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    type VARCHAR(64) NOT NULL,
    effect VARCHAR(512) NOT NULL,
    damage INTEGER
);

ALTER TABLE PokemonCard
ADD COLUMN weakness INTEGER REFERENCES Weakness (id);

CREATE TABLE TrainerCard (
    card_id VARCHAR(16) PRIMARY KEY,
    trainerType VARCHAR(255),
    effect VARCHAR(1024),
    FOREIGN KEY (card_id) REFERENCES Card (id)
);

CREATE TABLE EnergyType (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    basic VARCHAR(255) NOT NULL,
    special VARCHAR(255) NOT NULL
);

CREATE TABLE EnergyCard (
    card_id VARCHAR(16) PRIMARY KEY,
    energyType INTEGER NOT NULL,
    effect VARCHAR(1024),
    FOREIGN KEY (card_id) REFERENCES Card (id),
    FOREIGN KEY (energyType) REFERENCES EnergyType (id)
);

CREATE TABLE Booster (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name VARCHAR(255) NOT NULL,
    logo VARCHAR(255),
    artwork_front VARCHAR(255),
    artwork_back VARCHAR(255),
    card_id VARCHAR(16) NOT NULL,
    FOREIGN KEY (card_id) REFERENCES Card (id)
);

CREATE TABLE Variant (
    normal BOOLEAN NOT NULL,
    reverse BOOLEAN NOT NULL,
    holo BOOLEAN NOT NULL,
    first_edition BOOLEAN,
    wPromo BOOLEAN NOT NULL,
    card_id VARCHAR(16) NOT NULL,
    FOREIGN KEY (card_id) REFERENCES Card (id)
);

CREATE TABLE VariantInfo (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    lowPrice REAL,
    midPrice REAL,
    highPrice REAL,
    marketPrice REAL,
    directLowPrice REAL
);

CREATE TABLE TCGPlayerPricing (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    updated DATETIME NOT NULL,
    unit VARCHAR(64) NOT NULL,
    normal REAL NOT NULL REFERENCES VariantInfo (id),
    holofoil REAL NOT NULL REFERENCES VariantInfo (id),
    reverseHolofoil REAL NOT NULL REFERENCES VariantInfo (id),
    firstEdition INTEGER NOT NULL REFERENCES VariantInfo (id),
    firstEditionHolofoil INTEGER NOT NULL REFERENCES VariantInfo (id),
    unlimited INTEGER NOT NULL REFERENCES VariantInfo (id),
    unlimitedHolofoil INTEGER NOT NULL REFERENCES VariantInfo (id)
);

CREATE TABLE CardMarketPricing (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    updated DATETIME NOT NULL,
    unit VARCHAR(64) NOT NULL,
    avg REAL NOT NULL,
    low REAL NOT NULL,
    trend REAL NOT NULL,
    avg1 REAL NOT NULL,
    avg7 REAL NOT NULL,
    avg30 REAL NOT NULL,
    avgHolo REAL NOT NULL,
    lowHolo REAL NOT NULL,
    trendHolo REAL NOT NULL,
    avg1Holo REAL NOT NULL,
    avg7Holo REAL NOT NULL,
    avg30Holo REAL NOT NULL
);

CREATE TABLE Pricing (
    card_id INTEGER NOT NULL,
    tcg_player_pricing INTEGER NOT NULL,
    card_market_pricing INTEGER NOT NULL,
    FOREIGN KEY (card_id) REFERENCES Card (id),
    FOREIGN KEY (tcg_player_pricing) REFERENCES TCGPlayerPricing (id),
    FOREIGN KEY (card_market_pricing) REFERENCES CardMarketPricing (id)
);