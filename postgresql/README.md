# 🌐 Formula 1 2018 DB Modelling & Analysis – PostgreSQL 🏎️

---

This part of the project contains a **Dockerized PostgreSQL database** with a
relational schema for the 2018 Formula 1 season, **CSV**-based loaders and a set of
analytical **SQL** queries.

The goal is to demonstrate:
- Solid **relational modelling** (`PK`/`FK`, `CHECK`, `UNIQUE`).
- **ETL** from **CSV** into a normalized schema using **PL/pgSQL procedures**.
- Non-trivial **analytical queries** (CTEs, joins, aggregation, window-like logic).
- Fully reproducible setup via **Docker Compose** and shell scripts.

---

## ⚙️ 1. Tech Stack

- **Docker Compose** – single-instance database with named volume.
- **PostgreSQL** 18 (latest official `postgres:18-alpine` image).
- **Bash scripts** – one-command start/stop of the DB.
- **PL/pgSQL** – stored procedures for loading **CSV** data tables.

---

## 🗂️ 2. Project Layout

```text
postgresql/
├── .env                                 # Environment variables for Docker
├── docker-compose.yml                   # Standalone PostgreSQL service
├── run.sh                               # Start PostgreSQL container
├── stop.sh                              # Stop and clean up container & volumes
├── scripts/                             # One–shot database lifecycle scripts (DDL + load orchestration)
│   ├── create.sql                           # CREATE TABLE statements + constraints
│   ├── drop.sql                             # DROP TABLE statements
│   └── load.sql                             # High-level loader that calls procedures
├── procedures/                          # PL/pgSQL stored procedures for CSV → tables ETL
│   ├── load_cars_table_from_csv.sql         # Load Cars table from CSV data file
│   ├── load_drivers_table_from_csv.sql      # Load Drivers table from CSV data file
│   ├── load_race_results_table_from_csv.sql # Load Race_Results table from CSV data file
│   ├── load_races_table_from_csv.sql        # Load Races table from CSV data file
│   └── load_teams_table_from_csv.sql        # Load Teams table from CSV data file
└── queries/                             # Analytical SQL queries over the F1 2018 schema
    ├── query_1.sql          
    ├── query_2.sql         
    ├── query_3.sql       
    ├── query_4.sql     
    ├── query_5.sql       
    └── query_6.sql     
```

---

## 🤖 3. Docker & Environment Configuration


### 📝 3.1 `.env`

```.dotenv
POSTGRESQL_USERNAME=...
POSTGRESQL_PASSWORD=...
POSTGRESQL_DATABASE=f1_2018_database
POSTGRESQL_PORT=9100
```

These variables are injected into the container by `docker-compose.yml`:
- `POSTGRESQL_USERNAME` → DB superuser name.
- `POSTGRESQL_PASSWORD` → DB superuser password.
- `POSTGRESQL_DATABASE` → default database created on first start.
- `POSTGRESQL_PORT` → is mapped to container port 5432.


### 📝 3.2 `docker-compose.yml`

```yaml
# ----------------------------------------------------------
# Docker Compose – Standalone PostgreSQL database instance.
# ----------------------------------------------------------


# --------------------- Named volumes ----------------------
volumes:

  # ----------------- PostgreSQL Volume --------------------
  postgresql-db-data:
    name: postgresql-db-data                      # Optional explicit name for the volume on host


# ------------------- Service definitions ------------------
services:

  # -------------------- PostgreSQL DB ---------------------
  postgresql:
    image: postgres:18-alpine                     # Lightweight Postgres 18 on Alpine
    container_name: postgresql-db                 # Fixed container name (easier logs)
    restart: unless-stopped                       # Auto-restart unless manually stopped
    environment:                                  # Environment variables passed to the container
      - POSTGRES_USER=${POSTGRESQL_USERNAME}            # DB super-user name
      - POSTGRES_PASSWORD=${POSTGRESQL_PASSWORD}        # DB super-user password
      - POSTGRES_DB=${POSTGRESQL_DATABASE}              # Default database to create on first start
    ports:                                        # Port mappings from host to container
      - ${POSTGRESQL_PORT}:5432                         # Host POSTGRESQL_PORT → container 5432 (Postgres default)
    volumes:                                      # Volumes configuration
      - postgresql-db-data:/var/lib/postgresql        # Main PostgreSQL data directory (PGDATA) stored in a named volume
      - ../data:/${POSTGRESQL_DATABASE}/data            # Host project data directory mounted into DB container
      - ./procedures:/${POSTGRESQL_DATABASE}/procedures # Host procedures directory mounted into DB container
      - ./queries:/${POSTGRESQL_DATABASE}/queries       # Host queries directory mounted into DB container
      - ./scripts:/${POSTGRESQL_DATABASE}/scripts       # Host scripts directory mounted into DB container
```

