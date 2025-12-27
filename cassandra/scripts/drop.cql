------------------------------------------------------------------------------------------------------------------------
/*
Keyspace and table drop script for Cassandra – Formula 1 2018 DB.

This script safely removes all Cassandra tables and the entire keyspace
"f1_2018_keyspace".

IMPORTANT DIFFERENCES vs PostgreSQL:
    - Cassandra has no CASCADE — dropping a keyspace automatically removes
      all tables inside it.
    - ORDER of table deletion does not matter, because Cassandra has no
      foreign keys or dependencies.
    - "IF EXISTS" is recommended to avoid errors when objects are missing.

Workflow:
    1. Drop all tables individually (optional, for clarity).
    2. Drop the keyspace entirely — this is enough to clean all objects.

How to run:
    - Inside the Cassandra Docker container:
          cqlsh -f /f1_2018_keyspace/scripts/drop.cql
*/
------------------------------------------------------------------------------------------------------------------------

-- Ensure we are operating on the correct keyspace
USE f1_2018_keyspace;

------------------------------------------------------------------------------------------------------------------------
-- 1. Drop individual tables (optional, for transparency)
------------------------------------------------------------------------------------------------------------------------

DROP TABLE IF EXISTS Race_Results;
DROP TABLE IF EXISTS Drivers;
DROP TABLE IF EXISTS Cars;
DROP TABLE IF EXISTS Races;
DROP TABLE IF EXISTS Teams;

------------------------------------------------------------------------------------------------------------------------
-- 2. Drop entire keyspace (this removes all tables automatically)
------------------------------------------------------------------------------------------------------------------------

DROP KEYSPACE IF EXISTS f1_2018_keyspace;
