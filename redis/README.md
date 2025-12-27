# 🚀 Formula 1 2018 DB Modelling & Analysis – Redis 🏎️

---

This part of the project contains a **Dockerized Redis database** with a
key-value–oriented representation of the 2018 Formula 1 season and a set of
analytical **Lua scripts**, executed server-side using **Redis**'s `EVAL` mechanism.

Unlike **PostgreSQL**, **Redis** does not provide relational querying or joins, so all
analysis is implemented manually in **Lua** using:
- **Cursor-based `SCAN` iteration**  
- **Hash lookups (`HGET` / `HMGET`)**  
- **In-memory aggregations (Lua tables)**  
- **Sorting, grouping, and filtering implemented in Lua**  

The goal is to demonstrate:
- How to model semi-structured Formula 1 data in **Redis** using **hashes**.  
- How to perform analytical computations without **SQL**, using **Lua logic instead of queries**.  
- How to efficiently traverse large datasets with `SCAN` instead of `KEYS`.  
- How to execute reusable analytical pipelines with `redis-cli --eval`.  

---

## ⚙️ 1. Tech Stack

- **Docker Compose** – single-instance Redis with authentication and persistence.  
- **Redis 8 (alpine)** – lightweight, optimized key-value store (latest official `resis:8-alpine` image).  
- **Lua scripting (`EVAL`)** – computation layer replacing **SQL**.  
- **Hash-based modelling** – Redis hash structures for races, teams, drivers, cars, and race results.  
- **Cursor scanning (`SCAN`)** – non-blocking key traversal for analytical workloads.

---

## 🗂️ 2. Project Layout

```text
redis/
├── .env                              # Runtime configuration for Redis container
├── docker-compose.yml                # Standalone Redis 8 instance
├── run.sh                            # Start Redis stack
├── stop.sh                           # Stop stack and cleanup
├── scripts/                          # Data load / cleanup scripts
│   ├── create_cars_keyspace.redis
│   ├── create_drivers_keyspace.redis
│   ├── create_race_results_keyspace.redis
│   ├── create_races_keyspace.redis
│   ├── create_teams_keyspace.redis
│   └── drop_all_keyspaces.redis
└── queries/                          # Analytical queries implemented in Lua
    ├── query_1.lua
    ├── query_2.lua
    ├── query_3.lua
    ├── query_4.lua
    └── query_5.lua
```

---

## 🤖 3. Docker & Environment Configuration

This **Redis** module is fully containerized using **Docker Compose**, enabling a reproducible,
self-contained in-memory analytics environment. Configuration is driven by a `.env` file
and a lightweight **Redis 8 Alpine**-based container.


### 📝 3.1 `.env`

```.dotenv
REDIS_PASSWORD=...
REDIS_DATABASE_COUNT=1
REDIS_KEYSPACE=f1_2018_keyspace
REDIS_PORT=9200
```

These variables are injected into the container by `docker-compose.yml`:
- `REDIS_PASSWORD` → Password required for all **Redis** commands (`AUTH`).
- `REDIS_DATABASE_COUNT` → How many logical **Redis** databases to configure.
- `REDIS_KEYSPACE` → Logical prefix used when mounting queries/scripts inside the container.
- `REDIS_PORT` → Host port mapped to **Redis** port 6379 inside the container.


### 📝 3.2 `docker-compose.yml`