Key points:
- Uses `postgres:18-alpine` – lightweight official image.
- Persists data in a named volume `postgresql-db-data`.
- Mounts project **SQL** files & **CSV** data into the container.

---

## ⏯️ 4. Running & Stopping the PostgreSQL Service


### ▶️ 4.1 Run

From the `postgresql/` directory:

```shell
chmod +x .

./run.sh
```

The script:
1. Reads `.env` and exports variables.
2. Runs `docker compose up -d`.
3. Prints the port where **PostgreSQL** is available, e.g.:

```text
PostgreSQL server is running on port 9100!
```

You can now connect via localhost/container **psql** client or via e.g. **DataGrip** GUI client.


### ⏸️ 4.2 Stop & Clean Up

From the `postgresql/` directory:

```shell
./stop.sh
```

The script:
1. Removes containers, images and volumes (full reset).
2. Prints the successful output to the console:

```text
PostgreSQL server has been stopped and all resources were removed successfully!
```

---

## 📄 5. SQL Scripts Overview

This project contains three key categories of **SQL** lifecycle scripts located in `postgresql/scripts/`.  
They define the full workflow for creating the schema, loading **CSV** data, and safely dropping all tables.

This file is meant to be executed **once**, right after spinning up the **PostgreSQL** container.


### 🏗️ 5.1 `create.sql` — Schema Creation

This script initializes the entire **Formula 1 2018 relational schema**.  
It creates five normalized tables:
- `Teams`
- `Cars`
- `Drivers`
- `Races`
- `Race_Results`


#### 🏁 **Table 1 — `Teams`**

**Purpose:**  
- Represents Formula 1 constructors participating in the 2018 season.

**Columns:**  
- `id SERIAL PRIMARY KEY` – surrogate key for internal relational integrity.  
- `name VARCHAR(30)` – official constructor name (e.g., **Ferrari**, **Mercedes**).  
- `nation VARCHAR(20)` – nationality of the constructor.  
- `headquarters_country VARCHAR(20)` – country where the team is based.  
- `headquarters_city VARCHAR(20)` – city of headquarters.  
- `team_director VARCHAR(20)` – name of the team principal.  
- `technical_director VARCHAR(20)` – name of the technical director.  
- `season_budget_usd INTEGER` – total budget for the 2018 season.

**Constraints:**  
- `CHECK (season_budget_usd > 0)` — prevents zero/negative budgets.  
- `UNIQUE (name)` — ensures no duplicate constructor names.  

**Role in schema:**  
- Referenced by `Cars.team_id` and `Drivers.team_id`.


#### 🏎️ **Table 2 — `Cars`**

**Purpose:**  
Stores technical details about cars built and fielded by each constructor.

**Columns:**  
- `id SERIAL PRIMARY KEY` – internal identifier.  
- `name VARCHAR(30)` – car model name (e.g., **SF71H**, **W09**).  
- `team_id INTEGER` – FK linking car to its constructor.  
- `engine VARCHAR(30)` – engine manufacturer name.  
- `power_w INTEGER` – engine output in watts.  
- `weight_kg INTEGER` – total car weight.

**Constraints:**  
- `CHECK (power_w > 0)` and `CHECK (weight_kg > 0)` — disallow invalid specs.  
- `FOREIGN KEY (team_id)` → `Teams(id)` with `ON UPDATE CASCADE` and `ON DELETE CASCADE`.

**Role in schema:**  
Defines car-engine relationships; indirectly used in analytical queries involving driver 
scoring grouped by engine type.


#### 🧑‍✈️ **Table 3 — `Drivers`**

**Purpose:**  
Stores demographic and career information about Formula 1 drivers.

**Columns:**  
- `id SERIAL PRIMARY KEY` – internal surrogate identifier.  
- `name VARCHAR(20)` – driver’s full name (unique).  
- `birthdate DATE` – driver birthdate.  
- `height_cm INTEGER` – height in centimeters.  
- `weight_kg INTEGER` – weight in kilograms.  
- `nationality_country VARCHAR(20)` – nationality (country).  
- `nationality_city VARCHAR(20)` – city of origin.  
- `team_id INTEGER` – FK to the constructor the driver represents.  
- `championships INTEGER` – number of world championships won to date.

