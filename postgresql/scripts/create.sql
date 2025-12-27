-- Set logging level to NOTICE
SET client_min_messages TO NOTICE;

------------------------------------------------------------------------------------------------------------------------
/*
Table create scripts for PostgreSQL – Formula 1 2018 DB.

This script creates five tables: "Teams", "Cars", "Drivers",
"Races" and "RaceResults" with the necessary constraints and relations.

Workflow:
    1. Create "Teams" – core entity for constructors.
    2. Create "Cars" – each car belongs to exactly one team.
    3. Create "Drivers" – each driver races for exactly one team.
    4. Create "Races" – calendar of events.
    5. Create "RaceResults" – result of a driver in a specific race.

Relations:
    - Cars.team_id → Teams.id
    - Drivers.team_id → Teams.id
    - Race_Results.race_id → Races.id
    - Race_Results.driver_id → Drivers.id
*/
------------------------------------------------------------------------------------------------------------------------
-- Table creation for "Teams"
------------------------------------------------------------------------------------------------------------------------

CREATE TABLE Teams (
    id SERIAL PRIMARY KEY,
    name VARCHAR(30) NOT NULL,
    nation VARCHAR(20) NOT NULL,
    headquarters_country VARCHAR(20) NOT NULL,
    headquarters_city VARCHAR(20) NOT NULL,
    team_director VARCHAR(20) NOT NULL,
    technical_director VARCHAR(20) NOT NULL,
    season_budget_usd INTEGER NOT NULL,


    CONSTRAINT chk__teams__season_budget_usd CHECK (season_budget_usd > 0),

    CONSTRAINT uq__teams__name UNIQUE (name)
);

-- Output success message
DO $$
BEGIN
    RAISE NOTICE 'Table "Teams" successfully created!';
END $$;

------------------------------------------------------------------------------------------------------------------------
-- Table creation for "Races"
------------------------------------------------------------------------------------------------------------------------

CREATE TABLE Races (
    id SERIAL PRIMARY KEY,
    date DATE NOT NULL,
    country VARCHAR(20) NOT NULL,
    city VARCHAR(20) NOT NULL,
    track VARCHAR(40) NOT NULL,
    temperature_c INTEGER NOT NULL,
    was_rainy BOOLEAN NOT NULL,
    laps INTEGER NOT NULL,
    fans INTEGER NOT NULL,


    CONSTRAINT chk__races__date CHECK (date >= '2018-01-01' AND date < '2019-01-01'),
    CONSTRAINT chk__races__temperature_c CHECK (temperature_c >= 0),
    CONSTRAINT chk__races__laps CHECK (laps > 0),
    CONSTRAINT chk__races__fans CHECK (fans > 0),

    CONSTRAINT uq__races__track UNIQUE (track)
);

-- Output success message
DO $$
BEGIN
    RAISE NOTICE 'Table "Races" successfully created';
END $$;

------------------------------------------------------------------------------------------------------------------------
-- Table creation for "Cars"
------------------------------------------------------------------------------------------------------------------------

CREATE TABLE Cars (
    id SERIAL PRIMARY KEY,
    name VARCHAR(30) NOT NULL,
    team_id INTEGER NOT NULL,
    engine VARCHAR(30) NOT NULL,
    power_w INTEGER NOT NULL,
    weight_kg INTEGER NOT NULL,


    CONSTRAINT chk__cars__power_w CHECK (power_w > 0),
    CONSTRAINT chk__cars__weight_kg CHECK (weight_kg > 0),

    CONSTRAINT fk__cars__team_id FOREIGN KEY (team_id) REFERENCES Teams (id) ON UPDATE CASCADE ON DELETE CASCADE
);

-- Output success message
DO $$
BEGIN
    RAISE NOTICE 'Table "Cars" successfully created!';
END $$;

------------------------------------------------------------------------------------------------------------------------
-- Table creation for "Drivers"
------------------------------------------------------------------------------------------------------------------------

CREATE TABLE Drivers (
    id SERIAL PRIMARY KEY,
    name VARCHAR(20) NOT NULL,
    birthdate DATE NOT NULL,
    height_cm INTEGER NOT NULL,
    weight_kg INTEGER NOT NULL,
    nationality_country VARCHAR(20) NOT NULL,
    nationality_city VARCHAR(20) NOT NULL,
    team_id INTEGER NOT NULL,
    championships INTEGER NOT NULL,


    CONSTRAINT chk__drivers__birthdate CHECK (birthdate >= '1950-01-01'),
    CONSTRAINT chk__drivers__height_cm CHECK (height_cm > 0),
    CONSTRAINT chk__drivers__weight_kg CHECK (weight_kg > 0),
    CONSTRAINT chk__drivers__championships CHECK (championships >= 0),

    CONSTRAINT fk__drivers__team_id FOREIGN KEY (team_id) REFERENCES Teams (id) ON UPDATE CASCADE ON DELETE CASCADE,

    CONSTRAINT uq__drivers__name UNIQUE (name)
);

-- Output success message
DO $$
BEGIN
    RAISE NOTICE 'Table "Drivers" successfully created!';
END $$;

------------------------------------------------------------------------------------------------------------------------
-- Table creation for "RaceResults"
------------------------------------------------------------------------------------------------------------------------

CREATE TABLE Race_Results (
    race_id INTEGER NOT NULL,
    driver_id INTEGER NOT NULL,
    start_position INTEGER NOT NULL,
    finish_position INTEGER NOT NULL,
    score INTEGER NOT NULL,
    was_race_record BOOLEAN NOT NULL,


    CONSTRAINT chk__race_results__start_position CHECK (start_position > 0),
    CONSTRAINT chk__race_results__finish_position CHECK (finish_position > 0),
    CONSTRAINT chk__race_results__score CHECK (score >= 0),

    CONSTRAINT fk__race_results__race_id FOREIGN KEY (race_id) REFERENCES Races (id) ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk__race_results__driver_id FOREIGN KEY (driver_id) REFERENCES Drivers (id) ON UPDATE CASCADE
        ON DELETE CASCADE,

    -- Composite primary key: one result per (race_id, driver_id)
    CONSTRAINT pk__race_results__race_id_driver_id PRIMARY KEY (race_id, driver_id)
);

-- Output success message
DO $$
BEGIN
    RAISE NOTICE 'Table "Race_Results" successfully created!';
END $$;

------------------------------------------------------------------------------------------------------------------------
-- Final success message
------------------------------------------------------------------------------------------------------------------------

DO $$
BEGIN
    RAISE NOTICE 'DB "Formula 1 2018" successfully initialized!';
END $$;
