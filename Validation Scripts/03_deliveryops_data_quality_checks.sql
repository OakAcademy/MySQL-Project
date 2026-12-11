/* =====================================================================
   DELIVERYOPS - DATA QUALITY CHECKS
   ---------------------------------------------------------------------
   What this script checks
     The CONTENT of the tables: completeness, uniqueness, formats,
     allowed values, spaces, rules between columns and unused codes.
     (Structure, keys and PASS/FAIL results: 04_deliveryops_database_validation.sql)

   How to read it
     Every query has "Expected:" above it. A different result is a
     finding. Known findings are written as "Known:".
     The script only reads data.

   Note
     Section 10 (shipmt) reads 5.9 million rows. Run its queries one by
     one if the Workbench connection drops.
   ===================================================================== */

USE deliveryops;


/* =====================================================================
   1. CFS_AREA
   ===================================================================== */

-- 1.1 Row count. Expected: 170
SELECT COUNT(*) AS total_records FROM cfs_area;

-- 1.2 NULL or empty values. Expected: no rows
SELECT *
FROM cfs_area
WHERE CFS_AREA_CODE IS NULL OR TRIM(CFS_AREA_CODE) = ''
   OR STATE_CODE    IS NULL OR TRIM(STATE_CODE)    = ''
   OR MA_CODE       IS NULL OR TRIM(MA_CODE)       = ''
   OR MA_TYPE       IS NULL OR TRIM(MA_TYPE)       = ''
   OR DESCRIPTION   IS NULL OR TRIM(DESCRIPTION)   = '';

-- 1.3 MA_TYPE outside C / M / R. Expected: no rows
SELECT * FROM cfs_area WHERE MA_TYPE NOT IN ('C', 'M', 'R');

-- 1.4 Code = STATE_CODE + '-' + MA_CODE. Expected: no rows
SELECT * FROM cfs_area WHERE CFS_AREA_CODE <> CONCAT(STATE_CODE, '-', MA_CODE);

-- 1.5 Code lengths: state 2, metro area 3 (CSA) or 5 (MSA, 99999, 00000)
-- Expected: no rows
SELECT *
FROM cfs_area
WHERE CHAR_LENGTH(STATE_CODE) <> 2
   OR CHAR_LENGTH(MA_CODE) NOT IN (3, 5);

-- 1.6 Leading or trailing spaces
-- Known: 49 descriptions end with a space (from App A1). Not changed.
SELECT CFS_AREA_CODE, CONCAT('[', DESCRIPTION, ']') AS description_shown
FROM cfs_area
WHERE DESCRIPTION <> TRIM(DESCRIPTION)
   OR CFS_AREA_CODE <> TRIM(CFS_AREA_CODE);

-- 1.7 Double spaces inside the description
-- Known: 84 rows (Laredo, 48-29700, has 3 spaces). Not changed.
SELECT CFS_AREA_CODE, CONCAT('[', DESCRIPTION, ']') AS description_shown
FROM cfs_area
WHERE DESCRIPTION LIKE '%  %';

-- 1.8 Distribution by type. Expected: C 68 | M 16 | R 86
SELECT MA_TYPE, COUNT(*) AS area_count
FROM cfs_area
GROUP BY MA_TYPE
ORDER BY MA_TYPE;

-- 1.9 Suppressed-origin rows (MA_CODE = 00000). Expected: 38, all type R
SELECT MA_TYPE, COUNT(*) AS suppressed_rows
FROM cfs_area
WHERE MA_CODE = '00000'
GROUP BY MA_TYPE;

-- 1.10 State codes not in state_fips
-- Known: NN-00000 (state NN is not a FIPS code; not used in shipmt)
SELECT c.CFS_AREA_CODE, c.STATE_CODE
FROM cfs_area c
LEFT JOIN state_fips f ON c.STATE_CODE = f.STATE_CODE
WHERE f.STATE_CODE IS NULL;

-- 1.11 Area codes never used in shipmt (INFO, not an error)
SELECT c.CFS_AREA_CODE, c.DESCRIPTION
FROM cfs_area c
WHERE NOT EXISTS (SELECT 1 FROM shipmt s WHERE s.ORIG_CFS_AREA = c.CFS_AREA_CODE)
  AND NOT EXISTS (SELECT 1 FROM shipmt s WHERE s.DEST_CFS_AREA = c.CFS_AREA_CODE);


/* =====================================================================
   2. MA_TYPE
   ===================================================================== */

-- 2.1 Row count. Expected: 3
SELECT COUNT(*) AS total_records FROM ma_type;

