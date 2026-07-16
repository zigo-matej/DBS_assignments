-- =============================================================================
-- DBS Trains — Schema DDL
-- Generated from docs/PROPOSAL.md
-- PostgreSQL 15+
-- =============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- ENUM types
-- ─────────────────────────────────────────────────────────────────────────────

CREATE TYPE route_type AS ENUM (
    'Os',    -- osobný (local/stopping)
    'Zr',    -- zrýchlený (accelerated)
    'REX',   -- regional express
    'R',     -- rýchlik (fast)
    'Ex',    -- express
    'IC',    -- intercity
    'EC',    -- eurocity
    'EN',    -- euronight
    'SC',    -- supercity / pendolino
    'LE',    -- Leo Express
    'RJ'     -- RegioJet
);

CREATE TYPE wagon_category AS ENUM (
    'locomotive',
    'passenger',
    'dining',
    'sleeping',
    'couchette',
    'baggage'
);

CREATE TYPE ride_status AS ENUM (
    'scheduled',
    'boarding',
    'running',
    'completed',
    'cancelled',
    'delayed'
);

CREATE TYPE discount_type AS ENUM (
    'student',
    'senior',
    'child',
    'railplus',
    'employee'
);

CREATE TYPE ticket_status AS ENUM (
    'reserved',
    'paid',
    'used',
    'cancelled',
    'expired'
);

-- ─────────────────────────────────────────────────────────────────────────────
-- Layer 1: Infrastructure
-- ─────────────────────────────────────────────────────────────────────────────

CREATE TABLE stations (
    id              SERIAL,
    name            VARCHAR(200) NOT NULL,
    code            VARCHAR(10),
    city            VARCHAR(100),
    latitude        DECIMAL(9,6),
    longitude       DECIMAL(9,6),
    elevation_m     SMALLINT,
    opened_at       DATE,
    is_active       BOOLEAN DEFAULT true,

    CONSTRAINT pk_stations PRIMARY KEY (id),
    CONSTRAINT uq_stations_code UNIQUE (code)
);

CREATE TABLE track_segments (
    id              SERIAL,
    from_station_id INT NOT NULL,
    to_station_id   INT NOT NULL,
    distance_km     DECIMAL(7,2),
    max_speed_kmh   SMALLINT,
    is_electrified  BOOLEAN,
    track_count     SMALLINT,

    CONSTRAINT pk_track_segments PRIMARY KEY (id),
    CONSTRAINT fk_track_segments_from_station_id FOREIGN KEY (from_station_id) REFERENCES stations (id),
    CONSTRAINT fk_track_segments_to_station_id FOREIGN KEY (to_station_id) REFERENCES stations (id),
    CONSTRAINT uq_track_segments_from_to UNIQUE (from_station_id, to_station_id),
    CONSTRAINT chk_track_segments_different_stations CHECK (from_station_id != to_station_id)
);

-- ─────────────────────────────────────────────────────────────────────────────
-- Layer 2: Timetable
-- ─────────────────────────────────────────────────────────────────────────────

CREATE TABLE routes (
    id              SERIAL,
    train_number    VARCHAR(20) NOT NULL,
    name            VARCHAR(200),
    route_type      route_type NOT NULL,
    valid_from      DATE NOT NULL,
    valid_to        DATE,

    CONSTRAINT pk_routes PRIMARY KEY (id)
);

CREATE TABLE route_stops (
    id              SERIAL,
    route_id        INT NOT NULL,
    station_id      INT NOT NULL,
    stop_order      SMALLINT NOT NULL,
    arrival_time    TIME,
    departure_time  TIME,
    dwell_seconds   SMALLINT,

    CONSTRAINT pk_route_stops PRIMARY KEY (id),
    CONSTRAINT fk_route_stops_route_id FOREIGN KEY (route_id) REFERENCES routes (id),
    CONSTRAINT fk_route_stops_station_id FOREIGN KEY (station_id) REFERENCES stations (id),
    CONSTRAINT uq_route_stops_route_order UNIQUE (route_id, stop_order),
    CONSTRAINT uq_route_stops_route_station UNIQUE (route_id, station_id)
);