**Constraints:**  
- `CHECK (birthdate >= '1950-01-01')` — enforces realistic age bounds.  
- `CHECK` on height, weight, and championships — prevents invalid values.  
- `UNIQUE (name)` — no duplicate driver identities.  
- `FOREIGN KEY (team_id)` → `Teams(id)` with cascading updates/deletes.

**Role in schema:**  
A central entity for analytical queries involving scoring, wins, records, and comparisons 
between champions and non-champions.


#### 🏟️ **Table 4 — `Races`**

**Purpose:**  
Stores metadata about each Grand Prix event.

**Columns:**  
- `id SERIAL PRIMARY KEY` – unique race identifier.  
- `date DATE` – date of the GP event.  
- `country VARCHAR(20)` – hosting country.  
- `city VARCHAR(20)` – hosting city.  
- `track VARCHAR(40)` – name of the racing circuit.  
- `temperature_c INTEGER` – race-day ambient temperature.  
- `was_rainy BOOLEAN` – whether rain affected the race.  
- `laps INTEGER` – number of laps raced.  
- `fans INTEGER` – number of spectators in attendance.

**Constraints:**  
- `CHECK (date between '2018-01-01' and '2019-01-01')` — ensures dataset consistency.  
- `CHECK (temperature_c >= 0)`, `CHECK (laps > 0)`, `CHECK (fans > 0)` — disallow illogical values.  
- `UNIQUE (track)` — prevents duplicate events on the same circuit.

