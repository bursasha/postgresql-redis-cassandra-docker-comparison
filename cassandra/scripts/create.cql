------------------------------------------------------------------------------------------------------------------------
/*
Keyspace and table create script for Cassandra – Formula 1 2018 DB.

This script defines a simple Cassandra data model that mirrors the
relational structure of the PostgreSQL "Formula 1 2018" database:
    - Keyspace: "f1_2018_keyspace".
    - Tables: "Teams", "Cars", "Drivers", "Races", "Race_Results".

IMPORTANT DIFFERENCES vs PostgreSQL:
    - No SERIAL / auto-increment: all ids are plain INT and must be
      assigned by the application or import scripts.
    - No CHECK constraints, FOREIGN KEYS or UNIQUE constraints:
      all integrity rules must be enforced by the application layer.
    - PRIMARY KEY defines the physical data model (partitioning + clustering),
      not just logical identity.

How to run:
    - Inside the Cassandra Docker container:
          cqlsh -f /f1_2018_keyspace/scripts/create.cql
*/
------------------------------------------------------------------------------------------------------------------------
-- 1. Keyspace creation – "f1_2018_keyspace"

-- For a single-node development setup, a simple NetworkTopologyStrategy
-- with replication_factor = 1 is sufficient.
------------------------------------------------------------------------------------------------------------------------

CREATE KEYSPACE f1_2018_keyspace

WITH replication = {
    'class': 'NetworkTopologyStrategy',
    'datacenter1': 1
}

AND durable_writes = true;

-- Use the keyspace for all subsequent statements
USE f1_2018_keyspace;

------------------------------------------------------------------------------------------------------------------------
-- 2. Table creation - "Teams"

-- Logical equivalent of PostgreSQL table:
--     Teams(name, nation, headquarters_country, headquarters_city,
--           team_director, technical_director, season_budget_usd)

-- Notes:
--     - No CHECK(season_budget_usd > 0) and no UNIQUE(name) in Cassandra.
--     - PRIMARY KEY (name) → each team is stored by its name.
------------------------------------------------------------------------------------------------------------------------

CREATE TABLE Teams (
    name text,
    nation text,
    headquarters_country text,
    headquarters_city text,
    team_director text,
    technical_director text,
    season_budget_usd int,


    PRIMARY KEY (name)
);

------------------------------------------------------------------------------------------------------------------------
-- 3. Table creation - "Races"

-- Logical equivalent of PostgreSQL table:
--     Races(when, country, city, track, temperature_c,
--           was_rainy, laps, fans)

-- Notes:
--     - No CHECK constraints and no UNIQUE(track).
--     - PRIMARY KEY (track) – one row per race track.
------------------------------------------------------------------------------------------------------------------------

CREATE TABLE Races (
    date date,
    country text,
    city text,
    track text,
    temperature_c int,
    was_rainy boolean,
    laps int,
    fans int,


    PRIMARY KEY (track)
);

------------------------------------------------------------------------------------------------------------------------
-- 4. Table creation - "Cars"

-- Logical equivalent of PostgreSQL table:
--     Cars(name, team, engine, power_w, weight_kg)

-- Notes:
--     - No FK(team_id → Teams.id) and no CHECK constraints.
--     - PRIMARY KEY (name) – one row per car name.
------------------------------------------------------------------------------------------------------------------------

CREATE TABLE Cars (
    name text,
    team text,
    engine text,
    power_w int,
    weight_kg int,


    PRIMARY KEY (name)
);

------------------------------------------------------------------------------------------------------------------------
-- 5. Table creation - "Drivers"

-- Logical equivalent of PostgreSQL table:
--     Drivers(name, birthdate, height_cm, weight_kg,
--             nationality_country, nationality_city,
--             team, championships)

-- Notes:
--     - No FK(team_id → Teams.id), no UNIQUE(name), no CHECK constraints.
--     - PRIMARY KEY (name) – one row per driver name.
------------------------------------------------------------------------------------------------------------------------

CREATE TABLE Drivers (
    name text,
    birthdate date,
    height_cm int,
    weight_kg int,
    nationality_country text,
    nationality_city text,
    team text,
    championships int,


    PRIMARY KEY (name)
);

------------------------------------------------------------------------------------------------------------------------
-- 6. Table creation - "Race_Results"

-- Logical equivalent of PostgreSQL table:
--     Race_Results(
--         track, driver, start_position, finish_position,
--         score, was_race_record
--     )

-- Cassandra data model:
--     - Partition key: track
--     - Clustering key: driver
--     → Within each race, results are grouped (partitioned) by track and
--       clustered by driver.

-- Notes:
--     - No foreign keys to Races/Drivers and no CHECK constraints.
------------------------------------------------------------------------------------------------------------------------

CREATE TABLE Race_Results (
    track text,
    driver text,
    start_position int,
    finish_position int,
    score int,
    was_race_record boolean,


    PRIMARY KEY (track, driver)
);