CREATE TABLE route_calendars (
    id              SERIAL,
    route_id        INT NOT NULL,
    day_of_week     SMALLINT NOT NULL,
    valid_from      DATE,
    valid_to        DATE,

    CONSTRAINT pk_route_calendars PRIMARY KEY (id),
    CONSTRAINT fk_route_calendars_route_id FOREIGN KEY (route_id) REFERENCES routes (id),
    CONSTRAINT chk_route_calendars_day_of_week CHECK (day_of_week BETWEEN 0 AND 6)
);

-- ─────────────────────────────────────────────────────────────────────────────
-- Layer 3: Rolling Stock
-- ─────────────────────────────────────────────────────────────────────────────

CREATE TABLE wagon_types (
    id              SERIAL,
    name            VARCHAR(100) NOT NULL,
    category        wagon_category NOT NULL,
    seat_count      SMALLINT,
    standing_count  SMALLINT,
    class           SMALLINT,
    has_wifi        BOOLEAN DEFAULT false,
    has_ac          BOOLEAN DEFAULT false,
    has_bike_rack   BOOLEAN DEFAULT false,
    has_wheelchair  BOOLEAN DEFAULT false,
    max_speed_kmh   SMALLINT,

    CONSTRAINT pk_wagon_types PRIMARY KEY (id),
    CONSTRAINT chk_wagon_types_class CHECK (class IN (1, 2))
);

CREATE TABLE wagons (
    id              SERIAL,
    wagon_type_id   INT NOT NULL,
    serial_number   VARCHAR(30) NOT NULL,
    manufacturer    VARCHAR(100),
    year_built      SMALLINT,
    last_inspected_at DATE,
    is_active       BOOLEAN DEFAULT true,

    CONSTRAINT pk_wagons PRIMARY KEY (id),
    CONSTRAINT fk_wagons_wagon_type_id FOREIGN KEY (wagon_type_id) REFERENCES wagon_types (id),
    CONSTRAINT uq_wagons_serial_number UNIQUE (serial_number)
);

CREATE TABLE train_compositions (
    id              SERIAL,
    name            VARCHAR(100) NOT NULL,
    description     TEXT,

    CONSTRAINT pk_train_compositions PRIMARY KEY (id)
);

CREATE TABLE composition_wagons (
    id              SERIAL,
    composition_id  INT NOT NULL,
    position        SMALLINT NOT NULL,
    wagon_type_id   INT NOT NULL,

    CONSTRAINT pk_composition_wagons PRIMARY KEY (id),
    CONSTRAINT fk_composition_wagons_composition_id FOREIGN KEY (composition_id) REFERENCES train_compositions (id),
    CONSTRAINT fk_composition_wagons_wagon_type_id FOREIGN KEY (wagon_type_id) REFERENCES wagon_types (id),
    CONSTRAINT uq_composition_wagons_composition_position UNIQUE (composition_id, position)
);

-- ─────────────────────────────────────────────────────────────────────────────
-- Layer 4: Real Ride Instances
-- ─────────────────────────────────────────────────────────────────────────────

CREATE TABLE rides (
    id              SERIAL,
    route_id        INT NOT NULL,
    date            DATE NOT NULL,
    composition_id  INT NOT NULL,
    status          ride_status NOT NULL,
    created_at      TIMESTAMPTZ DEFAULT NOW(),

    CONSTRAINT pk_rides PRIMARY KEY (id),
    CONSTRAINT fk_rides_route_id FOREIGN KEY (route_id) REFERENCES routes (id),
    CONSTRAINT fk_rides_composition_id FOREIGN KEY (composition_id) REFERENCES train_compositions (id),
    CONSTRAINT uq_rides_route_id_date UNIQUE (route_id, date)
);

CREATE TABLE ride_wagons (
    id              SERIAL,
    ride_id         INT NOT NULL,
    position        SMALLINT NOT NULL,
    wagon_id        INT NOT NULL,

    CONSTRAINT pk_ride_wagons PRIMARY KEY (id),
    CONSTRAINT fk_ride_wagons_ride_id FOREIGN KEY (ride_id) REFERENCES rides (id),
    CONSTRAINT fk_ride_wagons_wagon_id FOREIGN KEY (wagon_id) REFERENCES wagons (id),
    CONSTRAINT uq_ride_wagons_ride_position UNIQUE (ride_id, position),
    CONSTRAINT uq_ride_wagons_ride_wagon UNIQUE (ride_id, wagon_id)
);

