# 🚀 Formula 1 2018 DB Modelling & Analysis – Cassandra 🏎️

---

This part of the project contains a **Dockerized Apache Cassandra 5 database** with a
wide-column representation of the 2018 Formula 1 season and a set of analytical
**CQL queries**.

Unlike **PostgreSQL**, **Cassandra**:
- has **no foreign keys, no `CHECK` / `UNIQUE` constraints, no joins**;
- uses **PRIMARY KEY** to define both **logical identity** and the **physical layout**
  of data (partitioning + clustering);
- expects you to design tables **from the query patterns backwards**.

The goal of this module is to demonstrate:
- how to map the relational Formula 1 schema onto **Cassandra**’s **wide-column model**;
- how to populate tables from **CSV files** using `COPY`;
- how to run **analytical CQL queries** over a small, single-node cluster.

---

## ⚙️ 1. Tech Stack

- **Docker Compose** – single-node **Cassandra** cluster for development.  
- **Apache Cassandra 5 (latest official `cassandra:5-jammy` image)** – wide-column, distributed database.  
- **CQL (Cassandra Query Language)** – schema definition, data loading and analytics.  
- **CSV-based ETL** – bulk loading via **Cassandra**’s native `COPY` command.  

---

## 🗂️ 2. Project Layout

```text
cassandra/
├── .env                               # Runtime configuration for Cassandra container
├── docker-compose.yml                 # Standalone Cassandra 5 instance
├── run.sh                             # Start Cassandra stack
├── stop.sh                            # Stop stack and cleanup
├── scripts/                           # Schema & data management CQL scripts
│   ├── create.cql                         # Create keyspace and tables
│   ├── drop.cql                           # Drop tables and keyspace
│   └── load.cql                           # Bulk load CSV data via COPY
└── queries/                           # Analytical CQL queries
    ├── query_1.cql
    ├── query_2.cql
    ├── query_3.cql
    ├── query_4.cql
    └── query_5.cql
```

---

## 🤖 3. Docker & Environment Configuration


### 🧩 3.1 `.env`

```dotenv
CASSANDRA_CLUSTER=f1_2018_cluster
CASSANDRA_KEYSPACE=f1_2018_keyspace
CASSANDRA_PORT=9300
```

These variables are used by `docker-compose.yml`:
- `CASSANDRA_CLUSTER` – logical **Cassandra** cluster name.
- `CASSANDRA_KEYSPACE` – keyspace / mount prefix inside the container.
- `CASSANDRA_PORT` – host port mapped to **Cassandra**’s **CQL** port 9042.


### 📦 3.2 `docker-compose.yml`

```yaml
# ----------------------------------------------------------
# Docker Compose – Standalone Cassandra database instance.
# ----------------------------------------------------------


# --------------------- Named volumes ----------------------
volumes:

  # ------------------ Cassandra Volume --------------------
  cassandra-db-data:
    name: cassandra-db-data                      # Optional explicit name for the volume on host


# ------------------- Service definitions ------------------
services:

  # --------------------- Cassandra DB ---------------------
  cassandra:
    image: cassandra:5-jammy                     # Official Cassandra 5 on Ubuntu Jammy
    container_name: cassandra-db                 # Fixed container name (easier logs)
    restart: unless-stopped                      # Auto-restart unless manually stopped
    environment:                                 # Environment variables for Cassandra
      - CASSANDRA_CLUSTER_NAME=${CASSANDRA_CLUSTER}    # Logical cluster name
      - CASSANDRA_NUM_TOKENS=16                        # Number of tokens per node (default 16/256)
      - CASSANDRA_AUTO_BOOTSTRAP=false                 # Safe for single-node development setup
      - CASSANDRA_START_RPC=false                      # RPC deprecated, keep disabled
      - CASSANDRA_LISTEN_ADDRESS=cassandra-db          # Listen address (node's IP/hostname inside Docker network)
      - CASSANDRA_BROADCAST_ADDRESS=cassandra-db       # Broadcast address (hostname of container)
    ports:                                       # Port mappings from host to container
      - ${CASSANDRA_PORT}:9042                         # Host CASSANDRA_PORT → container 9042 (CQL native transport)
    volumes:                                     # Volumes configuration
      - cassandra-db-data:/var/lib/cassandra           # Main Cassandra data directory stored in a named volume
      - ../data:/${CASSANDRA_KEYSPACE}/data            # Host project data directory mounted into the container
      - ./queries:/${CASSANDRA_KEYSPACE}/queries       # Host queries directory mounted into DB container
      - ./scripts:/${CASSANDRA_KEYSPACE}/scripts       # Host scripts directory mounted into DB container
```

