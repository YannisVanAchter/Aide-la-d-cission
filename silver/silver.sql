PRAGMA
foreign_keys = ON;

CREATE TABLE serie (
    id   VARCHAR(50) PRIMARY KEY,
    name VARCHAR(255) NOT NULL
);

CREATE TABLE _Set (
    id             VARCHAR(10) PRIMARY KEY,
    name           VARCHAR(255) NOT NULL,
    release_date   DATE,
    series_id      VARCHAR(50)  NOT NULL,
    legal_standard BOOLEAN,
    legal_expanded BOOLEAN,
    FOREIGN KEY (series_id) REFERENCES Serie (id)
);

CREATE TABLE Card (
    id              VARCHAR(16) PRIMARY KEY,
    name            VARCHAR(255) NOT NULL,
    category        VARCHAR(124) NOT NULL,
    rarity          VARCHAR(64)  NOT NULL,
    set_id          VARCHAR(10)  NOT NULL,
    regulation_mark VARCHAR(1)   NOT NULL,
    local_id        VARCHAR(8)   NOT NULL,
    updated         DATETIME     NOT NULL,
    FOREIGN KEY (set_id) REFERENCES Set (id)
);

CREATE TABLE Item (
    card_id VARCHAR(16) PRIMARY KEY,
    name    VARCHAR(255) NOT NULL,
    effect  VARCHAR(255) NOT NULL,
    FOREIGN KEY (card_id) REFERENCES PokemonCard (card_id)
);

CREATE TABLE booster (
    id      INTEGER PRIMARY KEY AUTOINCREMENT,
    name    VARCHAR(255) NOT NULL,
    card_id VARCHAR(16)  NOT NULL,
    FOREIGN KEY (card_id) REFERENCES Card (id)
);

CREATE TABLE card_booster (
    card_id    VARCHAR(16) NOT NULL,
    booster_id INTEGER     NOT NULL,
    PRIMARY KEY (card_id, booster_id),
    FOREIGN KEY (card_id) REFERENCES card (id),
    FOREIGN KEY (booster_id) REFERENCES booster (id)
);

CREATE TABLE variant (
    card_id       VARCHAR(16) PRIMARY KEY,
    first_edition BOOLEAN NOT NULL DEFAULT FALSE,
    holo          BOOLEAN NOT NULL DEFAULT FALSE,
    normal        BOOLEAN NOT NULL DEFAULT FALSE,
    reverse       BOOLEAN NOT NULL DEFAULT FALSE,
    FOREIGN KEY (card_id) REFERENCES card (id)
);

CREATE TABLE EnergyType (
    id      INTEGER PRIMARY KEY AUTOINCREMENT,
    basic   VARCHAR(255) NOT NULL,
    special VARCHAR(255) NOT NULL
);

CREATE TABLE energy_card (
    card_id     VARCHAR(16) PRIMARY KEY,
    effect      VARCHAR(1024) NOT NULL,
    energy_type INTEGER       NOT NULL,
    FOREIGN KEY (card_id) REFERENCES card (id),
    FOREIGN KEY (energy_type) REFERENCES energy_type (id)
);

CREATE TABLE trainer_card (
    card_id      VARCHAR(16) PRIMARY KEY,
    effect       VARCHAR(1024) NOT NULL,
    trainer_type VARCHAR(255)  NOT NULL,
    FOREIGN KEY (card_id) REFERENCES card (id)
);

CREATE TABLE weakness (
    id     INTEGER PRIMARY KEY AUTOINCREMENT,
    type   VARCHAR(64) NOT NULL,
    effect VARCHAR(512),
    damage INTEGER
);

CREATE TABLE resistance (
    id     INTEGER PRIMARY KEY AUTOINCREMENT,
    type   VARCHAR(64)  NOT NULL,
    effect VARCHAR(512) NOT NULL
);

CREATE TABLE pokemon_card (
    card_id     VARCHAR(16) PRIMARY KEY,
    dex_id      INTEGER,
    hp          INTEGER      NOT NULL,
    types       VARCHAR(255) NOT NULL,
    evolve_from VARCHAR(255),
    level       VARCHAR(10),
    stage       VARCHAR(50)  NOT NULL,
    weakness    INTEGER REFERENCES weakness (id),
    resistance  INTEGER REFERENCES resistance (id),
    FOREIGN KEY (card_id) REFERENCES card (id)
);

CREATE TABLE attacks (
    id     INTEGER PRIMARY KEY AUTOINCREMENT,
    name   VARCHAR(255) NOT NULL,
    cost   VARCHAR(255) NOT NULL,
    effect VARCHAR(512),
    damage INTEGER,
);

CREATE TABLE PokemonAttack (
    card_id   VARCHAR(16) NOT NULL,
    attack_id INTEGER     NOT NULL,
    FOREIGN KEY (card_id) REFERENCES pokemon_card (card_id),
    FOREIGN KEY (attack_id) REFERENCES attacks (id),
    UNIQUE (card_id, attack_id)
);

CREATE TABLE pricing (
    id                 INTEGER PRIMARY KEY AUTOINCREMENT,
    updated_tcgplayer  TIMESTAMP,
    updated_cardmarket TIMESTAMP
);

CREATE TABLE card_pricing (
    pricing_id INTEGER     NOT NULL,
    card_id    VARCHAR(16) NOT NULL,
    PRIMARY KEY (pricing_id, card_id),
    FOREIGN KEY (pricing_id) REFERENCES pricing (id),
    FOREIGN KEY (card_id) REFERENCES card (id)
);