```yaml
# ----------------------------------------------------------
# Docker Compose – Standalone Redis database instance.
# ----------------------------------------------------------


# --------------------- Named volumes ----------------------
volumes:

  # ------------------- Redis Volume -----------------------
  redis-db-data:
    name: redis-db-data                              # Optional explicit name for the volume on host


# ------------------- Service definitions ------------------
services:

  # ----------------------- Redis DB -----------------------
  redis:
    image: redis:8-alpine                            # Lightweight Redis 8 on Alpine
    container_name: redis-db                         # Fixed container name (easier logs)
    restart: unless-stopped                          # Auto-restart unless manually stopped
    environment:                                     # Environment variables passed to the container
      - REDIS_PASSWORD=${REDIS_PASSWORD}                   # Redis AUTH password
      - REDIS_DATABASE_COUNT=${REDIS_DATABASE_COUNT}       # Number of logical databases
      - REDIS_KEYSPACE=${REDIS_KEYSPACE}                   # Logical project keyspace name
    command: [                    # Overrides the default Redis startup command and injects runtime configuration values
        "redis-server",                                    # Start redis-server
        "--requirepass", "${REDIS_PASSWORD}",              # Password authentication (--requirepass)
        "--databases", "${REDIS_DATABASE_COUNT}",          # Configured number of logical databases (--databases)
        "--appendonly", "yes",                 # Append-only file enabled for persistence across restarts (--appendonly)
    ]
    ports:                                           # Port mappings from host to container
      - ${REDIS_PORT}:6379                                 # Host REDIS_PORT → container 6379 (Redis default)
    volumes:                                         # Volumes configuration
      - redis-db-data:/data                                # Persistent Redis data (RDB/AOF) in a named volume
      - ./queries:/${REDIS_KEYSPACE}/queries               # Host queries directory mounted into DB container
      - ./scripts:/${REDIS_KEYSPACE}/scripts               # Host scripts directory mounted into DB container
```

Key points:
- Uses `redis:8-alpine` — a minimal, fast, production-ready image.
- Enforces password authentication with `--requirepass`.
- Enables append-only file (AOF) persistence to survive restarts.
- Mounts project directories (`queries/`, `scripts/`) into a logical **Redis** namespace.
- Automatically configures **Redis** to use the number of logical DBs defined in `.env`.
- Fully reproducible: the environment can be destroyed and recreated identically at any time.

---

## ⏯️ 4. Running & Stopping the Redis Service


### ▶️ 4.1 Run

From the `redis/` directory:

```shell
chmod +x .

./run.sh
```

The script:
1. Reads `.env` and exports variables.
2. Runs `docker compose up -d`.
3. Prints the port where **Redis** is available, e.g.:

```text
Redis server is running on port 9200!
```

You can now connect via localhost/container **redis** client or via e.g. **DataGrip** GUI client.


### ⏸️ 4.2 Stop & Clean Up

From the `redis/` directory:

```shell
./stop.sh
```

The script:
1. Removes containers, images and volumes (full reset).
2. Prints the successful output to the console:

```text
Redis server has been stopped and all resources were removed successfully!
```

---

## 📄 5. Redis Scripts Overview

This project includes five key **Redis initialization scripts** located in `redis/scripts/`.  
They define the complete workflow for creating logical keyspaces, populating them with
Formula 1 data, and resetting the entire Redis instance when needed.

Unlike **PostgreSQL**, **Redis does not provide any built-in mechanism for loading data from external files**.  
There is no `COPY`, no bulk CSV import, no native file access inside the container.

For this reason, all dataset initialization in this project is implemented manually using  
**Redis command scripts (`*.redis`) executed through redis-cli**.  
These scripts explicitly issue hundreds of `HSET` operations to populate Hash structures.

**Redis** also does not enforce schemas, types, foreign keys, or constraints.  
The project emulates relational structure through **naming conventions** and **logical keyspaces**:

```redis
teams:<id>
cars:<id>
drivers:<id>
races:<id>
race_results:<race_id>:<driver_id>
```


### 🏗️ 5.1 `create_teams_keyspace.redis` — Teams Dataset Initialization

**Purpose:**  
Initializes the `Teams` dataset (team id 1–10).  
Each team is represented as a Redis **Hash** under:

```redis
teams:<id>
```

**Fields stored per team:**
- `name` — full constructor name.
- `nation` — racing nationality.  
- `headquarters_country`, `headquarters_city`.  
- `team_director`, `technical_director`.  
- `season_budget_usd` — integer budget value.

**Workflow:**
1. For every team id from 1 to 10:  
   - Create/update the Hash key using `HSET`.
   - Set all metadata fields.  
