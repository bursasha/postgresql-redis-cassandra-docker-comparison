-- Set logging level to NOTICE
SET client_min_messages TO NOTICE;

------------------------------------------------------------------------------------------------------------------------
/*
Table drop scripts for PostgreSQL – Formula 1 2018 DB.

This script safely drops all tables used in the Formula 1 schema:
"Race_Results", "Drivers", "Cars", "Races", and "Teams".
The CASCADE option ensures that dependent objects (constraints, references)
are automatically removed.

Workflow:
    1. Drops child tables first ("Race_Results" → "Drivers"/"Cars" → "Races" → "Teams").
    2. Uses IF EXISTS to avoid errors if tables are missing.
    3. Outputs a final success message upon completion.
*/
------------------------------------------------------------------------------------------------------------------------
-- Drop tables in correct dependency order
------------------------------------------------------------------------------------------------------------------------

DROP TABLE IF EXISTS Race_Results, Drivers, Cars, Races, Teams CASCADE;

------------------------------------------------------------------------------------------------------------------------
-- Final success message
------------------------------------------------------------------------------------------------------------------------

DO $$
BEGIN
    RAISE NOTICE 'DB "Formula 1 2018" successfully dropped!';
END $$;
