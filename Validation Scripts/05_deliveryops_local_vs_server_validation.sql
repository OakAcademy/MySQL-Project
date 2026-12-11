/* =====================================================================
   DELIVERYOPS - LOCAL VS SERVER VALIDATION
   ---------------------------------------------------------------------
   Purpose
     After the dump and restore (02_deliveryops_dump_restore.sql), prove
     that the server database is the same as the local database.

   How to use
     1. Run this script on the LOCAL connection.
        Export both result grids (Export > CSV): local_fingerprint.csv,
        local_row_counts.csv
     2. Run the same script, unchanged, on the SERVER connection.
        Export: server_fingerprint.csv, server_row_counts.csv
     3. Compare line by line. Every line must be the same.

   What "the same" means
     Query 1: same items count and same MD5 fingerprint
              = same tables, columns, indexes, foreign keys and routines
     Query 2: same exact row count for all 10 tables
              = all rows arrived

   Any difference: do not deliver; dump and restore again.
   The script only reads data.
   ===================================================================== */

USE deliveryops;


-- ---------------------------------------------------------------------
-- 1. STRUCTURE FINGERPRINT
--    Number of objects + MD5 of their definitions
-- Expected on both sides:
--    Tables 10 | Columns 43 | Indexes 21 | Foreign keys 12 | Routines 0
--    and the same fingerprint on local and server
-- ---------------------------------------------------------------------
SET SESSION group_concat_max_len = 10000000;

SELECT 'Tables' AS check_name, COUNT(*) AS items,
       MD5(GROUP_CONCAT(CONCAT_WS('|', TABLE_NAME, ENGINE, TABLE_COLLATION) ORDER BY TABLE_NAME)) AS fingerprint
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'deliveryops' AND TABLE_TYPE = 'BASE TABLE'
UNION ALL
SELECT 'Columns', COUNT(*),
       MD5(GROUP_CONCAT(CONCAT_WS('|', TABLE_NAME, COLUMN_NAME, ORDINAL_POSITION, COLUMN_TYPE, IS_NULLABLE,
           IFNULL(COLUMN_DEFAULT, '<NULL>'), IFNULL(COLLATION_NAME, '')) ORDER BY TABLE_NAME, ORDINAL_POSITION))
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'deliveryops'
UNION ALL
SELECT 'Indexes', COUNT(*),
       MD5(GROUP_CONCAT(CONCAT_WS('|', TABLE_NAME, INDEX_NAME, SEQ_IN_INDEX, IFNULL(COLUMN_NAME, '<EXPR>'), NON_UNIQUE)
           ORDER BY TABLE_NAME, INDEX_NAME, SEQ_IN_INDEX))
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'deliveryops'
UNION ALL
SELECT 'Foreign keys', COUNT(*),
       MD5(GROUP_CONCAT(CONCAT_WS('|', TABLE_NAME, CONSTRAINT_NAME, COLUMN_NAME, REFERENCED_TABLE_NAME, REFERENCED_COLUMN_NAME)
           ORDER BY TABLE_NAME, CONSTRAINT_NAME, ORDINAL_POSITION))
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'deliveryops' AND REFERENCED_TABLE_NAME IS NOT NULL
UNION ALL
SELECT 'Routines', COUNT(*),
       MD5(GROUP_CONCAT(CONCAT_WS('|', ROUTINE_TYPE, ROUTINE_NAME) ORDER BY ROUTINE_NAME))
FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA = 'deliveryops';


-- ---------------------------------------------------------------------
-- 2. EXACT ROW COUNTS
--    COUNT(*) is used, not information_schema.TABLES.TABLE_ROWS:
--    for InnoDB, TABLE_ROWS is only an estimate and can differ between
--    two identical databases.
-- Expected on both sides:
--    cfs_area 170 | export_country 6 | hazmat 3 | ma_type 3 | mode 21 |
--    mode_collapse 20 | product_sctg 52 | sector_naic 45 |
--    shipmt 5978523 | state_fips 70
-- ---------------------------------------------------------------------
SELECT 'cfs_area' AS table_name, COUNT(*) AS row_count FROM deliveryops.cfs_area
UNION ALL SELECT 'export_country', COUNT(*) FROM deliveryops.export_country
UNION ALL SELECT 'hazmat',         COUNT(*) FROM deliveryops.hazmat
UNION ALL SELECT 'ma_type',        COUNT(*) FROM deliveryops.ma_type
UNION ALL SELECT 'mode',           COUNT(*) FROM deliveryops.`mode`
UNION ALL SELECT 'mode_collapse',  COUNT(*) FROM deliveryops.mode_collapse
UNION ALL SELECT 'product_sctg',   COUNT(*) FROM deliveryops.product_sctg
UNION ALL SELECT 'sector_naic',    COUNT(*) FROM deliveryops.sector_naic
UNION ALL SELECT 'shipmt',         COUNT(*) FROM deliveryops.shipmt
UNION ALL SELECT 'state_fips',     COUNT(*) FROM deliveryops.state_fips;