2. Safe to re-run — existing Hashes are updated field-by-field.

**Example usage:**

```redis
HGETALL teams:1
KEYS teams:*
```


### 🚗 5.2 `create_cars_keyspace.redis` — Cars Dataset Initialization

**Purpose:**  
Populates the `Cars` dataset (car id 1–10).  
Each car is stored as a Hash:

```redis
cars:<id>
```

**Fields per car:**
- `name` — 2018 chassis name.  
- `team_id` — FK-like reference to `teams:<team_id>`.  
- `engine` — engine manufacturer.  
- `power_w` — engine power.  
- `weight_kg` — car weight.  

**Workflow:**
1. For each car id:
   - Create / update `cars:<id>`.
   - Insert all fields using `HSET`.
2. Script is idempotent; can be executed repeatedly.

**Inspecting cars:**

```redis
HGETALL cars:3
KEYS cars:*
```


### 🧑‍✈️ 5.3 `create_drivers_keyspace.redis` — Drivers Dataset Initialization

**Purpose:**  
Initializes the `Drivers` dataset (driver id 1–20).

Each driver is represented as:

```redis
drivers:<id>
```

**Fields include:**
- `name`.
- `birthdate` (ISO date).  
- `height_cm`, `weight_kg`.  
- `nationality_country`, `nationality_city`.  
- `team_id` — FK-like link.  
- `championships` — integer count.  

**Workflow:**
1. For every driver id:
   - Create/update `drivers:<id>` with `HSET`.
2. Re-running the script safely overwrites values.

**Usage examples:**

```redis
HGETALL drivers:6
KEYS drivers:*
```


### 🏟️ 5.4 `create_races_keyspace.redis` — Races Metadata Initialization

**Purpose:**  
Populates the `Races` dataset (race id 1–21), each as:

```redis
races:<id>
```

**Metadata fields:**
- `date`.  
- `country`, `city`.  
- `track` — circuit name.  
- `temperature_c`.  
- `was_rainy` ("true"/"false").  
- `laps`. 
- `fans`.  

**Workflow:**
1. For each race:
   - Create/update the Hash with `HSET`.  
2. Idempotent: fields are overwritten on re-run.

**Usage:**

```redis
HGETALL races:1
KEYS races:*
```


## 🏁 5.5 `create_race_results_keyspace.redis` — Race-by-Race Performance

**Purpose:**  
Stores a driver’s performance in each race using **composite keys**:

```redis
race_results:<race_id>:<driver_id>
```

This mimics a junction table in **SQL**.

**Fields include:**
- `race_id`, `driver_id`.  
- `start_position`, `finish_position`.  
- `score`.  
- `was_race_record` ("true"/"false").  

**Workflow:**
1. For every race + driver combination:
   - Create/update the corresponding Hash.
   - Populate all numeric and boolean fields.  
2. Script supports safe re-execution (no deletes).

**Inspecting entries:**

```redis
HGETALL race_results:10:1
KEYS race_results:*
```


### 🗑️ 5.6 `drop_all_keyspaces.redis` — Reset All Redis Data

**Purpose:**  
Provides a complete teardown of the project datasets by removing **all** keys
from the **Redis** instance.

**What it does:**
- Executes:

```redis
FLUSHALL
```

- This deletes:
  - all `teams:*`.
  - all `cars:*`.
  - all `drivers:*`.
  - all `races:*`.
  - all `race_results:*`.
  - **and any other keys** stored in this **Redis** instance.

**Warning:**  
`FLUSHALL` is irreversible and removes **every key**, not only the project keyspaces.

Use only when you want a completely clean **Redis** instance.

---

## 📊 6. Analytical Redis Lua Queries

