/* =====================================================================
   DELIVERYOPS - DATABASE VALIDATION
   ---------------------------------------------------------------------
   PART A : structure, foreign keys, orphan records (one PASS/FAIL report)
   PART B : shipmt validation B1-B7 (independent queries)
   Run it on the local database before the dump, and on the server
   after the restore. Both runs must give the same result.
   ===================================================================== */


/* =====================================================================
   PART A. STRUCTURE, FOREIGN KEYS, ORPHANS
   Database : deliveryops (CFS 2017 PUF)
   Run      : select the whole script and run it (Workbench: lightning icon).
              It takes about one minute (one row count on shipmt).
   Output   : 2 result sets: 1) overall result  2) detail (FAIL first)
   Status   : PASS  = actual equals expected
              FAIL  = actual differs (must be fixed before delivery)
              WARN  = actual differs, but this is a design decision or a property
                      of the source data: read the note and decide
              INFO  = no expected value, shown for review
   The script only reads data. It writes nothing except TEMPORARY tables.
   ===================================================================== */

USE deliveryops;

SET SESSION group_concat_max_len = 100000;

DROP TEMPORARY TABLE IF EXISTS tmp_validation;
CREATE TEMPORARY TABLE tmp_validation (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    section     VARCHAR(40),
    check_name  VARCHAR(150),
    expected    VARCHAR(100),
    actual      VARCHAR(100),
    on_mismatch VARCHAR(5),
    note        VARCHAR(1000)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;


/* =====================================================================
   1. STRUCTURE
   ===================================================================== */

-- 1.1 The 10 expected tables exist
INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '1. Structure', 'Expected tables exist', '10', COUNT(*), 'FAIL',
       'cfs_area, export_country, hazmat, ma_type, mode, mode_collapse, product_sctg, sector_naic, shipmt, state_fips'
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_TYPE = 'BASE TABLE'
  AND LOWER(TABLE_NAME) IN ('cfs_area', 'export_country', 'hazmat', 'ma_type', 'mode',
                            'mode_collapse', 'product_sctg', 'sector_naic', 'shipmt', 'state_fips');

-- 1.2 No unexpected tables, views, routines, triggers or events
INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '1. Structure', 'Objects that are not one of the 10 tables', '0', COUNT(*), 'FAIL',
       LEFT(GROUP_CONCAT(TABLE_NAME), 1000)
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE()
  AND NOT (TABLE_TYPE = 'BASE TABLE'
           AND LOWER(TABLE_NAME) IN ('cfs_area', 'export_country', 'hazmat', 'ma_type', 'mode',
                                     'mode_collapse', 'product_sctg', 'sector_naic', 'shipmt', 'state_fips'));

INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '1. Structure', 'Routines, triggers and events', '0',
       (SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA = DATABASE())
     + (SELECT COUNT(*) FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = DATABASE())
     + (SELECT COUNT(*) FROM information_schema.EVENTS   WHERE EVENT_SCHEMA = DATABASE()),
       'FAIL', 'The database has no routines, triggers or events';

-- 1.3 Storage engine, primary key, collation
INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '1. Structure', 'Tables not using InnoDB', '0', COUNT(*), 'FAIL', LEFT(GROUP_CONCAT(TABLE_NAME), 1000)
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE' AND ENGINE <> 'InnoDB';

INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '1. Structure', 'Tables without a primary key', '0', COUNT(*), 'FAIL', LEFT(GROUP_CONCAT(t.TABLE_NAME), 1000)
FROM information_schema.TABLES t
WHERE t.TABLE_SCHEMA = DATABASE() AND t.TABLE_TYPE = 'BASE TABLE'
  AND NOT EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS c
                  WHERE c.TABLE_SCHEMA = t.TABLE_SCHEMA AND c.TABLE_NAME = t.TABLE_NAME
                    AND c.CONSTRAINT_TYPE = 'PRIMARY KEY');

INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '1. Structure', 'Database default collation is utf8mb4_0900_ai_ci', '1', COUNT(*), 'FAIL', NULL
FROM information_schema.SCHEMATA
WHERE SCHEMA_NAME = DATABASE() AND DEFAULT_COLLATION_NAME = 'utf8mb4_0900_ai_ci';

INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '1. Structure', 'Tables not utf8mb4_0900_ai_ci', '0', COUNT(*), 'FAIL',
       LEFT(GROUP_CONCAT(CONCAT(TABLE_NAME, '=', TABLE_COLLATION)), 1000)
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE' AND TABLE_COLLATION <> 'utf8mb4_0900_ai_ci';

INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '1. Structure', 'Text columns not utf8mb4_0900_ai_ci', '0', COUNT(*), 'FAIL',
       LEFT(GROUP_CONCAT(CONCAT(TABLE_NAME, '.', COLUMN_NAME, '=', COLLATION_NAME)), 1000)
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE() AND COLLATION_NAME IS NOT NULL AND COLLATION_NAME <> 'utf8mb4_0900_ai_ci';

-- 1.4 Totals that must not change after delivery preparation
INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '1. Structure', 'Total columns', '43', COUNT(*), 'FAIL', 'shipmt has 20 columns'
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE();

INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '1. Structure', 'shipmt column count', '20', COUNT(*), 'FAIL', NULL
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND LOWER(TABLE_NAME) = 'shipmt';

INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '1. Structure', 'Total indexes (no unrequested index may be added)', '21', COUNT(DISTINCT TABLE_NAME, INDEX_NAME), 'FAIL',
       '10 primary keys + 11 foreign key indexes (mode_collapse.MODE_CODE uses its primary key)'
FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE();

-- 1.5 Duplicate indexes (same columns in the same order on one table)
INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '1. Structure', 'Duplicate indexes (same columns)', '0', COUNT(*), 'FAIL',
       LEFT(GROUP_CONCAT(CONCAT(TABLE_NAME, ': ', idx_names) SEPARATOR ' | '), 1000)
FROM (SELECT TABLE_NAME, cols, GROUP_CONCAT(INDEX_NAME) AS idx_names, COUNT(*) AS n
      FROM (SELECT TABLE_NAME, INDEX_NAME,
                   GROUP_CONCAT(COLUMN_NAME ORDER BY SEQ_IN_INDEX) AS cols
            FROM information_schema.STATISTICS
            WHERE TABLE_SCHEMA = DATABASE()
            GROUP BY TABLE_NAME, INDEX_NAME) i
      GROUP BY TABLE_NAME, cols
      HAVING COUNT(*) > 1) d;

-- 1.6 Row counts
INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '1. Structure', CONCAT(t, ' row count'), CAST(e AS CHAR), CAST(n AS CHAR), 'FAIL', NULL
FROM (
    SELECT 'cfs_area' AS t, 170 AS e, COUNT(*) AS n FROM cfs_area
    UNION ALL SELECT 'export_country', 6,  COUNT(*) FROM export_country
    UNION ALL SELECT 'hazmat',         3,  COUNT(*) FROM hazmat
    UNION ALL SELECT 'ma_type',        3,  COUNT(*) FROM ma_type
    UNION ALL SELECT 'mode',           21, COUNT(*) FROM mode
    UNION ALL SELECT 'mode_collapse',  20, COUNT(*) FROM mode_collapse
    UNION ALL SELECT 'product_sctg',   52, COUNT(*) FROM product_sctg
    UNION ALL SELECT 'sector_naic',    45, COUNT(*) FROM sector_naic
    UNION ALL SELECT 'state_fips',     70, COUNT(*) FROM state_fips
    UNION ALL SELECT 'shipmt',         5978523, COUNT(*) FROM shipmt
) x;


/* =====================================================================
   2. FOREIGN KEYS
   ===================================================================== */

-- 2.1 Total number of foreign key columns
INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '2. Foreign keys', 'Total foreign key columns', '12', COUNT(*), 'FAIL', NULL
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = DATABASE() AND REFERENCED_TABLE_NAME IS NOT NULL;

-- 2.2 Every expected foreign key exists
INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '2. Foreign keys', CONCAT('FK exists: ', e.ct, '.', e.cc, ' -> ', e.pt, '.', e.pc), '1',
       (SELECT COUNT(*) FROM information_schema.KEY_COLUMN_USAGE k
        WHERE k.TABLE_SCHEMA = DATABASE()
          AND LOWER(k.TABLE_NAME) = e.ct AND LOWER(k.COLUMN_NAME) = LOWER(e.cc)
          AND LOWER(k.REFERENCED_TABLE_NAME) = e.pt AND LOWER(k.REFERENCED_COLUMN_NAME) = LOWER(e.pc)),
       'FAIL', NULL