-- 2.2 Empty description. Expected: 0
SELECT COUNT(*) AS invalid_description_count
FROM ma_type
WHERE DESCRIPTION IS NULL OR TRIM(DESCRIPTION) = '';

-- 2.3 Types never used in cfs_area. Expected: no rows
SELECT m.MA_TYPE_CODE, m.DESCRIPTION
FROM ma_type m
LEFT JOIN cfs_area c ON c.MA_TYPE = m.MA_TYPE_CODE
WHERE c.CFS_AREA_CODE IS NULL;


/* =====================================================================
   3. SECTOR_NAIC
   ===================================================================== */

-- 3.1 Row count. Expected: 45
SELECT COUNT(*) AS total_records FROM sector_naic;

-- 3.2 NULL or empty. Expected: no rows
SELECT * FROM sector_naic
WHERE NAIC_CODE IS NULL OR TRIM(NAIC_CODE) = ''
   OR DESCRIPTION IS NULL OR TRIM(DESCRIPTION) = '';

-- 3.3 Code format: digits only, 3 to 6 long. Expected: no rows
-- (22 codes have 3 digits, 21 have 4, 45431 has 5, 551114 has 6)
SELECT NAIC_CODE, CHAR_LENGTH(NAIC_CODE) AS code_length
FROM sector_naic
WHERE NAIC_CODE NOT REGEXP '^[0-9]{3,6}$';

-- 3.4 Spaces. Expected: no rows
SELECT * FROM sector_naic
WHERE NAIC_CODE <> TRIM(NAIC_CODE) OR DESCRIPTION <> TRIM(DESCRIPTION);

-- 3.5 Same description on more than one code. Expected: no rows
SELECT DESCRIPTION, COUNT(*) AS description_count
FROM sector_naic
GROUP BY DESCRIPTION
HAVING COUNT(*) > 1;

-- 3.6 Codes never used in shipmt (INFO)
SELECT n.NAIC_CODE, n.DESCRIPTION
FROM sector_naic n
WHERE NOT EXISTS (SELECT 1 FROM shipmt s WHERE s.NAICS = n.NAIC_CODE);


/* =====================================================================
   4. PRODUCT_SCTG
   ===================================================================== */

-- 4.1 Row count. Expected: 52 (42 codes + 00 + 9 group codes)
SELECT COUNT(*) AS total_records FROM product_sctg;

-- 4.2 NULL or empty. Expected: no rows
SELECT * FROM product_sctg
WHERE SCTG_CODE IS NULL OR TRIM(SCTG_CODE) = ''
   OR Description IS NULL OR TRIM(Description) = '';

-- 4.3 Code format: NN or NN-NN. Expected: no rows
SELECT SCTG_CODE FROM product_sctg
WHERE SCTG_CODE NOT REGEXP '^[0-9]{2}(-[0-9]{2})?$';

-- 4.4 Code inside its group range. Expected: no rows
SELECT SCTG_CODE, SCTG_Group
FROM product_sctg
WHERE SCTG_Group REGEXP '^[0-9]+-[0-9]+$'
  AND SCTG_CODE  REGEXP '^[0-9]+$'
  AND (CAST(SCTG_CODE AS UNSIGNED) < CAST(SUBSTRING_INDEX(SCTG_Group, '-', 1)  AS UNSIGNED)
    OR CAST(SCTG_CODE AS UNSIGNED) > CAST(SUBSTRING_INDEX(SCTG_Group, '-', -1) AS UNSIGNED));

-- 4.5 Every group code has its own row. Expected: 9 rows
SELECT SCTG_CODE, Description
FROM product_sctg
WHERE SCTG_CODE LIKE '%-%'
ORDER BY SCTG_CODE;

-- 4.6 Spaces. Expected: no rows
SELECT * FROM product_sctg
WHERE SCTG_CODE <> TRIM(SCTG_CODE) OR Description <> TRIM(Description);

-- 4.7 Codes never used in shipmt (INFO)
-- Known: 16 Crude Petroleum
SELECT p.SCTG_CODE, p.Description
FROM product_sctg p
WHERE NOT EXISTS (SELECT 1 FROM shipmt s WHERE s.SCTG = p.SCTG_CODE);


/* =====================================================================
   5. MODE AND MODE_COLLAPSE
   ===================================================================== */

-- 5.1 Row counts. Expected: 21, 20
SELECT (SELECT COUNT(*) FROM mode)          AS mode_rows,
       (SELECT COUNT(*) FROM mode_collapse) AS mode_collapse_rows;