Key points:
- Uses the official `cassandra:5-jammy` image.
- Persists data under `/var/lib/cassandra` using a named Docker volume.
- Mounts:
  - external **CSV** data into `/${CASSANDRA_KEYSPACE}/data`,
  - scripts and queries into their respective directories.
  - Exposes **Cassandra**’s **CQL** interface on `${CASSANDRA_PORT}` (default 9300 on host).

---

## ⏯️ 4. Running & Stopping the Cassandra Service


### ▶️ 4.1 Run

From the `cassandra/` directory:

```shell
chmod +x .

./run.sh
```

The script:
1. Reads `.env` and exports variables.
2. Runs `docker compose up -d`.
3. Prints the port where **Cassandra** is available, e.g.:

```text
Cassandra server is running on port 9300!
```

You can now connect via localhost/container **cqlsh** client or via e.g. **DataGrip** GUI client.


### ⏸️ 4.2 Stop & Clean Up

From the `cassandra/` directory:

```shell
./stop.sh
```

The script:
1. Removes containers, images and volumes (full reset).
2. Prints the successful output to the console:

```text
Cassandra server has been stopped and all resources were removed successfully!
```

---

## 📄 5. CQL Scripts Overview

This project includes three key **Cassandra CQL scripts** located in `cassandra/scripts/`.  
They define the workflow for creating the keyspace, loading data from **CSV** files,  
and cleaning up all **Cassandra** objects.

Unlike **PostgreSQL**, **Cassandra does not support stored procedures, triggers, DO blocks,  
or programmable ETL inside CQL**.  
All logic is declarative, and all integrity constraints must be ensured by the dataset itself  
and by the application layer.

**Cassandra** also **does not have foreign keys, unique constraints, or check constraints**.  
Instead, the data model is defined purely by `PRIMARY KEY`, which determines both  
logical identity and physical clustering of data on disk.


### 🏗️ 5.1 `create.cql` — Keyspace & Table Creation

**Purpose:**  
Creates the entire **Cassandra** schema for the Formula 1 2018 dataset.

**Key features:**
- Defines keyspace:

```cassandraql
CREATE KEYSPACE f1_2018_keyspace
WITH replication = { 'class': 'NetworkTopologyStrategy', 'datacenter1': 1 }
AND durable_writes = true;
```

- Creates five tables:
  - `Teams`.
  - `Races`.
  - `Cars`.
  - `Drivers`.
  - `Race_Results`.

**Important notes about Cassandra modelling:**
- No `SERIAL` type; IDs must be provided manually.
- No `UNIQUE`, `FK`, or `CHECK` constraints.
- `PRIMARY KEY` defines partitioning:
  - `Teams(name)`.
  - `Cars(name)`.
  - `Drivers(name)`.
  - `Races(track)`.
  - `Race_Results(track, driver)` → partitioned by track, clustered by driver.

This means:
- Each race result is stored in the partition of its race track.
- Queries that do not use the partition key require **ALLOW FILTERING**.

**How to run:**

```bash
cqlsh -f /f1_2018_keyspace/scripts/create.cql
```


### 📥 5.2 `load.cql` — Bulk CSV Import

**Purpose:**  
Populates all tables with data from **CSV** files via **Cassandra**’s built-in `COPY` command.

**Key characteristics:**
- **Cassandra** `COPY` is simpler than **PostgreSQL** `COPY`, but:
  - No validation rules.
  - No transformation logic.
  - No looping or procedural capabilities.
- CSV files must be located inside the container at:

```
/f1_2018_keyspace/data/*.csv
```

**Example COPY:**

```cassandraql
COPY Teams(name, nation, headquarters_country, ...) 
FROM '/f1_2018_keyspace/data/teams.csv'
WITH HEADER = TRUE AND DELIMITER = ',';
```

**Tables loaded:**
1. `Teams`.
2. `Races`.
3. `Cars`.
4. `Drivers`.
5. `Race_Results`.

**How to run:**

```bash
cqlsh -f /f1_2018_keyspace/scripts/load.cql
```


### 🗑️ 5.3 `drop.cql` — Keyspace Teardown

