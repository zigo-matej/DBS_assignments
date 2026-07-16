DROP TABLE IF EXISTS film CASCADE;
DROP TABLE IF EXISTS premietanie CASCADE;
DROP TABLE IF EXISTS sala CASCADE;
DROP TABLE IF EXISTS pouzivatel CASCADE;
DROP TABLE IF EXISTS rezervacia CASCADE;
DROP TABLE IF EXISTS sedadlo CASCADE;
DROP TABLE IF EXISTS listok CASCADE;
DROP TABLE IF EXISTS platba CASCADE;
DROP TABLE IF EXISTS zaner CASCADE;
DROP TYPE IF EXISTS pouzivatel_rola CASCADE;
DROP TYPE IF EXISTS rezervacia_stav CASCADE;
DROP TYPE IF EXISTS listok_stav CASCADE;
DROP TYPE IF EXISTS platba_stav CASCADE;

CREATE TYPE pouzivatel_rola AS ENUM (
    'zakaznik',
    'pracovnik',
    'manazer'
    );

CREATE TYPE rezervacia_stav AS ENUM (
    'nova',
    'potvrdena',
    'zaplatena',
    'zrusena'
    );

CREATE TYPE listok_stav AS ENUM (
    'rezervovany',
    'zaplateny',
    'pouzity',
    'zruseny'
    );

CREATE TYPE platba_stav AS ENUM (
    'zaplatena', 'vratena', 'zrusena'
    );

CREATE TABLE zaner
(
    id    SERIAL PRIMARY KEY,
    nazov VARCHAR(32)
);


CREATE TABLE film
(
    id        SERIAL PRIMARY KEY NOT NULL,
    nazov     VARCHAR(200)       NOT NULL,
    dlzka_min INTEGER            NOT NULL CHECK (dlzka_min > 0),
    popis     TEXT,
    rok       INTEGER,
    zaner_id  INTEGER,
    FOREIGN KEY (zaner_id) REFERENCES zaner (id)
);

CREATE TABLE sala
(
    id            SERIAL PRIMARY KEY,
    nazov         VARCHAR(50) UNIQUE NOT NULL,
    kapacita      INTEGER            NOT NULL CHECK (kapacita > 0),
    typ_projekcie VARCHAR(50) DEFAULT '2D'
);

CREATE TABLE sedadlo
(
    id      SERIAL PRIMARY KEY,
    sala_id INTEGER,
    rad     VARCHAR(5) NOT NULL,
    cislo   INTEGER    NOT NULL,
    typ     VARCHAR(20) DEFAULT 'standard' CHECK (typ IN ('standard', 'vip')),
    FOREIGN KEY (sala_id) REFERENCES sala (id) ON DELETE CASCADE
);

CREATE TABLE premietanie
(
    id          SERIAL PRIMARY KEY,
    film_id     INTEGER,
    sala_id     INTEGER,
    datum_cas   TIMESTAMP     NOT NULL,
    cena_zaklad NUMERIC(6, 2) NOT NULL CHECK (cena_zaklad > 0),
    FOREIGN KEY (sala_id) REFERENCES sala (id),
    FOREIGN KEY (film_id) REFERENCES film (id)
);

CREATE TABLE pouzivatel
(
    id         SERIAL PRIMARY KEY,
    email      VARCHAR(255) UNIQUE NOT NULL,
    heslo_hash VARCHAR(255)        NOT NULL,
    meno       VARCHAR(100),
    priezvisko VARCHAR(100),
    kredity    INTEGER                      DEFAULT 0,
    rola       pouzivatel_rola     NOT NULL DEFAULT 'zakaznik'
);

CREATE TABLE rezervacia
(
    id               SERIAL PRIMARY KEY,
    pouzivatel_id    INTEGER,
    premietanie_id   INTEGER,
    datum_rezervacie TIMESTAMP       DEFAULT CURRENT_TIMESTAMP,
    celkova_cena     NUMERIC(6, 2),
    stav             rezervacia_stav DEFAULT 'nova',
    FOREIGN KEY (pouzivatel_id) REFERENCES pouzivatel (id),
    FOREIGN KEY (premietanie_id) REFERENCES premietanie (id)
);

CREATE TABLE listok
(
    id            SERIAL PRIMARY KEY,
    rezervacia_id INTEGER,
    sedadlo_id    INTEGER,
    cena          NUMERIC(6, 2),
    stav          listok_stav DEFAULT 'rezervovany',
    qr_kod        VARCHAR(100) UNIQUE,
    FOREIGN KEY (rezervacia_id) REFERENCES rezervacia (id) ON DELETE CASCADE,
    FOREIGN KEY (sedadlo_id) REFERENCES sedadlo (id)
);

CREATE TABLE platba
(
    id            SERIAL PRIMARY KEY,
    rezervacia_id INTEGER UNIQUE,
    datum_platby  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    cislo_platby  VARCHAR(256),
    stav          platba_stav,
    FOREIGN KEY (rezervacia_id) REFERENCES rezervacia (id)
);