FROM (
    SELECT 'shipmt' AS ct, 'ORIG_STATE' AS cc, 'state_fips' AS pt, 'STATE_CODE' AS pc
    UNION ALL SELECT 'shipmt', 'DEST_STATE',    'state_fips',     'STATE_CODE'
    UNION ALL SELECT 'shipmt', 'ORIG_CFS_AREA', 'cfs_area',       'CFS_AREA_CODE'
    UNION ALL SELECT 'shipmt', 'DEST_CFS_AREA', 'cfs_area',       'CFS_AREA_CODE'
    UNION ALL SELECT 'shipmt', 'NAICS',         'sector_naic',    'NAIC_CODE'
    UNION ALL SELECT 'shipmt', 'SCTG',          'product_sctg',   'SCTG_CODE'
    UNION ALL SELECT 'shipmt', 'MODE',          'mode',           'MODE_CODE'
    UNION ALL SELECT 'shipmt', 'EXPORT_CNTRY',  'export_country', 'EXPORT_CODE'
    UNION ALL SELECT 'shipmt', 'HAZMAT',        'hazmat',         'HAZMAT_CODE'
    UNION ALL SELECT 'cfs_area', 'MA_TYPE',     'ma_type',        'MA_TYPE_CODE'
    UNION ALL SELECT 'mode_collapse', 'MODE_CODE', 'mode',        'MODE_CODE'
    UNION ALL SELECT 'mode_collapse', 'LESS_CODE', 'mode',        'MODE_CODE'
) e;

-- 2.3 cfs_area.STATE_CODE -> state_fips.STATE_CODE
-- The relationship exists in the data, but the foreign key is not created
-- because one cfs_area row (NN-00000) has a state code that state_fips does not have.
INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '2. Foreign keys', 'FK exists: cfs_area.STATE_CODE -> state_fips.STATE_CODE', '1',
       (SELECT COUNT(*) FROM information_schema.KEY_COLUMN_USAGE k
        WHERE k.TABLE_SCHEMA = DATABASE() AND LOWER(k.TABLE_NAME) = 'cfs_area'
          AND LOWER(k.COLUMN_NAME) = 'state_code' AND LOWER(k.REFERENCED_TABLE_NAME) = 'state_fips'),
       'WARN', 'Not created: cfs_area row NN-00000 has state NN, which is not in state_fips. The data is not changed, so the foreign key cannot be added.';

-- 2.4 FK column has the same type and collation as the referenced column
INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '2. Foreign keys', 'FK columns with type/collation different from parent', '0', COUNT(*), 'FAIL',
       LEFT(GROUP_CONCAT(CONCAT(k.TABLE_NAME, '.', k.COLUMN_NAME, ' ', cc.COLUMN_TYPE,
                                ' vs ', k.REFERENCED_TABLE_NAME, '.', k.REFERENCED_COLUMN_NAME, ' ', pc.COLUMN_TYPE)
                         SEPARATOR ' | '), 1000)
FROM information_schema.KEY_COLUMN_USAGE k
JOIN information_schema.COLUMNS cc
  ON cc.TABLE_SCHEMA = k.TABLE_SCHEMA AND cc.TABLE_NAME = k.TABLE_NAME AND cc.COLUMN_NAME = k.COLUMN_NAME
JOIN information_schema.COLUMNS pc
  ON pc.TABLE_SCHEMA = k.REFERENCED_TABLE_SCHEMA AND pc.TABLE_NAME = k.REFERENCED_TABLE_NAME
 AND pc.COLUMN_NAME = k.REFERENCED_COLUMN_NAME
WHERE k.TABLE_SCHEMA = DATABASE() AND k.REFERENCED_TABLE_NAME IS NOT NULL
  AND (cc.COLUMN_TYPE <> pc.COLUMN_TYPE OR NOT (cc.COLLATION_NAME <=> pc.COLLATION_NAME));

-- 2.5 Delete and update rules of each foreign key (for review)
INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '2. Foreign keys', CONCAT('Rules: ', TABLE_NAME, ' -> ', REFERENCED_TABLE_NAME), NULL,
       CONCAT('DELETE ', DELETE_RULE, ', UPDATE ', UPDATE_RULE), 'INFO', CONSTRAINT_NAME
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = DATABASE();


/* =====================================================================
   3. ORPHAN RECORDS
   For every foreign key found in the database, count the distinct child
   codes that have no parent row. Distinct codes are used, so the 5.9M-row
   shipmt table is not joined row by row.
   ===================================================================== */

DROP TEMPORARY TABLE IF EXISTS tmp_orphan;