**Purpose:**  
Removes all **Cassandra** objects related to this project.

**Key behaviors:**
- Drops all tables using:

```cassandraql
DROP TABLE IF EXISTS ...
```

- Drops the entire keyspace:

```cassandraql
DROP KEYSPACE IF EXISTS f1_2018_keyspace;
```

- No `CASCADE` required — **Cassandra** automatically removes dependent metadata.

**How to run:**

```bash
cqlsh -f /f1_2018_keyspace/scripts/drop.cql
```

---

## 📊 6. Analytical CQL Queries

Inside the `cassandra/queries/` directory are five analytical **CQL** files.  
They demonstrate how Cassandra handles analytical workloads despite lacking relational joins.

Because **Cassandra**:
- does **not** allow `JOIN`,
- rarely supports filtering on non-key columns,
- and requires `ALLOW FILTERING` for full table scans,

these queries illustrate when analytical processing is possible and what trade-offs exist.


### 🧿 The queries include:

**1. Rainy & Hot Races** (`query_1.cql`).
**2. Maximum Team Budget** (`query_2.cql`).
**3. Driver Height & Weight Statistics** (`query_3.cql`).
**4. Power-to-Weight Ratio** (`query_4.cql`).
**5. Race Records From Deep Grid Starts** (`query_5.cql`).

---

## 🏁 7. Summary & Key Takeaways

This **Cassandra** module demonstrates a full **NoSQL** modelling and analytical workflow  
for the Formula 1 2018 season dataset.  
Compared to **PostgreSQL** and **Redis**, this part highlights **partition-based modelling**  
and the constraints of **Cassandra**’s query language.

Below are the core characteristics of this implementation.


### 🧱 7.1 Wide-Column Modelling with PRIMARY KEY Semantics

Cassandra modelling emphasizes **partition design**, not relational constraints.

This project demonstrates:

- Partition keys:
  - `Teams(name)`.
  - `Cars(name)`.
  - `Drivers(name)`.
  - `Races(track)`.
  - `Race_Results(track, driver)` → composite key modelling multi-row race results.

- No foreign keys → all relationships are logical only.
- No uniqueness constraints → the application must prevent duplicates.
- No checks → data validity enforced in **CSV**, not the database.

The schema is tuned for:
- high write throughput,
- fast reads by partition key,
- but slow analytical scans (requiring `ALLOW FILTERING`).


### ⚙️ 7.2 Docker-Automated Cassandra Lifecycle

Features:
- Reproducible single-node **Cassandra** 5 instance.
- Named volumes for durability (`cassandra-db-data`).
- Environment-driven configuration via `.env`.
- One-command setup (`run.sh`) and cleanup (`stop.sh`).
- Configurable cluster name and replication.

This ensures consistent, isolated development environments.


### 📥 7.3 CSV-Driven ETL With `COPY`

Because Cassandra does not support complex ETL:
- All loading is done through declarative `COPY`.
- Each table reads a **CSV** file directly from container-mounted paths.
- No transformation, validation, or procedural logic is available.
- Data correctness depends entirely on the **CSV** inputs.

This mirrors real-world **Cassandra** ingestion workflows where ETL runs outside the DB.


### 📊 7.4 Analytical Queries Under Cassandra Constraints

**Cassandra** is not built for analysis, but this project illustrates:
- When aggregation is possible (`MAX`, `MIN`, `AVG`).
- When filtering is allowed (`ALLOW FILTERING`).
- Why non-key filtering requires caution.
- How wide-column designs can approximate relational queries.

The five analytical queries demonstrate both capabilities and limitations:
- Table-level aggregations work well.
- Filter-heavy workloads trigger full scans.
- Multi-column filtering requires explicit enabling.


### 🏎️ 7.5 Positioning Cassandra Among Other Parts of the Project

Compared to the **PostgreSQL** and **Redis** modules:

| System     | Strength                                    | Weakness                   |
|------------|---------------------------------------------|----------------------------|
| PostgreSQL | Rich relational queries, constraints, joins | Heaviest infrastructure    |
| Redis      | Fastest analytics via **Lua** scripts       | Manual logic, no schema    |
| Cassandra  | Partition-tuned distributed storage         | Limited analytical **SQL** |

**Cassandra**’s modelling emphasizes:
- scalability,
- predictable partition reads,
- schema-light design.

This module demonstrates how analytical querying still fits within a  
wide-column **NoSQL** system.