-- 5.2 Empty description or spaces in mode. Expected: no rows
SELECT * FROM mode
WHERE DESCRIPTION IS NULL OR TRIM(DESCRIPTION) = ''
   OR DESCRIPTION <> TRIM(DESCRIPTION) OR MODE_CODE <> TRIM(MODE_CODE);

-- 5.3 Modes without a parent in mode_collapse. Expected: only 00 (top)
SELECT m.MODE_CODE, m.DESCRIPTION
FROM mode m
LEFT JOIN mode_collapse mc ON mc.MODE_CODE = m.MODE_CODE
WHERE mc.MODE_CODE IS NULL;

-- 5.4 A mode that is its own parent. Expected: no rows
SELECT * FROM mode_collapse WHERE MODE_CODE = LESS_CODE;

-- 5.5 Modes never used in shipmt (INFO). Expected: no rows (all 21 used)
SELECT m.MODE_CODE, m.DESCRIPTION
FROM mode m
WHERE NOT EXISTS (SELECT 1 FROM shipmt s WHERE s.MODE = m.MODE_CODE);


/* =====================================================================
   6. HAZMAT
   ===================================================================== */

-- 6.1 Row count. Expected: 3
SELECT COUNT(*) AS total_records FROM hazmat;

-- 6.2 NULL or empty. Expected: no rows
SELECT * FROM hazmat
WHERE HAZMAT_CODE IS NULL OR TRIM(HAZMAT_CODE) = ''
   OR DESCRIPTION IS NULL OR TRIM(DESCRIPTION) = '';

-- 6.3 Spaces
-- Known: P ends with a space. Not changed.
SELECT HAZMAT_CODE, CONCAT('[', DESCRIPTION, ']') AS description_shown
FROM hazmat
WHERE HAZMAT_CODE <> TRIM(HAZMAT_CODE) OR DESCRIPTION <> TRIM(DESCRIPTION);


/* =====================================================================
   7. EXPORT_COUNTRY
   ===================================================================== */

-- 7.1 Row count. Expected: 6
SELECT COUNT(*) AS total_records FROM export_country;

-- 7.2 NULL, empty or spaces. Expected: no rows
SELECT * FROM export_country
WHERE EXPORT_CODE IS NULL OR TRIM(EXPORT_CODE) = ''
   OR DESCRIPTION IS NULL OR TRIM(DESCRIPTION) = ''
   OR DESCRIPTION <> TRIM(DESCRIPTION);

-- 7.3 Codes never used in shipmt (INFO). Expected: no rows
SELECT e.EXPORT_CODE, e.DESCRIPTION
FROM export_country e
WHERE NOT EXISTS (SELECT 1 FROM shipmt s WHERE s.EXPORT_CNTRY = e.EXPORT_CODE);


/* =====================================================================
   8. STATE_FIPS
   ===================================================================== */

-- 8.1 Row count. Expected: 70
SELECT COUNT(*) AS total_records FROM state_fips;

-- 8.2 Code format: 2 digits. Expected: no rows
SELECT * FROM state_fips WHERE STATE_CODE NOT REGEXP '^[0-9]{2}$';

-- 8.3 Empty name, spaces. Expected: no rows
SELECT * FROM state_fips
WHERE STATE_NAME IS NULL OR TRIM(STATE_NAME) = ''
   OR STATE_NAME <> TRIM(STATE_NAME)
   OR STATE_ABBR <> TRIM(STATE_ABBR);

-- 8.4 Missing abbreviation. Expected: only 00 (State and metro area suppressed)
SELECT * FROM state_fips WHERE STATE_ABBR IS NULL OR TRIM(STATE_ABBR) = '';

-- 8.5 Same abbreviation on more than one code
-- Known: MI (26 Michigan, 71 Midway Islands), NV (32 Nevada, 76 Navassa Island)
SELECT f.STATE_ABBR, f.STATE_CODE, f.STATE_NAME
FROM state_fips f
JOIN (SELECT STATE_ABBR
      FROM state_fips
      WHERE STATE_ABBR IS NOT NULL
      GROUP BY STATE_ABBR
      HAVING COUNT(*) > 1) d ON d.STATE_ABBR = f.STATE_ABBR
ORDER BY f.STATE_ABBR, f.STATE_CODE;

-- 8.6 Codes never used in shipmt (INFO). Expected: the territories (60-95)
SELECT f.STATE_CODE, f.STATE_NAME
FROM state_fips f
WHERE NOT EXISTS (SELECT 1 FROM shipmt s WHERE s.ORIG_STATE = f.STATE_CODE)
  AND NOT EXISTS (SELECT 1 FROM shipmt s WHERE s.DEST_STATE = f.STATE_CODE)