CREATE TABLE ride_stops (
    id                      SERIAL,
    ride_id                 INT NOT NULL,
    station_id              INT NOT NULL,
    stop_order              SMALLINT NOT NULL,
    scheduled_arrival_at    TIMESTAMPTZ,
    actual_arrival_at       TIMESTAMPTZ,
    scheduled_departure_at  TIMESTAMPTZ,
    actual_departure_at     TIMESTAMPTZ,
    arrival_delay_min       SMALLINT GENERATED ALWAYS AS (
        EXTRACT(EPOCH FROM (actual_arrival_at - scheduled_arrival_at)) / 60
    ) STORED,
    departure_delay_min     SMALLINT GENERATED ALWAYS AS (
        EXTRACT(EPOCH FROM (actual_departure_at - scheduled_departure_at)) / 60
    ) STORED,
    platform                VARCHAR(10),

    CONSTRAINT pk_ride_stops PRIMARY KEY (id),
    CONSTRAINT fk_ride_stops_ride_id FOREIGN KEY (ride_id) REFERENCES rides (id),
    CONSTRAINT fk_ride_stops_station_id FOREIGN KEY (station_id) REFERENCES stations (id)
);

-- ─────────────────────────────────────────────────────────────────────────────
-- Layer 5: Tickets & Customers
-- ─────────────────────────────────────────────────────────────────────────────

CREATE TABLE customers (
    id              SERIAL,
    first_name      VARCHAR(100) NOT NULL,
    last_name       VARCHAR(100) NOT NULL,
    email           VARCHAR(200),
    phone           VARCHAR(20),
    registered_at   TIMESTAMPTZ DEFAULT NOW(),

    CONSTRAINT pk_customers PRIMARY KEY (id),
    CONSTRAINT uq_customers_email UNIQUE (email)
);

CREATE TABLE discount_cards (
    id              SERIAL,
    customer_id     INT NOT NULL,
    card_type       discount_type NOT NULL,
    card_number     VARCHAR(50) NOT NULL,
    valid_from      DATE NOT NULL,
    valid_to        DATE NOT NULL,

    CONSTRAINT pk_discount_cards PRIMARY KEY (id),
    CONSTRAINT fk_discount_cards_customer_id FOREIGN KEY (customer_id) REFERENCES customers (id),
    CONSTRAINT uq_discount_cards_card_number UNIQUE (card_number)
);

CREATE TABLE tariffs (
    id              SERIAL,
    name            VARCHAR(100),
    route_type      route_type NOT NULL,
    wagon_class     SMALLINT NOT NULL,
    discount_type   discount_type,
    price_per_km    DECIMAL(8,4) NOT NULL,
    base_price      DECIMAL(8,2),
    currency        CHAR(3) DEFAULT 'EUR',
    valid_from      DATE NOT NULL,
    valid_to        DATE,

    CONSTRAINT pk_tariffs PRIMARY KEY (id),
    CONSTRAINT chk_tariffs_wagon_class CHECK (wagon_class IN (1, 2))
);

CREATE TABLE tickets (
    id              SERIAL,
    customer_id     INT NOT NULL,
    ride_id         INT NOT NULL,
    from_station_id INT NOT NULL,
    to_station_id   INT NOT NULL,
    wagon_position  SMALLINT,
    seat_number     VARCHAR(5),
    class           SMALLINT NOT NULL,
    tariff_id       INT NOT NULL,
    price           DECIMAL(8,2) NOT NULL,
    currency        CHAR(3) DEFAULT 'EUR',
    purchased_at    TIMESTAMPTZ NOT NULL,
    status          ticket_status NOT NULL,

    CONSTRAINT pk_tickets PRIMARY KEY (id),
    CONSTRAINT fk_tickets_customer_id FOREIGN KEY (customer_id) REFERENCES customers (id),
    CONSTRAINT fk_tickets_ride_id FOREIGN KEY (ride_id) REFERENCES rides (id),
    CONSTRAINT fk_tickets_from_station_id FOREIGN KEY (from_station_id) REFERENCES stations (id),
    CONSTRAINT fk_tickets_to_station_id FOREIGN KEY (to_station_id) REFERENCES stations (id),
    CONSTRAINT fk_tickets_tariff_id FOREIGN KEY (tariff_id) REFERENCES tariffs (id),
    CONSTRAINT chk_tickets_class CHECK (class IN (1, 2))
);