SELECT GROUP_CONCAT(
           CONCAT('SELECT ''', TABLE_NAME, '.', COLUMN_NAME, ' -> ', REFERENCED_TABLE_NAME, '.', REFERENCED_COLUMN_NAME,
                  ''' AS fk_name, COUNT(*) AS orphan_codes, LEFT(GROUP_CONCAT(d.c), 500) AS sample ',
                  'FROM (SELECT DISTINCT `', COLUMN_NAME, '` AS c FROM `', TABLE_NAME, '` WHERE `', COLUMN_NAME, '` IS NOT NULL) d ',
                  'WHERE NOT EXISTS (SELECT 1 FROM `', REFERENCED_TABLE_NAME, '` p WHERE p.`', REFERENCED_COLUMN_NAME, '` = d.c)')
           ORDER BY TABLE_NAME, COLUMN_NAME SEPARATOR ' UNION ALL ')
  INTO @sql
  FROM information_schema.KEY_COLUMN_USAGE
 WHERE TABLE_SCHEMA = DATABASE() AND REFERENCED_TABLE_NAME IS NOT NULL;

SET @sql = CONCAT('CREATE TEMPORARY TABLE tmp_orphan AS ', @sql);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '3. Orphans', CONCAT('Orphan codes: ', fk_name), '0', orphan_codes, 'FAIL', sample
FROM tmp_orphan;

-- 3.1 Same orphan check for the relationship that has no foreign key
INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '3. Orphans', 'Orphan codes: cfs_area.STATE_CODE -> state_fips.STATE_CODE', '0',
       COUNT(*), 'WARN', LEFT(GROUP_CONCAT(c.CFS_AREA_CODE), 1000)
FROM cfs_area c
WHERE NOT EXISTS (SELECT 1 FROM state_fips f WHERE f.STATE_CODE = c.STATE_CODE);

-- 3.2 Parent rows never used (not errors, for review)
INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '3. Orphans', 'cfs_area codes not used as orig or dest', NULL, COUNT(*), 'INFO',
       LEFT(GROUP_CONCAT(c.CFS_AREA_CODE ORDER BY c.CFS_AREA_CODE), 1000)
FROM cfs_area c
WHERE NOT EXISTS (SELECT 1 FROM shipmt s WHERE s.ORIG_CFS_AREA = c.CFS_AREA_CODE)
  AND NOT EXISTS (SELECT 1 FROM shipmt s WHERE s.DEST_CFS_AREA = c.CFS_AREA_CODE);

INSERT INTO tmp_validation (section, check_name, expected, actual, on_mismatch, note)
SELECT '3. Orphans', 'state_fips codes not used as orig or dest', NULL, COUNT(*), 'INFO',
       LEFT(GROUP_CONCAT(f.STATE_CODE ORDER BY f.STATE_CODE), 1000)
FROM state_fips f
WHERE NOT EXISTS (SELECT 1 FROM shipmt s WHERE s.ORIG_STATE = f.STATE_CODE)
  AND NOT EXISTS (SELECT 1 FROM shipmt s WHERE s.DEST_STATE = f.STATE_CODE);


/* =====================================================================
   RESULTS
   ===================================================================== */

-- Result 1: overall
SELECT IF(SUM(st = 'FAIL') > 0, 'FAIL', IF(SUM(st = 'WARN') > 0, 'PASS WITH WARNINGS', 'PASS')) AS overall_result,
       COUNT(*)          AS total_checks,
       SUM(st = 'PASS')  AS pass_count,
       SUM(st = 'FAIL')  AS fail_count,
       SUM(st = 'WARN')  AS warn_count,
       SUM(st = 'INFO')  AS info_count
FROM (SELECT CASE WHEN on_mismatch = 'INFO' THEN 'INFO'
                  WHEN actual = expected THEN 'PASS'
                  ELSE on_mismatch END AS st
      FROM tmp_validation) r;

-- Result 2: detail (FAIL first)
SELECT CASE WHEN on_mismatch = 'INFO' THEN 'INFO'
            WHEN actual = expected THEN 'PASS'
            ELSE on_mismatch END AS status,
       section, check_name, expected, actual, note
FROM tmp_validation
ORDER BY FIELD(CASE WHEN on_mismatch = 'INFO' THEN 'INFO'
                    WHEN actual = expected THEN 'PASS'
                    ELSE on_mismatch END, 'FAIL', 'WARN', 'PASS', 'INFO'),
         section, id;


/* =====================================================================
   PART B. SHIPMT VALIDATION (PASS / FAIL)
   Each query below is independent: it needs no earlier query, no
   temporary table and no variable. Every query returns rows with
   check_group, check_name, expected, actual, status, note.

   Run the whole script, or, if the connection drops, run the queries
   one by one: put the cursor inside a query and press Ctrl+Enter.
   The script only reads data.
   ===================================================================== */

USE deliveryops;


-- ---------------------------------------------------------------------
-- B1. COMPLETENESS
-- ---------------------------------------------------------------------
WITH a AS (
    SELECT COUNT(*)                                  AS rows_cnt,
           MIN(SHIPMT_ID)                            AS min_id,
           MAX(SHIPMT_ID)                            AS max_id,
           MAX(CAST(SHIPMT_ID AS UNSIGNED))          AS max_id_num,
           SUM(SHIPMT_ID NOT REGEXP '^[0-9]{7}$')    AS bad_id,
           SUM(ORIG_STATE IS NULL OR ORIG_STATE = '' OR ORIG_MA IS NULL OR ORIG_MA = ''
               OR ORIG_CFS_AREA IS NULL OR ORIG_CFS_AREA = '' OR DEST_STATE IS NULL OR DEST_STATE = ''
               OR DEST_MA IS NULL OR DEST_MA = '' OR DEST_CFS_AREA IS NULL OR DEST_CFS_AREA = ''
               OR NAICS IS NULL OR NAICS = '' OR QUARTER IS NULL OR QUARTER = ''
               OR SCTG IS NULL OR SCTG = '' OR MODE IS NULL OR MODE = ''
               OR TEMP_CNTL_YN IS NULL OR TEMP_CNTL_YN = '' OR EXPORT_YN IS NULL OR EXPORT_YN = ''
               OR EXPORT_CNTRY IS NULL OR EXPORT_CNTRY = '' OR HAZMAT IS NULL OR HAZMAT = '')
                                                     AS missing_text,
           SUM(SHIPMT_VALUE IS NULL OR SHIPMT_WGHT IS NULL OR SHIPMT_DIST_GC IS NULL
               OR SHIPMT_DIST_ROUTED IS NULL OR WGT_FACTOR IS NULL)
                                                     AS missing_num
    FROM shipmt
)
SELECT 'B1 Completeness' AS check_group, 'Row count vs User''s Guide' AS check_name,
       '5978523' AS expected, CAST(rows_cnt AS CHAR) AS actual,
       IF(rows_cnt = 5978523, 'PASS', 'FAIL') AS status,
       'CFS 2017 PUF User''s Guide: 5,978,523 shipments' AS note
FROM a
UNION ALL
SELECT 'B1 Completeness', 'Lowest SHIPMT_ID', '0000001', min_id,
       IF(min_id = '0000001', 'PASS', 'FAIL'), NULL FROM a
UNION ALL
SELECT 'B1 Completeness', 'Highest SHIPMT_ID', '5978523', max_id,
       IF(max_id = '5978523', 'PASS', 'FAIL'), NULL FROM a
UNION ALL
SELECT 'B1 Completeness', 'No gaps in ID sequence (max ID = row count)', CAST(rows_cnt AS CHAR), CAST(max_id_num AS CHAR),
       IF(max_id_num = rows_cnt, 'PASS', 'FAIL'), 'If different, some IDs are missing' FROM a
UNION ALL
SELECT 'B1 Completeness', 'IDs not 7 digits (header / garbage rows)', '0', CAST(bad_id AS CHAR),
       IF(bad_id = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL
SELECT 'B1 Completeness', 'Rows with NULL / empty text column', '0', CAST(missing_text AS CHAR),
       IF(missing_text = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL
SELECT 'B1 Completeness', 'Rows with NULL numeric column', '0', CAST(missing_num AS CHAR),
       IF(missing_num = 0, 'PASS', 'FAIL'), NULL FROM a;


-- ---------------------------------------------------------------------
-- B2. CODE FORMATS AND ALLOWED VALUES
-- ---------------------------------------------------------------------
WITH a AS (
    SELECT SUM(ORIG_STATE NOT REGEXP '^[0-9]{2}$' OR DEST_STATE NOT REGEXP '^[0-9]{2}$')     AS bad_state,
           SUM(ORIG_MA NOT REGEXP '^([0-9]{3}|[0-9]{5})$'
               OR DEST_MA NOT REGEXP '^([0-9]{3}|[0-9]{5})$')                              AS bad_ma,
           SUM(NAICS NOT REGEXP '^[0-9]{3,6}$')                                             AS bad_naics,
           SUM(SCTG NOT REGEXP '^[0-9]{2}(-[0-9]{2})?$')                                    AS bad_sctg,
           SUM(MODE NOT REGEXP '^[0-9]{2,3}$')                                              AS bad_mode,
           SUM(QUARTER NOT IN ('01', '02', '03', '04'))                                     AS bad_quarter,
           SUM(TEMP_CNTL_YN NOT IN ('Y', 'N'))                                              AS bad_temp,
           SUM(EXPORT_YN NOT IN ('Y', 'N'))                                                 AS bad_export_yn,
           SUM(EXPORT_CNTRY NOT IN ('C', 'M', 'E', 'A', 'S', 'N'))                          AS bad_export_cntry,
           SUM(HAZMAT NOT IN ('P', 'H', 'N'))                                               AS bad_hazmat
    FROM shipmt
)
SELECT 'B2 Values' AS check_group, 'State code not 2 digits (orig/dest)' AS check_name, '0' AS expected,
       CAST(bad_state AS CHAR) AS actual, IF(bad_state = 0, 'PASS', 'FAIL') AS status, NULL AS note
FROM a
UNION ALL SELECT 'B2 Values', 'MA code not 3 or 5 digits (orig/dest)', '0', CAST(bad_ma AS CHAR),
                 IF(bad_ma = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL SELECT 'B2 Values', 'NAICS not 3-6 digits', '0', CAST(bad_naics AS CHAR),
                 IF(bad_naics = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL SELECT 'B2 Values', 'SCTG not NN or NN-NN', '0', CAST(bad_sctg AS CHAR),
                 IF(bad_sctg = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL SELECT 'B2 Values', 'MODE not 2-3 digits', '0', CAST(bad_mode AS CHAR),
                 IF(bad_mode = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL SELECT 'B2 Values', 'QUARTER not 01-04', '0', CAST(bad_quarter AS CHAR),
                 IF(bad_quarter = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL SELECT 'B2 Values', 'TEMP_CNTL_YN not Y/N', '0', CAST(bad_temp AS CHAR),
                 IF(bad_temp = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL SELECT 'B2 Values', 'EXPORT_YN not Y/N', '0', CAST(bad_export_yn AS CHAR),
                 IF(bad_export_yn = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL SELECT 'B2 Values', 'EXPORT_CNTRY not C/M/E/A/S/N', '0', CAST(bad_export_cntry AS CHAR),
                 IF(bad_export_cntry = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL SELECT 'B2 Values', 'HAZMAT not P/H/N', '0', CAST(bad_hazmat AS CHAR),
                 IF(bad_hazmat = 0, 'PASS', 'FAIL'), NULL FROM a;


-- ---------------------------------------------------------------------
-- B3. NUMERIC RULES
-- ---------------------------------------------------------------------
WITH a AS (
    SELECT SUM(SHIPMT_VALUE > 9999999999 OR SHIPMT_WGHT > 9999999999
               OR SHIPMT_DIST_GC > 99999 OR SHIPMT_DIST_ROUTED > 99999) AS num_out_of_range,
           SUM(WGT_FACTOR <= 0 OR WGT_FACTOR > 786400.0)                AS wgt_out_of_range,
           SUM(WGT_FACTOR <> ROUND(WGT_FACTOR, 1))                      AS wgt_decimals,
           SUM(SHIPMT_DIST_ROUTED < SHIPMT_DIST_GC)                     AS routed_lt_gc,
           SUM(SHIPMT_VALUE = 0)                                        AS value_zero,
           SUM(SHIPMT_WGHT = 0)                                         AS wght_zero
    FROM shipmt
)
SELECT 'B3 Numbers' AS check_group, 'Value/weight/distance above dictionary max' AS check_name, '0' AS expected,
       CAST(num_out_of_range AS CHAR) AS actual, IF(num_out_of_range = 0, 'PASS', 'FAIL') AS status, NULL AS note
FROM a
UNION ALL SELECT 'B3 Numbers', 'WGT_FACTOR <= 0 or > 786,400.0', '0', CAST(wgt_out_of_range AS CHAR),
                 IF(wgt_out_of_range = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL SELECT 'B3 Numbers', 'WGT_FACTOR with more than 1 decimal', '0', CAST(wgt_decimals AS CHAR),
                 IF(wgt_decimals = 0, 'PASS', 'FAIL'), 'Dictionary: rounded to the nearest tenth' FROM a
UNION ALL SELECT 'B3 Numbers', 'Routed distance shorter than great circle', '0', CAST(routed_lt_gc AS CHAR),
                 IF(routed_lt_gc = 0, 'PASS', 'WARN'), 'Physically unexpected; small counts can come from rounding' FROM a
UNION ALL SELECT 'B3 Numbers', 'Shipments with value = 0', NULL, CAST(value_zero AS CHAR),
                 'INFO', 'Allowed by dictionary (0 - 9,999,999,999)' FROM a
UNION ALL SELECT 'B3 Numbers', 'Shipments with weight = 0', NULL, CAST(wght_zero AS CHAR),
                 'INFO', 'Allowed by dictionary (0 - 9,999,999,999)' FROM a;


-- ---------------------------------------------------------------------
-- B4. RULES BETWEEN COLUMNS
-- ---------------------------------------------------------------------
WITH a AS (
    SELECT SUM(ORIG_CFS_AREA <> CONCAT(ORIG_STATE, '-', ORIG_MA)) AS bad_orig_area,
           SUM(DEST_CFS_AREA <> CONCAT(DEST_STATE, '-', DEST_MA)) AS bad_dest_area,
           SUM(EXPORT_YN = 'N' AND EXPORT_CNTRY <> 'N')           AS export_n_with_cntry,
           SUM(EXPORT_YN = 'Y' AND EXPORT_CNTRY = 'N')            AS export_y_no_cntry,
           SUM(ORIG_STATE = '00' OR DEST_STATE = '00')            AS state_00,
           SUM(ORIG_MA = '00000' OR DEST_MA = '00000')            AS ma_00000
    FROM shipmt
)
SELECT 'B4 Column rules' AS check_group, 'ORIG_CFS_AREA <> ORIG_STATE-ORIG_MA' AS check_name, '0' AS expected,
       CAST(bad_orig_area AS CHAR) AS actual, IF(bad_orig_area = 0, 'PASS', 'FAIL') AS status, NULL AS note
FROM a
UNION ALL SELECT 'B4 Column rules', 'DEST_CFS_AREA <> DEST_STATE-DEST_MA', '0', CAST(bad_dest_area AS CHAR),
                 IF(bad_dest_area = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL SELECT 'B4 Column rules', 'EXPORT_YN = N but country given', '0', CAST(export_n_with_cntry AS CHAR),
                 IF(export_n_with_cntry = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL SELECT 'B4 Column rules', 'EXPORT_YN = Y but country = N', '0', CAST(export_y_no_cntry AS CHAR),
                 IF(export_y_no_cntry = 0, 'PASS', 'FAIL'), NULL FROM a
UNION ALL SELECT 'B4 Column rules', 'Rows with suppressed state 00 (orig or dest)', NULL, CAST(state_00 AS CHAR),
                 'INFO', NULL FROM a
UNION ALL SELECT 'B4 Column rules', 'Rows with suppressed MA 00000 (orig or dest)', NULL, CAST(ma_00000 AS CHAR),
                 'INFO', NULL FROM a;


-- ---------------------------------------------------------------------
-- B5. REFERENTIAL INTEGRITY
-- Works on the DISTINCT codes of each FK column (read from the FK index),
-- so it does not join 5.9M rows. actual = number of codes missing in the
-- lookup; note lists those codes.
-- ---------------------------------------------------------------------
SELECT 'B5 Integrity' AS check_group, 'ORIG_STATE codes missing in state_fips' AS check_name, '0' AS expected,
       CAST(COUNT(*) AS CHAR) AS actual, IF(COUNT(*) = 0, 'PASS', 'FAIL') AS status,
       LEFT(GROUP_CONCAT(d.c), 1000) AS note
FROM (SELECT DISTINCT ORIG_STATE AS c FROM shipmt WHERE ORIG_STATE IS NOT NULL) d
WHERE NOT EXISTS (SELECT 1 FROM state_fips x WHERE x.STATE_CODE = d.c)
UNION ALL
SELECT 'B5 Integrity', 'DEST_STATE codes missing in state_fips', '0',
       CAST(COUNT(*) AS CHAR), IF(COUNT(*) = 0, 'PASS', 'FAIL'), LEFT(GROUP_CONCAT(d.c), 1000)
FROM (SELECT DISTINCT DEST_STATE AS c FROM shipmt WHERE DEST_STATE IS NOT NULL) d
WHERE NOT EXISTS (SELECT 1 FROM state_fips x WHERE x.STATE_CODE = d.c)
UNION ALL
SELECT 'B5 Integrity', 'ORIG_CFS_AREA codes missing in cfs_area', '0',
       CAST(COUNT(*) AS CHAR), IF(COUNT(*) = 0, 'PASS', 'FAIL'), LEFT(GROUP_CONCAT(d.c), 1000)
FROM (SELECT DISTINCT ORIG_CFS_AREA AS c FROM shipmt WHERE ORIG_CFS_AREA IS NOT NULL) d
WHERE NOT EXISTS (SELECT 1 FROM cfs_area x WHERE x.CFS_AREA_CODE = d.c)
UNION ALL
SELECT 'B5 Integrity', 'DEST_CFS_AREA codes missing in cfs_area', '0',
       CAST(COUNT(*) AS CHAR), IF(COUNT(*) = 0, 'PASS', 'FAIL'), LEFT(GROUP_CONCAT(d.c), 1000)
FROM (SELECT DISTINCT DEST_CFS_AREA AS c FROM shipmt WHERE DEST_CFS_AREA IS NOT NULL) d
WHERE NOT EXISTS (SELECT 1 FROM cfs_area x WHERE x.CFS_AREA_CODE = d.c)
UNION ALL
SELECT 'B5 Integrity', 'NAICS codes missing in sector_naic', '0',
       CAST(COUNT(*) AS CHAR), IF(COUNT(*) = 0, 'PASS', 'FAIL'), LEFT(GROUP_CONCAT(d.c), 1000)
FROM (SELECT DISTINCT NAICS AS c FROM shipmt WHERE NAICS IS NOT NULL) d
WHERE NOT EXISTS (SELECT 1 FROM sector_naic x WHERE x.NAIC_CODE = d.c)
UNION ALL
SELECT 'B5 Integrity', 'SCTG codes missing in product_sctg', '0',
       CAST(COUNT(*) AS CHAR), IF(COUNT(*) = 0, 'PASS', 'FAIL'), LEFT(GROUP_CONCAT(d.c), 1000)
FROM (SELECT DISTINCT SCTG AS c FROM shipmt WHERE SCTG IS NOT NULL) d
WHERE NOT EXISTS (SELECT 1 FROM product_sctg x WHERE x.SCTG_CODE = d.c)
UNION ALL
SELECT 'B5 Integrity', 'MODE codes missing in mode', '0',
       CAST(COUNT(*) AS CHAR), IF(COUNT(*) = 0, 'PASS', 'FAIL'), LEFT(GROUP_CONCAT(d.c), 1000)
FROM (SELECT DISTINCT MODE AS c FROM shipmt WHERE MODE IS NOT NULL) d
WHERE NOT EXISTS (SELECT 1 FROM mode x WHERE x.MODE_CODE = d.c)
UNION ALL
SELECT 'B5 Integrity', 'EXPORT_CNTRY codes missing in export_country', '0',
       CAST(COUNT(*) AS CHAR), IF(COUNT(*) = 0, 'PASS', 'FAIL'), LEFT(GROUP_CONCAT(d.c), 1000)
FROM (SELECT DISTINCT EXPORT_CNTRY AS c FROM shipmt WHERE EXPORT_CNTRY IS NOT NULL) d
WHERE NOT EXISTS (SELECT 1 FROM export_country x WHERE x.EXPORT_CODE = d.c)
UNION ALL
SELECT 'B5 Integrity', 'HAZMAT codes missing in hazmat', '0',
       CAST(COUNT(*) AS CHAR), IF(COUNT(*) = 0, 'PASS', 'FAIL'), LEFT(GROUP_CONCAT(d.c), 1000)
FROM (SELECT DISTINCT HAZMAT AS c FROM shipmt WHERE HAZMAT IS NOT NULL) d
WHERE NOT EXISTS (SELECT 1 FROM hazmat x WHERE x.HAZMAT_CODE = d.c);


-- ---------------------------------------------------------------------
-- B6. BASELINE FROM THE FIRST LOAD (did a later UPDATE/DELETE change data?)
-- ---------------------------------------------------------------------
SELECT 'B6 Baseline' AS check_group,
       CONCAT('Quarter ', b.q, ' row count') AS check_name,
       CAST(b.expected_cnt AS CHAR) AS expected,
       CAST(IFNULL(x.cnt, 0) AS CHAR) AS actual,
       IF(IFNULL(x.cnt, 0) = b.expected_cnt, 'PASS', 'FAIL') AS status,
       'Value measured right after the CSV load' AS note
FROM (SELECT '01' AS q, 1574464 AS expected_cnt
      UNION ALL SELECT '02', 1556104
      UNION ALL SELECT '03', 1491395
      UNION ALL SELECT '04', 1356560) b
LEFT JOIN (SELECT QUARTER, COUNT(*) AS cnt FROM shipmt GROUP BY QUARTER) x
       ON x.QUARTER = b.q
ORDER BY b.q;


-- ---------------------------------------------------------------------
-- B7. WEIGHTED NATIONAL ESTIMATES (INFO: compare with published CFS 2017)
-- ---------------------------------------------------------------------
WITH a AS (
    SELECT ROUND(SUM(WGT_FACTOR))                                              AS est_shipments,
           ROUND(SUM(SHIPMT_VALUE * WGT_FACTOR) / 1000000)                     AS est_value_musd,
           ROUND(SUM(SHIPMT_WGHT * WGT_FACTOR) / 2000 / 1000)                  AS est_ktons,
           ROUND(SUM(SHIPMT_WGHT * WGT_FACTOR * SHIPMT_DIST_ROUTED) / 2000 / 1000000) AS est_mton_miles
    FROM shipmt
)
SELECT 'B7 Weighted totals' AS check_group, 'Estimated number of shipments (SUM WGT_FACTOR)' AS check_name,
       NULL AS expected, CAST(est_shipments AS CHAR) AS actual, 'INFO' AS status, NULL AS note
FROM a
UNION ALL SELECT 'B7 Weighted totals', 'Estimated value, million USD', NULL, CAST(est_value_musd AS CHAR),
                 'INFO', 'PUF estimates are close to, not equal to, published totals' FROM a
UNION ALL SELECT 'B7 Weighted totals', 'Estimated weight, thousand tons', NULL, CAST(est_ktons AS CHAR),
                 'INFO', 'Weight is in pounds; 2,000 lb = 1 ton' FROM a
UNION ALL SELECT 'B7 Weighted totals', 'Estimated ton-miles, million', NULL, CAST(est_mton_miles AS CHAR),
                 'INFO', 'Uses SHIPMT_DIST_ROUTED' FROM a;