ORDER BY f.STATE_CODE;


/* =====================================================================
   9. SHIPMT - STRUCTURE OF THE DATA
   ===================================================================== */

-- 9.1 Every column has its dictionary description. Expected: 20, 0
SELECT COUNT(*)                 AS column_count,
       SUM(COLUMN_COMMENT = '') AS columns_without_comment
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'deliveryops' AND TABLE_NAME = 'shipmt';


/* =====================================================================
   10. SHIPMT - DATA CONTENT
   ===================================================================== */

-- 10.1 Row count vs User's Guide. Expected: 5978523, 0
SELECT COUNT(*) AS loaded_rows, COUNT(*) - 5978523 AS difference
FROM shipmt;

-- 10.2 SHIPMT_ID range and format. Expected: 0000001, 5978523, 0, 0
SELECT MIN(SHIPMT_ID)                        AS min_id,
       MAX(SHIPMT_ID)                        AS max_id,
       SUM(SHIPMT_ID NOT REGEXP '^[0-9]{7}$') AS bad_id,
       SUM(SHIPMT_ID LIKE '%SHIP%')          AS header_rows
FROM shipmt;

-- 10.3 Missing values (NULL or empty). Expected: 0 in every column
SELECT
  SUM(ORIG_STATE    IS NULL OR ORIG_STATE    = '') AS missing_orig_state,
  SUM(ORIG_MA       IS NULL OR ORIG_MA       = '') AS missing_orig_ma,
  SUM(ORIG_CFS_AREA IS NULL OR ORIG_CFS_AREA = '') AS missing_orig_cfs_area,
  SUM(DEST_STATE    IS NULL OR DEST_STATE    = '') AS missing_dest_state,
  SUM(DEST_MA       IS NULL OR DEST_MA       = '') AS missing_dest_ma,
  SUM(DEST_CFS_AREA IS NULL OR DEST_CFS_AREA = '') AS missing_dest_cfs_area,
  SUM(NAICS         IS NULL OR NAICS         = '') AS missing_naics,
  SUM(QUARTER       IS NULL OR QUARTER       = '') AS missing_quarter,
  SUM(SCTG          IS NULL OR SCTG          = '') AS missing_sctg,
  SUM(MODE          IS NULL OR MODE          = '') AS missing_mode,
  SUM(SHIPMT_VALUE       IS NULL)                  AS missing_value,
  SUM(SHIPMT_WGHT        IS NULL)                  AS missing_wght,
  SUM(SHIPMT_DIST_GC     IS NULL)                  AS missing_dist_gc,
  SUM(SHIPMT_DIST_ROUTED IS NULL)                  AS missing_dist_routed,
  SUM(TEMP_CNTL_YN  IS NULL OR TEMP_CNTL_YN  = '') AS missing_temp_cntl_yn,
  SUM(EXPORT_YN     IS NULL OR EXPORT_YN     = '') AS missing_export_yn,
  SUM(EXPORT_CNTRY  IS NULL OR EXPORT_CNTRY  = '') AS missing_export_cntry,
  SUM(HAZMAT        IS NULL OR HAZMAT        = '') AS missing_hazmat,
  SUM(WGT_FACTOR         IS NULL)                  AS missing_wgt_factor
FROM shipmt;

-- 10.4 Allowed values of the flag and code columns. Expected: 0 for all
SELECT
  SUM(QUARTER      NOT IN ('01','02','03','04'))     AS invalid_quarter,
  SUM(TEMP_CNTL_YN NOT IN ('Y','N'))                 AS invalid_temp_cntl_yn,
  SUM(EXPORT_YN    NOT IN ('Y','N'))                 AS invalid_export_yn,
  SUM(EXPORT_CNTRY NOT IN ('C','M','E','A','S','N')) AS invalid_export_cntry,
  SUM(HAZMAT       NOT IN ('P','H','N'))             AS invalid_hazmat,
  SUM(ORIG_STATE NOT REGEXP '^[0-9]{2}$' OR DEST_STATE NOT REGEXP '^[0-9]{2}$') AS bad_state,
  SUM(ORIG_MA NOT REGEXP '^([0-9]{3}|[0-9]{5})$'
      OR DEST_MA NOT REGEXP '^([0-9]{3}|[0-9]{5})$') AS bad_ma,
  SUM(NAICS NOT REGEXP '^[0-9]{3,6}$')               AS bad_naics,
  SUM(SCTG NOT REGEXP '^[0-9]{2}(-[0-9]{2})?$')      AS bad_sctg,
  SUM(MODE NOT REGEXP '^[0-9]{2,3}$')                AS bad_mode
