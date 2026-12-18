/*
===============================================================================
PROJECT: DataRights
FILE: Phase_1_Case_Study.sql
DATABASE: DataRights
MYSQL VERSION: MySQL 8.0+

PHASE 1 PURPOSE
---------------
Create the DataRights database and demonstrate foundational SQL commands.
As agreed in Option B, permanent project tables are NOT created in Phase 1.
The actual project tables will be created from the ER model in Phase 2.

The system records data ownership, datasets, consent, licenses, AI projects
and models, data usage, withdrawals, compensation, and audit history.

Run this script in MySQL Workbench from top to bottom.

IMPORTANT:
- The practice table is TEMPORARY and is not part of the project schema.
- It disappears when the current MySQL connection closes.
- No permanent DataRights project tables are created in this phase.
===============================================================================
*/


-- STEP 1: Create the database.
-- IF NOT EXISTS prevents an error if it already exists.
CREATE DATABASE IF NOT EXISTS DataRights;


-- STEP 2: Select the database for subsequent commands.
USE DataRights;


-- STEP 3: Verify that the database exists and is selected.
SHOW DATABASES;

SELECT DATABASE() AS currently_selected_database;


-- STEP 4: Create a temporary practice table.
-- This is only for SQL practice, NOT one of the final project tables.
CREATE TEMPORARY TABLE phase1_sql_practice (
    practice_id INT PRIMARY KEY,
    topic_name VARCHAR(100) NOT NULL,
    topic_category VARCHAR(50),
    is_completed BOOLEAN DEFAULT FALSE
);


-- STEP 5: Insert sample rows (DML: Data Manipulation Language).
INSERT INTO phase1_sql_practice
    (practice_id, topic_name, topic_category, is_completed)
VALUES
    (1, 'Database creation', 'DDL', TRUE),
    (2, 'Table creation', 'DDL', TRUE),
    (3, 'Insert records', 'DML', TRUE),
    (4, 'Retrieve records', 'DQL', FALSE),
    (5, 'Update records', 'DML', FALSE);


-- STEP 6: Retrieve all rows (DQL: Data Query Language).
SELECT *
FROM phase1_sql_practice;

-- Retrieve only selected columns and filter using WHERE.
SELECT practice_id, topic_name
FROM phase1_sql_practice
WHERE topic_category = 'DML';


-- STEP 7: Sort rows using ORDER BY.
-- ASC means ascending order; DESC means descending order.
SELECT *
FROM phase1_sql_practice
ORDER BY practice_id ASC;


-- STEP 8: Update one selected row.
-- WHERE ensures that only the intended row is changed.
UPDATE phase1_sql_practice
SET is_completed = TRUE
WHERE practice_id = 4;

SELECT *
FROM phase1_sql_practice
WHERE practice_id = 4;


-- STEP 9: Delete one selected row.
-- WHERE ensures that only the intended row is removed.
DELETE FROM phase1_sql_practice
WHERE practice_id = 5;

SELECT *
FROM phase1_sql_practice;


-- STEP 10: Demonstrate aggregate functions and GROUP BY.
SELECT COUNT(*) AS total_practice_topics
FROM phase1_sql_practice;

SELECT topic_category, COUNT(*) AS topics_in_category
FROM phase1_sql_practice
GROUP BY topic_category;


-- STEP 11: Remove the temporary practice table.
-- This does NOT delete the DataRights database.
DROP TEMPORARY TABLE IF EXISTS phase1_sql_practice;


-- STEP 12: Final verification.
SELECT DATABASE() AS final_selected_database;

-- Expected: no permanent project tables at the end of Phase 1.
SHOW TABLES;


/*
PHASE 1 COMPLETION CHECKLIST
[ ] DataRights database created or confirmed to exist.
[ ] Database selected using USE.
[ ] Database selection verified using SELECT DATABASE().
[ ] CREATE, INSERT, SELECT, UPDATE, DELETE, GROUP BY, and DROP demonstrated.
[ ] Temporary practice table removed.
[ ] No permanent project tables created in Phase 1.

NEXT PHASE:
Phase 2 converts the approved ER model into relational tables with columns,
data types, primary keys, foreign keys, and constraints.
*/