**Role in schema:**  
Referenced by `Race_Results.race_id` and used in analytical queries 
(e.g., rainy & hot races, Vettel's wins revenue calculation).


#### 🏁 **Table 5 — `Race_Results`**

**Purpose:**  
Represents granular performance data for each driver at each Grand Prix.

**Columns:**  
- `race_id INTEGER` – FK referencing the race.  
- `driver_id INTEGER` – FK referencing the driver.  
- `start_position INTEGER` – starting grid position.  
- `finish_position INTEGER` – finishing result.  
- `score INTEGER` – points awarded.  
- `was_race_record BOOLEAN` – whether the driver set a lap record in that race.

**Constraints:**  
- `CHECK` on starting/finishing positions and score — ensures valid race results.  
- `FOREIGN KEY (race_id)` → `Races(id)` with cascades.  
- `FOREIGN KEY (driver_id)` → `Drivers(id)` with cascades.  
- **Composite Primary Key `(race_id, driver_id)`** — guarantees one result per driver per race.

**Role in schema:**  
Central for analytical workloads — enabling:
- scoring aggregations,  
- champion vs. non-champion comparisons,  
- shortest-lap record identification,  
- engine-based performance analysis,  
- revenue estimation for specific race outcomes.


### 📥 5.2 `load.sql` — Data Loading

This script coordinates all data loading operations from **CSV** into the database.  
It does **not** contain raw **SQL** inserts; instead, it delegates the work to stored procedures.

What it does:
1. Defines the absolute paths to all **CSV** files mounted inside the container.
2. Calls five **PL/pgSQL** procedures:
   - `load_teams_table_from_csv`
   - `load_races_table_from_csv`
   - `load_cars_table_from_csv`
   - `load_drivers_table_from_csv`
   - `load_race_results_table_from_csv`
3. Each procedure performs:
   - Loading **CSV** → temporary staging table
   - Validation and lookup of foreign-key references
   - Insertion into the normalized tables
4. Ends with a detailed `NOTICE` listing all successfully processed **CSV** files.

This script is designed for **repeatable ETL** — you can reload the dataset after running `drop.sql`.


### 🗑️ 5.3 `drop.sql` — Safe Schema Teardown

This script removes all database tables in the correct dependency order.
Highlights:
- Drops tables ensuring all foreign-key references and dependent objects are removed.
- The order guarantees no constraint violations:
     1. `Race_Results`
     2. `Drivers`
     3. `Cars`
     4. `Races`
     5. `Teams`
- Uses `IF EXISTS` to avoid errors if the tables were never created.
- Prints a final `NOTICE` confirming the schema was fully removed.

Use this script whenever you want a **clean reset** of the **PostgreSQL** database.

---

## 🧬 6. PL/pgSQL Procedures Overview

Inside the `postgresql/procedures/` folder live five **PL/pgSQL** procedures.  
Each procedure follows the same robust ETL pattern:


### 🔍 What all procedures do:

- Create a temporary staging table matching the structure of the **CSV** file.
- Load the **CSV** using **PostgreSQL**’s high-performance `COPY` command.
- Resolve foreign keys (where necessary) by joining against existing tables.
- Insert cleaned, validated rows into the main normalized tables.
- Drop the staging table.
- Produce a success `NOTICE` with the file path.


### 🪛 Example responsibilities:

- `load_cars_table_from_csv.sql`  
Looks up `Teams.id` based on team name before inserting into `Cars`.

- `load_drivers_table_from_csv.sql`  
Converts team names to team IDs and loads driver metadata.

- `load_races_table_from_csv.sql`  
Loads race metadata such as date, track, laps, weather conditions.

- `load_teams_table_from_csv.sql`  
Inserts constructors (teams) with budgets, directors, and HQ information.

- `load_race_results_table_from_csv.sql`  
Maps `track → race_id` and `driver → driver_id` before inserting race results.

---

## 📊 7. Analytical SQL Queries

Inside the `postgresql/queries/` directory are six analytical **SQL** files.  
They demonstrate non-trivial relational processing using:

- **JOINs**
- **GROUP BY & aggregation**
- **CTEs (WITH clauses)**
- **Sorting & filtering**
- **Conditional logic (`CASE`)**


### 🧿 The queries include:

1. **Rainy & Hot Races**
2. **Teams with the Lowest Total Driver Scores**
3. **Shortest-Lap Record Race per Driver**
4. **Average Points per Engine Type**
5. **Season Performance Comparison (Champions vs. Non-Champions)**
6. **Ticket Revenue from Sebastian Vettel’s Wins**

---

## 🏁 8. Summary & Key Takeaways

This **PostgreSQL** module demonstrates a complete, production-style relational data workflow
built around the 2018 Formula 1 season dataset. It brings together database design,
repeatable infrastructure, automated ETL, and analytical processing. Below are the core
characteristics and accomplishments of this implementation.


### 🧱 8.1 Relational Modelling Excellence

The schema is intentionally normalized and illustrates essential relational-database design
principles:
- Surrogate primary keys (`SERIAL`) for stable row identity.
- Semantic foreign keys connecting `Teams`, `Cars`, `Drivers`, `Races`, and `Race_Results`.
- `CHECK` constraints to enforce data validity (e.g., positive budgets, realistic dates,
  non-zero laps, valid driver attributes).
- `UNIQUE` constraints to prevent duplicated business entities (team names, driver names,
  track names).
- Cascading `ON UPDATE` / `ON DELETE` behavior to maintain referential integrity automatically.


### ⚙️ 8.2 Docker-Automated Lifecycle

The project is fully reproducible thanks to:
- A dedicated `docker-compose.yml` using the lightweight `postgres:18-alpine` image.
- Persistent storage through named volumes.
- Automatic environment configuration via `.env`.
- One-command bootstrapping (`run.sh`) and teardown (`stop.sh`).


### 🔄 8.3 ETL Pipeline Using PL/pgSQL Procedures

A major component of this project is the data-loading system implemented with **PL/pgSQL**.
Key features include:
- Use of temporary staging tables for **CSV** import.
- High-performance ingestion via **PostgreSQL**’s native `COPY` command.
- Foreign-key resolution during ETL (e.g. resolving team names → team IDs).
- Centralized orchestration through the `load.sql` script.
- Robust exception handling and cleanup inside each procedure.


### 📂 8.4 External Data Integration

All tables are populated from external **CSV** files provided in the project’s `data/` directory.
The system:
- Uses absolute paths mounted into the container.
- Validates data through schema constraints.
- Allows full dataset reloads after teardown (`drop.sql` → `create.sql` → `load.sql`).


### 📊 8.5 Analytical SQL Techniques

The analytical queries included in the `queries/` directory showcase advanced **SQL** usage:
- Multi-table `JOIN`s.
- Aggregations and grouping by different semantic dimensions.
- Common Table Expressions (CTEs) for multi-step logic.
- Conditional analysis using `CASE`.
- Domain-specific insights (e.g. team scoring, engine performance, revenue estimation).