FROM shipmt;

-- 10.5 Quarter distribution (baseline from the first load)
-- Expected: 01 = 1,574,464 | 02 = 1,556,104 | 03 = 1,491,395 | 04 = 1,356,560
SELECT QUARTER, COUNT(*) AS row_count
FROM shipmt
GROUP BY QUARTER
ORDER BY QUARTER;

-- 10.6 Numeric ranges from the dictionary. Expected: 0 for all
SELECT
  SUM(SHIPMT_VALUE       > 9999999999) AS value_out_of_range,
  SUM(SHIPMT_WGHT        > 9999999999) AS wght_out_of_range,
  SUM(SHIPMT_DIST_GC     > 99999)      AS dist_gc_out_of_range,
  SUM(SHIPMT_DIST_ROUTED > 99999)      AS dist_routed_out_of_range,
  SUM(WGT_FACTOR <= 0 OR WGT_FACTOR > 786400.0) AS wgt_factor_out_of_range,
  SUM(WGT_FACTOR <> ROUND(WGT_FACTOR, 1))       AS wgt_factor_more_than_1_decimal
FROM shipmt;

-- 10.7 WGT_FACTOR range. Expected: 0.100, 786400.000
SELECT MIN(WGT_FACTOR) AS min_wgt_factor, MAX(WGT_FACTOR) AS max_wgt_factor
FROM shipmt;

-- 10.8 Values worth reviewing (INFO: allowed by the dictionary)
SELECT SUM(SHIPMT_VALUE = 0)                    AS value_zero,
       SUM(SHIPMT_WGHT  = 0)                    AS weight_zero,
       SUM(SHIPMT_DIST_ROUTED < SHIPMT_DIST_GC) AS routed_shorter_than_gc
FROM shipmt;

-- 10.9 Rules between columns. Expected: 0, 0, 0, 0
SELECT SUM(ORIG_CFS_AREA <> CONCAT(ORIG_STATE, '-', ORIG_MA)) AS bad_orig_cfs_area,
       SUM(DEST_CFS_AREA <> CONCAT(DEST_STATE, '-', DEST_MA)) AS bad_dest_cfs_area,
       SUM(EXPORT_YN = 'N' AND EXPORT_CNTRY <> 'N')           AS not_export_but_country_given,
       SUM(EXPORT_YN = 'Y' AND EXPORT_CNTRY =  'N')           AS export_but_no_country
FROM shipmt;

-- 10.10 Suppressed codes (INFO: valid values, users must know them)
-- Known: SCTG 00 = 487, MODE 00 = 487, origin 00-00000 = 31,
--        SCTG group codes = 13,996 rows
SELECT SUM(SCTG = '00')                 AS sctg_suppressed,
       SUM(SCTG LIKE '%-%')             AS sctg_group_code,
       SUM(MODE = '00')                 AS mode_suppressed,
       SUM(ORIG_CFS_AREA = '00-00000')  AS origin_fully_suppressed,
       SUM(ORIG_MA = '00000')           AS origin_ma_suppressed
FROM shipmt;

-- 10.11 Rows that look repeated (same values, different SHIPMT_ID) (INFO)
-- Not removed: they can be separate shipments. SHIPMT_ID is the only
-- unique key. This query is heavy; run it alone.
SELECT COUNT(*) AS groups_with_repeats, SUM(n - 1) AS extra_rows
FROM (SELECT COUNT(*) AS n
      FROM shipmt
      GROUP BY ORIG_CFS_AREA, DEST_CFS_AREA, NAICS, QUARTER, SCTG, MODE,
               SHIPMT_VALUE, SHIPMT_WGHT, SHIPMT_DIST_GC, SHIPMT_DIST_ROUTED,
               TEMP_CNTL_YN, EXPORT_YN, EXPORT_CNTRY, HAZMAT, WGT_FACTOR
      HAVING COUNT(*) > 1) r;

-- 10.12 Sample rows: first 3 and last 3
-- Expected: 0000001-0000003 and 5978521-5978523
(SELECT * FROM shipmt ORDER BY SHIPMT_ID ASC  LIMIT 3)
UNION ALL
(SELECT * FROM shipmt ORDER BY SHIPMT_ID DESC LIMIT 3);