Inside the `redis/queries/` directory are **five analytical Lua scripts**.  
Unlike **SQL**, **Redis** does **not** support server-side querying, `JOIN`s, grouping, or filtering.  
To enable analytical workloads similar to **SQL**, this project uses:
- **Lua scripts executed inside Redis** via `EVAL` / `--eval`.
- **`SCAN`-based iteration** for non-blocking traversal of keys.
- **Hash lookups (`HGET` / `HGETALL`)** to retrieve structured data.
- **In-memory aggregation** using **Lua** tables
- **Custom sorting and computation logic**.

This effectively recreates analytical query capabilities **on top of Redis**,  
without needing **Redis Stack**, **RedisJSON**, **RediSearch**, or any modules.


### 🔧 A Note on Lua Inside Redis

**Redis** embeds a lightweight **Lua 5.1 interpreter**.  
**Lua** scripts allow:
- atomic execution,
- low latency,
- data-local computation (no data transferred to the client),
- ability to implement **SQL**-like logic manually.

**Lua** is:
- a minimal scripting language (small syntax, extremely fast),
- embedded directly inside **Redis**,
- perfect for writing short analytical or transformation scripts.

**Redis** exposes its commands through `redis.call()`, e.g.:

```redis
redis.call('HGET', 'drivers:1', 'name')
```

**Lua** tables are used as:
- hash maps → `{ key = value }`.
- dynamic arrays → `{ value1, value2, value3 }`.

All analytical work in this project is built using:
- **Lua** loops (`for`, `repeat … until`).
- **Redis** `SCAN` iteration.
- Table sorting (`table.sort`).
- Numeric aggregation (`tonumber()`).
- String formatting (`string.format`).

**Redis** becomes capable of performing **complex analytical workloads**, even though it is a **NoSQL** 
key-value store without native query operators.


## 🧿 The analytical queries include:

1. **Rainy & Hot Races**  
   Count rainy races with temperature > 25°C and compute total spectators.

2. **Teams With the Lowest Total Driver Scores**  
   Sum driver scores per team, find the two worst teams, and list their cars.

3. **Average Points per Engine Type**  
   Join teams, cars, drivers, and race results to compute engine-based averages.

4. **Season Performance: Champions vs Non-Champions**  
   Compare average 2018 points for champion vs. non-champion drivers.

5. **Ticket Revenue From Sebastian Vettel’s Wins**  
   Compute number of Vettel wins, spectators at those races, and revenue assuming $80 per ticket.

---

## 🏁 8. Summary & Key Takeaways

This **Redis** module demonstrates a complete, production-style **in-memory data workflow**
for the 2018 Formula 1 season dataset.  
Instead of relational tables, this part of the project models all entities using **Redis Hash
structures**, custom **keyspace conventions**, and a suite of **Lua analytical scripts** that
simulate **SQL**-like processing.

The module highlights:
- Clean dataset modelling without schemas.
- Fast, memory-resident execution of analytical logic.
- Reproducible Dockerized infrastructure.
- Efficient use of **Redis** `SCAN` iteration and server-side Lua evaluation.
- Techniques for emulating relational reasoning in a key–value environment.


### 🧱 8.1 Data Modelling in a Schema-less System

**Redis** has no built-in table structures, no foreign keys, and no constraints.  
The project therefore establishes a **consistent key-naming convention** to mimic relational
semantics:
- `teams:<id>`.
- `cars:<id>`.
- `drivers:<id>`.
- `races:<id>`.
- `race_results:<race_id>:<driver_id>`.

This approach provides:
- Clear namespacing and predictable lookup patterns.
- FK-like references (e.g., `team_id`, `driver_id`, `race_id`) stored as simple scalar fields.
- Idempotent dataset creation via `HSET`, enabling safe re-execution of all scripts.
- Human-readable, debuggable structures that map cleanly onto the **PostgreSQL** schema.

Although **Redis** cannot enforce constraints, the dataset is **strictly structured** through
project conventions and script organization.


### ⚙️ 8.2 Docker-Automated Lifecycle

The **Redis** environment is entirely reproducible thanks to:

- A dedicated `docker-compose.yml` using the lightweight `redis:8-alpine` image.
- Named volumes for durable persistence across restarts (`redis-db-data`).
- Configuration passed via `.env` (password, port, database count, keyspace name).
- One-command startup (`run.sh`) and teardown (`stop.sh`).
- Automatic injection of authentication (`--requirepass`) and AOF persistence (`--appendonly yes`).

This ensures:
- Identical environments across machines.
- Zero manual configuration.
- Runtime safety via password protection.
- Guaranteed data durability through AOF journaling.


### 🔄 8.3 Script-Driven Dataset Initialization

Because **Redis** **cannot load CSV files directly** and does not support table-like bulk imports,
the project provides a suite of deterministic initialization scripts:
- `create_teams_keyspace.redis`.
- `create_cars_keyspace.redis`.
- `create_drivers_keyspace.redis`.
- `create_races_keyspace.redis`.
- `create_race_results_keyspace.redis`.

These scripts:
- Populate the entire dataset using only Redis-native commands (`HSET`, etc.).
- Provide deterministic and idempotent initialization.
- Fully mirror the **PostgreSQL** dataset structure.
- Can be executed multiple times without causing duplication or inconsistencies.

The accompanying teardown script:
- `drop_all_keyspaces.redis`

performs a clean reset using `FLUSHALL`, restoring the instance to a blank state.


### 📈 8.4 In-Memory Analytical Processing With Lua

Redis Lua scripts in `redis/queries/` emulate multi-table **SQL** queries:
- `query_1.lua` — Rainy & hot races.
- `query_2.lua` — Teams with the lowest total driver score.  
- `query_3.lua` — Average points per engine type.  
- `query_4.lua` — Champions vs. non-champions season performance.  
- `query_5.lua` — Ticket revenue from Sebastian Vettel’s victories.  

Key **Lua**/**Redis** techniques demonstrated:
- **Efficient `SCAN` iteration**  
  Avoids blocking the event loop and supports large datasets gracefully.

- **Composite key modelling**  
  (`race_results:<race_id>:<driver_id>`) to simulate **SQL** junction tables.

- **Hash retrieval via `HGET`/`HGETALL`**  
  Used to mimic field-based row access.

- **In-memory aggregations, maps, grouping, and sorting**  
  Recreates **SQL**-like analytical behavior without a query engine.

- **Server-side execution**  
  Avoids network roundtrips; all logic executes atomically inside **Redis**.

These scripts illustrate how **Redis** can be extended into a lightweight analytical engine despite
having no native relational features.


### 🧪 8.5 Emulating SQL Logic Without SQL

Although **Redis** has no `JOINs`, `GROUP BY`, `ORDER BY`, window functions, or CTEs, the project
simulates equivalent behaviors using:
- Manual traversal of relevant keyspaces.
- Lua tables acting as grouping buckets (e.g., by team, driver, engine).
- Post-processing phases for sorting or ranking.
- Manual FK resolution using key conventions (`drivers:<id>`, etc.).
- Iterative accumulation for aggregates (`SUM`, `COUNT`, `AVERAGE`).

This demonstrates how analytical workflows can be implemented in pure **Redis** and **Lua** while
remaining efficient, readable, and maintainable.


### 🏎️ 8.6 Performance & Suitability

**Redis** is an **in-memory**, extremely fast system, making it ideal for:
- Real-time analytical dashboards.
- Microservices requiring ultra-low latency reads.
- Aggregations that run on demand without precomputation.
- Key-value datasets too small to justify full **SQL** engines.

The project serves as an example of how Redis can support data modelling, ETL-like initialization,
and sophisticated analytical logic—even in environments without joins or schemas.


### 🏆 8.7 Overall Achievements

This **Redis** module successfully demonstrates:
- Clean entity modelling in a schema-less system.
- Deterministic dataset loading and resetting.
- Docker-based reproducibility and isolation.
- Use of **Redis** **Lua** scripts as a full analytical layer.
- Structured emulation of relational thinking on top of key-value primitives.
- A complete parallel implementation of the **PostgreSQL** workflow using **Redis**-native tools.
