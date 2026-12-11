/* =====================================================================
   DELIVERYOPS - BUILD THE DATABASE STEP BY STEP
   ---------------------------------------------------------------------
   Purpose
     This script shows how the deliveryops database was built, in the
     same order as the training:

         CREATE  ->  LOAD  ->  CHECK  ->  FIND THE PROBLEM  ->  FIX
                 ->  CHECK AGAIN  ->  ADD THE KEY

   Source data
     2017 Commodity Flow Survey (CFS) Public Use File (PUF)
     U.S. Census Bureau and Bureau of Transportation Statistics
     Data dictionary: cfs-2017-puf-users-guide-app-a-aug2020.xlsx
     State codes   : U.S. Census Bureau, ANSI / FIPS state codes
                     https://www.census.gov/library/reference/code-lists/ansi.2010.html

   Main rule
     We never change data values.
     We only fix structural gaps: missing lookup codes and a missing
     state table.

   CSV files
     LOAD DATA INFILE reads files from the secure_file_priv folder.
     Check it first:  SHOW VARIABLES LIKE 'secure_file_priv';
     Here: C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/

   Final result
     10 tables, 43 columns, 10 primary keys, 12 foreign keys

   Note
     The CHECK queries on shipmt read 5.9 million rows. If Workbench drops
     the connection, raise Edit > Preferences > SQL Editor >
     DBMS connection read timeout, or run the queries one by one.
   ===================================================================== */


/* =====================================================================
   STEP 0. DATABASE
   ===================================================================== */
CREATE DATABASE deliveryops
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE deliveryops;


/* =====================================================================
   STEP 1. SHIPMT - MAIN TABLE (one row = one shipment)
   ---------------------------------------------------------------------
   Source : CFS 2017 PUF CSV.csv (20 columns, 5,978,523 rows)
   Lookup : none yet - the code columns are linked in later steps
   ===================================================================== */

-- 1.1 CREATE
-- Column names, types and descriptions follow the PUF data dictionary.
-- The primary key is added after the load (faster load, and we can first
-- check that SHIPMT_ID is really unique).
--
-- Problem we met:
--   QUARTER was first CHAR(1), because the dictionary says 1, 2, 3, 4.
--   The CSV stores '01', '02', '03', '04', so the load failed
--   ("Data too long"). The table was dropped and created again with
--   QUARTER CHAR(2). Lesson: check the real file, not only the dictionary.
CREATE TABLE shipmt (
  SHIPMT_ID          CHAR(7)         NOT NULL COMMENT 'Shipment identifier. 0000001 – 5,978,523',
  ORIG_STATE         CHAR(2)         NULL     COMMENT 'FIPS state code of shipment origin. 01 - 56',
  ORIG_MA            CHAR(5)         NULL     COMMENT 'Metro area of shipment origin. See Note (1)',
  ORIG_CFS_AREA      CHAR(8)         NULL     COMMENT 'CFS Area of shipment origin. Concatenation of ORIG_STATE and ORIG_MA (ex: 24-12580)',
  DEST_STATE         CHAR(2)         NULL     COMMENT 'FIPS state code of shipment destination. 01-56',
  DEST_MA            CHAR(5)         NULL     COMMENT 'Metro area of shipment destination. See Note (1)',
  DEST_CFS_AREA      CHAR(8)         NULL     COMMENT 'CFS Area of shipment destination. Concatenation of DEST_STATE and DEST_MA (ex: 01-142)',
  NAICS              CHAR(6)         NULL     COMMENT 'Industry classification of shipper. See Note (2)',
  QUARTER            CHAR(2)         NULL     COMMENT 'Quarter of 2017 in which the shipment occurred. 1, 2, 3, 4',
  SCTG               CHAR(5)         NULL     COMMENT '2-digit SCTG commodity code of the shipment. See Note (3)',
  MODE               CHAR(3)         NULL     COMMENT 'Mode of transportation of the shipment. See Note (4)',
  SHIPMT_VALUE       BIGINT UNSIGNED NULL     COMMENT 'Value of the shipment in dollars. 0 – 9,999,999,999',
  SHIPMT_WGHT        BIGINT UNSIGNED NULL     COMMENT 'Weight of the shipment in pounds. 0 – 9,999,999,999',
  SHIPMT_DIST_GC     INT UNSIGNED    NULL     COMMENT 'Great circle distance between shipment origin and destination (in miles). 0 - 99,999',
  SHIPMT_DIST_ROUTED INT UNSIGNED    NULL     COMMENT 'Routed distance between shipment origin and destination (in miles). 0 - 99,999',
  TEMP_CNTL_YN       CHAR(1)         NULL     COMMENT 'Temperature controlled shipment - Yes or No. Y, N',
  EXPORT_YN          CHAR(1)         NULL     COMMENT 'Export shipment - Yes or No. Y, N',
  EXPORT_CNTRY       CHAR(1)         NULL     COMMENT 'Export final destination. C = Canada; M = Mexico; E = Europe & Africa; A = Asia & Oceania; S = Rest of the Americas; N = Not an export',
  HAZMAT             CHAR(1)         NULL     COMMENT 'Hazardous material (HAZMAT) code. P = Class 3.0 Hazmat (flammable liquids); H = Other Hazmat; N = Not Hazmat',
  WGT_FACTOR         DECIMAL(12,3)   NULL     COMMENT 'Shipment tabulation weighting factor. (This factor is also an estimate of the total number of shipments represented by the PUF shipment.) 0 – 786,400.0'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 1.2 LOAD
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/CFS 2017 PUF CSV.csv'
INTO TABLE shipmt
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(SHIPMT_ID, ORIG_STATE, ORIG_MA, ORIG_CFS_AREA, DEST_STATE, DEST_MA, DEST_CFS_AREA,
 NAICS, QUARTER, SCTG, MODE, SHIPMT_VALUE, SHIPMT_WGHT, SHIPMT_DIST_GC,
 SHIPMT_DIST_ROUTED, TEMP_CNTL_YN, EXPORT_YN, EXPORT_CNTRY, HAZMAT, WGT_FACTOR);

-- 1.3 CHECK - row count against the User's Guide
-- Expected: 5978523, difference 0
SELECT COUNT(*)           AS loaded_rows,
       5978523            AS expected_rows,
       COUNT(*) - 5978523 AS difference
FROM shipmt;

-- 1.4 CHECK - the header line was not loaded as data
-- Expected: 0
SELECT COUNT(*) AS header_rows_in_data
FROM shipmt
WHERE SHIPMT_ID LIKE '%SHIP%';

-- 1.5 CHECK - SHIPMT_ID is unique, 7 digits, 0000001 - 5978523
-- Expected: 0 duplicated IDs; 0000001, 5978523, 0, 0
SELECT COUNT(*) AS duplicated_id_count
FROM (SELECT SHIPMT_ID
      FROM shipmt
      GROUP BY SHIPMT_ID
      HAVING COUNT(*) > 1) d;

SELECT MIN(SHIPMT_ID)                       AS min_id,
       MAX(SHIPMT_ID)                       AS max_id,
       SUM(CHAR_LENGTH(SHIPMT_ID) <> 7)     AS id_not_7_chars,
       SUM(SHIPMT_ID NOT REGEXP '^[0-9]+$') AS id_not_all_digits
FROM shipmt;

-- 1.6 KEY - SHIPMT_ID is unique, so it can be the primary key
ALTER TABLE shipmt
  ADD PRIMARY KEY (SHIPMT_ID);

-- 1.7 CHECK - missing values (NULL or empty text)
-- Expected: 0 in every column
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

-- 1.8 CHECK - quarter distribution (saved as a baseline: if these numbers
-- change later, someone changed the data)
-- Expected: 01 = 1,574,464 | 02 = 1,556,104 | 03 = 1,491,395 | 04 = 1,356,560
SELECT QUARTER, COUNT(*) AS row_count
FROM shipmt
GROUP BY QUARTER
ORDER BY QUARTER;

-- 1.9 CHECK - CFS area = state + '-' + metro area
-- Expected: 0, 0
SELECT SUM(ORIG_CFS_AREA <> CONCAT(ORIG_STATE, '-', ORIG_MA)) AS bad_orig_cfs_area,
       SUM(DEST_CFS_AREA <> CONCAT(DEST_STATE, '-', DEST_MA)) AS bad_dest_cfs_area
FROM shipmt;

-- Result of step 1:
--   The table is complete and has a primary key. The code columns
--   (areas, states, NAICS, SCTG, MODE, HAZMAT, EXPORT_CNTRY) still have no
--   lookup table. The next steps build one lookup at a time.


/* =====================================================================
   STEP 2. CFS_AREA - ORIGIN AND DESTINATION AREAS
   ---------------------------------------------------------------------
   Source : cfs_area.csv, built from the data dictionary, tab "App A1"
   Links  : shipmt.ORIG_CFS_AREA, shipmt.DEST_CFS_AREA -> cfs_area
   ===================================================================== */

-- 2.1 CREATE
CREATE TABLE cfs_area (
  CFS_AREA_CODE  CHAR(8)      NOT NULL COMMENT 'CFS Area of shipment origin / destination. Concatenation of STATE and MA (ex: 24-12580)',
  MA_CODE        CHAR(5)      NOT NULL COMMENT 'Metro area of shipment origin / destination (ORIG_MA, DEST_MA). See tab App A1 for the descriptions of valid CFS areas',
  STATE_CODE     CHAR(2)      NOT NULL COMMENT 'FIPS state code of shipment origin / destination (ORIG_STATE, DEST_STATE). 01 - 56',
  MA_TYPE        CHAR(1)      NULL     COMMENT 'C = Combined statistical area (CSA) type CFS Area; M = Metropolitan statistical area (MSA) type CFS Area; R = Remainder of state type CFS Area',
  DESCRIPTION    VARCHAR(100) NULL     COMMENT 'Description of the CFS area (App A1)',
  PRIMARY KEY (CFS_AREA_CODE)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='2017 CFS Areas (CFS 2017 PUF Data Dictionary, App A1)';

-- 2.2 LOAD (the CSV column order is MA, STATE, AREA, TYPE, DESCRIPTION)
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/cfs_area.csv'
INTO TABLE cfs_area
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(MA_CODE, STATE_CODE, CFS_AREA_CODE, MA_TYPE, DESCRIPTION);

-- 2.3 CHECK - row count
-- Expected: 134
SELECT COUNT(*) AS cfs_area_rows
FROM cfs_area;

-- 2.4 CHECK - missing values
-- Result: missing_ma_type = 2, all others 0
SELECT SUM(MA_CODE       IS NULL OR MA_CODE       = '') AS missing_ma_code,
       SUM(STATE_CODE    IS NULL OR STATE_CODE    = '') AS missing_state_code,
       SUM(CFS_AREA_CODE IS NULL OR CFS_AREA_CODE = '') AS missing_cfs_area_code,
       SUM(MA_TYPE       IS NULL OR MA_TYPE       = '') AS missing_ma_type,
       SUM(DESCRIPTION   IS NULL OR DESCRIPTION   = '') AS missing_description
FROM cfs_area;

-- 2.5 FIND - which rows have no MA_TYPE?
-- Result: 00-00000 "Shipment origin suppressed completely"
--         NN-00000 "Origin metro area suppressed, state (NN) still shown"
SELECT *
FROM cfs_area
WHERE MA_TYPE IS NULL OR MA_TYPE = '';

-- 2.6 FIX - give these 2 rows MA_TYPE = 'R'
-- Why R?
--   - App A1 has only 3 area types: C (CSA), M (MSA) and R (remainder of
--     state). R is the type used for an area that is not a metro area.
--   - These rows are not a metro area: the metro area of the origin is
--     suppressed (MA_CODE = 00000). The state part (or nothing) is left,
--     so they belong to type R.
--   - cfs_area.MA_TYPE will get a foreign key to ma_type (step 3). An empty
--     value would block that key.
--   This does not change shipmt data; it only fills an empty lookup field.
--
-- Note on the WHERE clause:
--   With Workbench "Safe Updates" on, an UPDATE whose WHERE does not use a
--   key column stops with Error 1175. The subquery below filters on the
--   primary key (CFS_AREA_CODE), so it runs with Safe Updates on.
--   The inner SELECT is wrapped in a derived table (AS x), because MySQL
--   does not allow a subquery to read the table that is being updated
--   (Error 1093).
UPDATE cfs_area
SET MA_TYPE = 'R'
WHERE CFS_AREA_CODE IN (
    SELECT CFS_AREA_CODE
    FROM (SELECT CFS_AREA_CODE
          FROM cfs_area
          WHERE MA_CODE = '00000') AS x
);

-- 2.7 CHECK AGAIN
-- Expected: 2 rows, both MA_TYPE = R; missing_ma_type = 0
SELECT * FROM cfs_area WHERE MA_CODE = '00000';

SELECT SUM(MA_TYPE IS NULL OR MA_TYPE = '') AS missing_ma_type
FROM cfs_area;

-- 2.8 CHECK - orphan records: area codes in shipmt with no row in cfs_area
-- Result: destination 0, origin 12,940 rows
SELECT COUNT(*) AS orphan_dest_rows
FROM shipmt s
LEFT JOIN cfs_area c ON s.DEST_CFS_AREA = c.CFS_AREA_CODE
WHERE c.CFS_AREA_CODE IS NULL;

SELECT COUNT(*) AS orphan_orig_rows
FROM shipmt s
LEFT JOIN cfs_area c ON s.ORIG_CFS_AREA = c.CFS_AREA_CODE
WHERE c.CFS_AREA_CODE IS NULL;

-- 2.9 FIND - which origin codes are missing?
-- Result: 36 codes, all of the form XX-00000 (for example 06-00000,
-- 21-00000, 48-00000). The origin metro area is suppressed, but the
-- state is shown. App A1 lists only 00-00000 and NN-00000, not these.
SELECT s.ORIG_CFS_AREA, COUNT(*) AS shipment_count
FROM shipmt s
LEFT JOIN cfs_area c ON s.ORIG_CFS_AREA = c.CFS_AREA_CODE
WHERE c.CFS_AREA_CODE IS NULL
GROUP BY s.ORIG_CFS_AREA
ORDER BY s.ORIG_CFS_AREA;

-- 2.10 CHECK - are these codes built correctly (state + '-' + 00000)?
-- Expected: no rows
SELECT ORIG_STATE, ORIG_MA, ORIG_CFS_AREA, COUNT(*) AS shipment_count
FROM shipmt
WHERE ORIG_MA = '00000'
  AND ORIG_CFS_AREA <> CONCAT(ORIG_STATE, '-', ORIG_MA)
GROUP BY ORIG_STATE, ORIG_MA, ORIG_CFS_AREA;

-- 2.11 CHECK - the fully suppressed origin 00-00000 already exists
-- Result: 31 shipments, and the row is in cfs_area
SELECT COUNT(*) AS fully_suppressed_origin
FROM shipmt
WHERE ORIG_MA = '00000' AND ORIG_STATE = '00';

-- 2.12 FIX - add one row for each missing XX-00000 code (36 rows)
-- We do not change shipmt. We add the missing codes to the lookup, with
-- type R and a description that says what the code means.
INSERT INTO cfs_area (MA_CODE, STATE_CODE, CFS_AREA_CODE, MA_TYPE, DESCRIPTION)
SELECT DISTINCT
       s.ORIG_MA,
       s.ORIG_STATE,
       s.ORIG_CFS_AREA,
       'R',
       CONCAT('Origin metro area suppressed, state (', s.ORIG_STATE, ') still shown')
FROM shipmt s
WHERE s.ORIG_MA = '00000'
  AND s.ORIG_STATE <> '00'
  AND NOT EXISTS (SELECT 1
                  FROM cfs_area c
                  WHERE c.CFS_AREA_CODE = s.ORIG_CFS_AREA);
-- Result: 36 row(s) affected

-- 2.13 CHECK AGAIN
-- Expected: 170 rows; 38 rows with MA_CODE = 00000; 0 orphans
SELECT COUNT(*) AS cfs_area_rows FROM cfs_area;

SELECT COUNT(*) AS suppressed_rows FROM cfs_area WHERE MA_CODE = '00000';

SELECT COUNT(*) AS orphan_orig_rows
FROM shipmt s
LEFT JOIN cfs_area c ON s.ORIG_CFS_AREA = c.CFS_AREA_CODE
WHERE c.CFS_AREA_CODE IS NULL;

-- 2.14 KEY - "the orphans found their home": add the foreign keys
ALTER TABLE shipmt
  ADD CONSTRAINT fk_shipmt_orig_cfs_area
  FOREIGN KEY (ORIG_CFS_AREA) REFERENCES cfs_area (CFS_AREA_CODE);

ALTER TABLE shipmt
  ADD CONSTRAINT fk_shipmt_dest_cfs_area
  FOREIGN KEY (DEST_CFS_AREA) REFERENCES cfs_area (CFS_AREA_CODE);


/* =====================================================================
   STEP 3. MA_TYPE - AREA TYPES
   ---------------------------------------------------------------------
   Source : designed by us from the MA_TYPE codes in App A1
   Links  : cfs_area.MA_TYPE -> ma_type
   ===================================================================== */

-- 3.1 CHECK - which types are used in cfs_area?
-- Expected: C, M, R only (no empty value after step 2.6)
SELECT MA_TYPE, COUNT(*) AS area_count
FROM cfs_area
GROUP BY MA_TYPE
ORDER BY MA_TYPE;

-- 3.2 CREATE + INSERT
CREATE TABLE ma_type (
  MA_TYPE_CODE CHAR(1)      NOT NULL,
  DESCRIPTION  VARCHAR(100) NOT NULL,
  PRIMARY KEY (MA_TYPE_CODE)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO ma_type (MA_TYPE_CODE, DESCRIPTION) VALUES
  ('C', 'Combined Statistical Area (CSA) type CFS Area'),
  ('M', 'Metropolitan Statistical Area (MSA) type CFS Area'),
  ('R', 'Remainder of State type CFS Area');

-- 3.3 CHECK - orphan types
-- Expected: no rows
SELECT c.MA_TYPE, COUNT(*) AS orphan_count
FROM cfs_area c
LEFT JOIN ma_type m ON c.MA_TYPE = m.MA_TYPE_CODE
WHERE m.MA_TYPE_CODE IS NULL
GROUP BY c.MA_TYPE;

-- 3.4 KEY
ALTER TABLE cfs_area
  ADD CONSTRAINT fk_cfs_area_ma_type
  FOREIGN KEY (MA_TYPE) REFERENCES ma_type (MA_TYPE_CODE);


/* =====================================================================
   STEP 4. SECTOR_NAIC - INDUSTRY OF THE SHIPPER
   ---------------------------------------------------------------------
   Source : sector_naic.csv, built from the data dictionary (NAICS)
   Links  : shipmt.NAICS -> sector_naic
   ===================================================================== */

-- 4.1 CREATE
CREATE TABLE sector_naic (
  NAIC_CODE   CHAR(6)      NOT NULL,
  DESCRIPTION VARCHAR(255) NOT NULL,
  PRIMARY KEY (NAIC_CODE)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 4.2 LOAD
-- Problem we met:
--   The first loads used LINES TERMINATED BY '\r\n' (and once a wrong
--   folder name). This CSV has Unix line endings, so the load did not
--   work. The table was dropped, created again and loaded with '\n'.
--   Lesson: check the line endings of every CSV (Notepad++: CRLF or LF).
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/sector_naic.csv'
INTO TABLE sector_naic
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(NAIC_CODE, DESCRIPTION);

-- 4.3 CHECK
-- Expected: 45 rows; no orphan NAICS codes in shipmt
SELECT COUNT(*) AS sector_naic_rows FROM sector_naic;

SELECT DISTINCT s.NAICS
FROM shipmt s
LEFT JOIN sector_naic n ON s.NAICS = n.NAIC_CODE
WHERE n.NAIC_CODE IS NULL;

-- 4.4 KEY
ALTER TABLE shipmt
  ADD CONSTRAINT fk_shipmt_naic
  FOREIGN KEY (NAICS) REFERENCES sector_naic (NAIC_CODE);


/* =====================================================================
   STEP 5. HAZMAT - HAZARDOUS MATERIAL STATUS
   ---------------------------------------------------------------------
   Source : designed by us from the HAZMAT codes in the data dictionary
   Links  : shipmt.HAZMAT -> hazmat
   ===================================================================== */

-- 5.1 CHECK - which codes are used in shipmt?
-- Result: H = 216,361 | N = 5,568,426 | P = 193,736
SELECT HAZMAT, COUNT(*) AS shipment_count
FROM shipmt
GROUP BY HAZMAT
ORDER BY HAZMAT;

-- 5.2 CREATE + INSERT (the 3 codes of the data dictionary)
CREATE TABLE hazmat (
  HAZMAT_CODE CHAR(1)     NOT NULL,
  DESCRIPTION VARCHAR(50) NOT NULL,
  PRIMARY KEY (HAZMAT_CODE)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Note: the description of P ends with a space. It was inserted that way
-- and kept (known issue K2 in the validation report).
INSERT INTO hazmat (HAZMAT_CODE, DESCRIPTION) VALUES
  ('P', 'Class 3.0 HAZMAT (flammable liquids) '),
  ('H', 'Other HAZMAT'),
  ('N', 'Not HAZMAT');

-- 5.3 CHECK - codes outside P / H / N, orphans
-- Expected: no rows; 0
SELECT DISTINCT HAZMAT
FROM shipmt
WHERE HAZMAT NOT IN ('P', 'H', 'N');

SELECT COUNT(*) AS orphan_count
FROM shipmt s
LEFT JOIN hazmat h ON s.HAZMAT = h.HAZMAT_CODE
WHERE h.HAZMAT_CODE IS NULL;

-- 5.4 KEY
ALTER TABLE shipmt
  ADD CONSTRAINT fk_shipmt_hazmat
  FOREIGN KEY (HAZMAT) REFERENCES hazmat (HAZMAT_CODE);


/* =====================================================================
   STEP 6. EXPORT_COUNTRY - EXPORT DESTINATION
   ---------------------------------------------------------------------
   Source : designed by us from the EXPORT_CNTRY codes in the dictionary
   Links  : shipmt.EXPORT_CNTRY -> export_country
   ===================================================================== */

-- 6.1 CHECK - EXPORT_YN and EXPORT_CNTRY together
-- Expected: EXPORT_YN = N only with EXPORT_CNTRY = N;
--           EXPORT_YN = Y only with A, C, E, M, S
SELECT EXPORT_YN, EXPORT_CNTRY, COUNT(*) AS shipment_count
FROM shipmt
GROUP BY EXPORT_YN, EXPORT_CNTRY
ORDER BY EXPORT_YN, EXPORT_CNTRY;

-- 6.2 CREATE + INSERT
CREATE TABLE export_country (
  EXPORT_CODE CHAR(1)     NOT NULL,
  DESCRIPTION VARCHAR(50) NOT NULL,
  PRIMARY KEY (EXPORT_CODE)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO export_country (EXPORT_CODE, DESCRIPTION) VALUES
  ('C', 'Canada'),
  ('M', 'Mexico'),
  ('E', 'Europe & Africa'),
  ('A', 'Asia & Oceania'),
  ('S', 'Rest of the Americas'),
  ('N', 'Not an export');

-- 6.3 CHECK - orphans
-- Expected: 0
SELECT COUNT(*) AS orphan_count
FROM shipmt s
LEFT JOIN export_country e ON s.EXPORT_CNTRY = e.EXPORT_CODE
WHERE e.EXPORT_CODE IS NULL;

-- 6.4 KEY
-- The index was created in Workbench (Alter Table > Foreign Keys), which
-- gave it the name fk_shipmt_export_country_idx.
ALTER TABLE shipmt
  ADD INDEX fk_shipmt_export_country_idx (EXPORT_CNTRY ASC) VISIBLE;

ALTER TABLE shipmt
  ADD CONSTRAINT fk_shipmt_export_country
  FOREIGN KEY (EXPORT_CNTRY) REFERENCES export_country (EXPORT_CODE);


/* =====================================================================
   STEP 7. PRODUCT_SCTG - COMMODITY CODES
   ---------------------------------------------------------------------
   Source : data dictionary (SCTG codes)
   Links  : shipmt.SCTG -> product_sctg
   ===================================================================== */

-- 7.1 CREATE
CREATE TABLE product_sctg (
  SCTG_CODE   CHAR(5)      NOT NULL,
  Description VARCHAR(255) NOT NULL,
  SCTG_Group  VARCHAR(10)  NULL,
  PRIMARY KEY (SCTG_CODE)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 7.2 INSERT - the 2-digit codes of the dictionary and 00 (suppressed)
INSERT INTO product_sctg (SCTG_CODE, Description, SCTG_Group) VALUES
  ('01', 'Animals and Fish (live)', '01-05'),
  ('02', 'Cereal Grains (includes seed)', '01-05'),
  ('03', 'Agricultural Products (excludes Animal Feed, Cereal Grains, and Forage Products)', '01-05'),
  ('04', 'Animal Feed, Eggs, Honey, and Other Products of Animal Origin', '01-05'),
  ('05', 'Meat, Poultry, Fish, Seafood, and Their Preparations', '01-05'),
  ('06', 'Milled Grain Products and Preparations, and Bakery Products', '06-09'),
  ('07', 'Other Prepared Foodstuffs, and Fats and Oils', '06-09'),
  ('08', 'Alcoholic Beverages and Denatured Alcohol', '06-09'),
  ('09', 'Tobacco Products', '06-09'),
  ('10', 'Monumental or Building Stone', '10-14'),
  ('11', 'Natural Sands', '10-14'),
  ('12', 'Gravel and Crushed Stone (excludes Dolomite and Slate)', '10-14'),
  ('13', 'Other Non-Metallic Minerals not elsewhere classified', '10-14'),
  ('14', 'Metallic Ores and Concentrates', '10-14'),
  ('15', 'Coal', '15-19'),
  ('16', 'Crude Petroleum', '15-19'),
  ('17', 'Gasoline, Aviation Turbine Fuel, and Ethanol (includes Kerosene, and Fuel Alcohols)', '15-19'),
  ('18', 'Fuel Oils (includes Diesel, Bunker C, and Biodiesel)', '15-19'),
  ('19', 'Other Coal and Petroleum Products, not elsewhere classified', '15-19'),
  ('20', 'Basic Chemicals', '20-24'),
  ('21', 'Pharmaceutical Products', '20-24'),
  ('22', 'Fertilizers', '20-24'),
  ('23', 'Other Chemical Products and Preparations', '20-24'),
  ('24', 'Plastics and Rubber', '20-24'),
  ('25', 'Logs and Other Wood in the Rough', '25-30'),
  ('26', 'Wood Products', '25-30'),
  ('27', 'Pulp, Newsprint, Paper, and Paperboard', '25-30'),
  ('28', 'Paper or Paperboard Articles', '25-30'),
  ('29', 'Printed Products', '25-30'),
  ('30', 'Textiles, Leather, and Articles of Textiles or Leather', '25-30'),
  ('31', 'Non-Metallic Mineral Products', '31-34'),
  ('32', 'Base Metal in Primary or Semi-Finished Forms and in Finished Basic Shapes', '31-34'),
  ('33', 'Articles of Base Metal', '31-34'),
  ('34', 'Machinery', '31-34'),
  ('35', 'Electronic and Other Electrical Equipment and Components, and Office Equipment', '35-38'),
  ('36', 'Motorized and Other Vehicles (includes parts)', '35-38'),
  ('37', 'Transportation Equipment, not elsewhere classified', '35-38'),
  ('38', 'Precision Instruments and Apparatus', '35-38'),
  ('39', 'Furniture, Mattresses and Mattress Supports, Lamps, Lighting Fittings, and Illuminated Signs', '39-43'),
  ('40', 'Miscellaneous Manufactured Products', '39-43'),
  ('41', 'Waste and Scrap (excludes of agriculture or food, see 041xx)', '39-43'),
  ('43', 'Mixed Freight', '39-43'),
  ('00', 'Commodity code suppressed', NULL);

-- 7.3 CHECK - every code is inside its group range
-- Expected: no rows
SELECT SCTG_CODE, SCTG_Group
FROM product_sctg
WHERE SCTG_Group IS NOT NULL
  AND CAST(SCTG_CODE AS UNSIGNED) NOT BETWEEN
      CAST(SUBSTRING_INDEX(SCTG_Group, '-', 1)  AS UNSIGNED)
  AND CAST(SUBSTRING_INDEX(SCTG_Group, '-', -1) AS UNSIGNED);

-- 7.4 CHECK - orphan SCTG codes in shipmt
-- Result: 9 codes are missing: 01-05, 06-09, 10-14, 15-19, 20-24,
--         25-30, 31-34, 35-38, 39-43 (13,996 shipments)
SELECT s.SCTG, COUNT(*) AS shipment_count
FROM shipmt s
LEFT JOIN product_sctg p ON s.SCTG = p.SCTG_CODE
WHERE p.SCTG_CODE IS NULL
GROUP BY s.SCTG
ORDER BY s.SCTG;

-- 7.5 FIND - is it a format problem (spaces, length)?
-- Result: no. The codes are real group codes with a hyphen. When the
-- 2-digit code is suppressed to protect the shipper, the PUF gives the
-- group of the commodity instead.
SELECT SCTG, LENGTH(SCTG) AS code_length, COUNT(*) AS shipment_count
FROM shipmt
WHERE SCTG LIKE '%-%'
GROUP BY SCTG
ORDER BY SCTG;

-- 7.6 FIX - add the 9 group codes to the lookup
INSERT INTO product_sctg (SCTG_CODE, Description, SCTG_Group) VALUES
  ('01-05', 'SCTG Group 01-05', '01-05'),
  ('06-09', 'SCTG Group 06-09', '06-09'),
  ('10-14', 'SCTG Group 10-14', '10-14'),
  ('15-19', 'SCTG Group 15-19', '15-19'),
  ('20-24', 'SCTG Group 20-24', '20-24'),
  ('25-30', 'SCTG Group 25-30', '25-30'),
  ('31-34', 'SCTG Group 31-34', '31-34'),
  ('35-38', 'SCTG Group 35-38', '35-38'),
  ('39-43', 'SCTG Group 39-43', '39-43');

-- 7.7 CHECK AGAIN
-- Expected: 52 rows; 0 orphans
SELECT COUNT(*) AS product_sctg_rows FROM product_sctg;

SELECT COUNT(*) AS orphan_count
FROM shipmt s
LEFT JOIN product_sctg p ON s.SCTG = p.SCTG_CODE
WHERE p.SCTG_CODE IS NULL;

-- 7.8 KEY
ALTER TABLE shipmt
  ADD CONSTRAINT fk_shipmt_sctg
  FOREIGN KEY (SCTG) REFERENCES product_sctg (SCTG_CODE);


/* =====================================================================
   STEP 8. STATE_FIPS - STATES AND TERRITORIES
   ---------------------------------------------------------------------
   Source : U.S. Census Bureau, ANSI / FIPS state codes
            (not part of the CFS files)
   Links  : shipmt.ORIG_STATE, shipmt.DEST_STATE -> state_fips
   ===================================================================== */

-- 8.1 FIND - the state codes in shipmt have no table to link to
-- The CFS files give a state code (01, 06, 48 ...) but no state name.
-- Which codes are used?
SELECT ORIG_STATE AS state_code, COUNT(*) AS shipment_count
FROM shipmt
GROUP BY ORIG_STATE
ORDER BY ORIG_STATE;

-- Are territory codes used? (60 American Samoa ... 95 Palmyra Atoll)
-- Result: no rows
SELECT ORIG_STATE, COUNT(*) AS shipment_count
FROM shipmt
WHERE ORIG_STATE IN ('60','64','66','67','68','69','70','71','72',
                     '74','76','78','79','81','84','86','89','95')
GROUP BY ORIG_STATE;

-- 8.2 CREATE + INSERT - the full FIPS list from the Census Bureau
-- STATE_ABBR was first NOT NULL (see 8.4).
CREATE TABLE state_fips (
  STATE_CODE CHAR(2)      NOT NULL,
  STATE_NAME VARCHAR(100) NOT NULL,
  STATE_ABBR CHAR(2)      NOT NULL,
  PRIMARY KEY (STATE_CODE)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO state_fips (STATE_CODE, STATE_NAME, STATE_ABBR) VALUES
  -- 50 states and the District of Columbia
  ('01', 'Alabama', 'AL'),
  ('02', 'Alaska', 'AK'),
  ('04', 'Arizona', 'AZ'),
  ('05', 'Arkansas', 'AR'),
  ('06', 'California', 'CA'),
  ('08', 'Colorado', 'CO'),
  ('09', 'Connecticut', 'CT'),
  ('10', 'Delaware', 'DE'),
  ('11', 'District of Columbia', 'DC'),
  ('12', 'Florida', 'FL'),
  ('13', 'Georgia', 'GA'),
  ('15', 'Hawaii', 'HI'),
  ('16', 'Idaho', 'ID'),
  ('17', 'Illinois', 'IL'),
  ('18', 'Indiana', 'IN'),
  ('19', 'Iowa', 'IA'),
  ('20', 'Kansas', 'KS'),
  ('21', 'Kentucky', 'KY'),
  ('22', 'Louisiana', 'LA'),
  ('23', 'Maine', 'ME'),
  ('24', 'Maryland', 'MD'),
  ('25', 'Massachusetts', 'MA'),
  ('26', 'Michigan', 'MI'),
  ('27', 'Minnesota', 'MN'),
  ('28', 'Mississippi', 'MS'),
  ('29', 'Missouri', 'MO'),
  ('30', 'Montana', 'MT'),
  ('31', 'Nebraska', 'NE'),
  ('32', 'Nevada', 'NV'),
  ('33', 'New Hampshire', 'NH'),
  ('34', 'New Jersey', 'NJ'),
  ('35', 'New Mexico', 'NM'),
  ('36', 'New York', 'NY'),
  ('37', 'North Carolina', 'NC'),
  ('38', 'North Dakota', 'ND'),
  ('39', 'Ohio', 'OH'),
  ('40', 'Oklahoma', 'OK'),
  ('41', 'Oregon', 'OR'),
  ('42', 'Pennsylvania', 'PA'),
  ('44', 'Rhode Island', 'RI'),
  ('45', 'South Carolina', 'SC'),
  ('46', 'South Dakota', 'SD'),
  ('47', 'Tennessee', 'TN'),
  ('48', 'Texas', 'TX'),
  ('49', 'Utah', 'UT'),
  ('50', 'Vermont', 'VT'),
  ('51', 'Virginia', 'VA'),
  ('53', 'Washington', 'WA'),
  ('54', 'West Virginia', 'WV'),
  ('55', 'Wisconsin', 'WI'),
  ('56', 'Wyoming', 'WY'),
  -- territories
  ('60', 'American Samoa', 'AS'),
  ('64', 'Federated States of Micronesia', 'FM'),
  ('66', 'Guam', 'GU'),
  ('68', 'Marshall Islands', 'MH'),
  ('69', 'Northern Mariana Islands', 'MP'),
  ('70', 'Palau', 'PW'),
  ('72', 'Puerto Rico', 'PR'),
  ('74', 'U.S. Minor Outlying Islands', 'UM'),
  ('78', 'U.S. Virgin Islands', 'VI'),
  -- minor outlying islands
  ('67', 'Johnston Atoll', 'JA'),
  ('71', 'Midway Islands', 'MI'),
  ('76', 'Navassa Island', 'NV'),
  ('79', 'Wake Island', 'WK'),
  ('81', 'Baker Island', 'BI'),
  ('84', 'Howland Island', 'HL'),
  ('86', 'Jarvis Island', 'JI'),
  ('89', 'Kingman Reef', 'KR'),
  ('95', 'Palmyra Atoll', 'PL');

-- 8.3 CHECK - orphan state codes
-- Result: orphans found. The shipments with origin 00-00000 use state
-- code '00' (state and metro area suppressed), which is not a FIPS code.
SELECT COUNT(*) AS orphan_orig
FROM shipmt s
LEFT JOIN state_fips f ON s.ORIG_STATE = f.STATE_CODE
WHERE f.STATE_CODE IS NULL;

SELECT s.SHIPMT_ID, s.ORIG_STATE, s.ORIG_MA, s.ORIG_CFS_AREA
FROM shipmt s
LEFT JOIN state_fips f ON s.ORIG_STATE = f.STATE_CODE
WHERE f.STATE_CODE IS NULL;

-- 8.4 FIX - add code '00'
-- First try: INSERT ... ('00', 'State and metro area suppressed', NULL)
-- failed, because STATE_ABBR was NOT NULL and '00' has no abbreviation.
-- So the column was changed to allow NULL, then the row was inserted.
ALTER TABLE state_fips
  MODIFY COLUMN STATE_ABBR CHAR(2) NULL;

INSERT INTO state_fips (STATE_CODE, STATE_NAME, STATE_ABBR) VALUES
  ('00', 'State and metro area suppressed', NULL);

-- 8.5 CHECK AGAIN
-- Expected: 70 rows; 0, 0
SELECT COUNT(*) AS state_fips_rows FROM state_fips;

SELECT COUNT(*) AS orphan_orig
FROM shipmt s
LEFT JOIN state_fips f ON s.ORIG_STATE = f.STATE_CODE
WHERE f.STATE_CODE IS NULL;

SELECT COUNT(*) AS orphan_dest
FROM shipmt s
LEFT JOIN state_fips f ON s.DEST_STATE = f.STATE_CODE
WHERE f.STATE_CODE IS NULL;

-- 8.6 KEY
ALTER TABLE shipmt
  ADD CONSTRAINT fk_shipmt_orig_state
  FOREIGN KEY (ORIG_STATE) REFERENCES state_fips (STATE_CODE);

ALTER TABLE shipmt
  ADD CONSTRAINT fk_shipmt_dest_state
  FOREIGN KEY (DEST_STATE) REFERENCES state_fips (STATE_CODE);

-- 8.7 CHECK - abbreviations are not unique
-- Result: MI = 26 Michigan and 71 Midway Islands
--         NV = 32 Nevada and 76 Navassa Island
-- Kept as published. Always join on STATE_CODE, never on STATE_ABBR.
SELECT STATE_ABBR, COUNT(*) AS code_count
FROM state_fips
WHERE STATE_ABBR IS NOT NULL
GROUP BY STATE_ABBR
HAVING COUNT(*) > 1;


/* =====================================================================
   STEP 9. MODE - TRANSPORTATION MODES
   ---------------------------------------------------------------------
   Source : MODE.csv, built from the data dictionary
   Links  : shipmt.MODE -> mode
   ===================================================================== */

-- 9.1 CREATE
CREATE TABLE mode (
  MODE_CODE   CHAR(3)      NOT NULL,
  DESCRIPTION VARCHAR(100) NOT NULL,
  PRIMARY KEY (MODE_CODE)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 9.2 LOAD
-- After the first load attempts the table was dropped, created again
-- and loaded.
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/MODE.csv'
INTO TABLE mode
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(MODE_CODE, DESCRIPTION);

-- 9.3 CHECK
-- Expected: 21 rows; no orphan MODE codes in shipmt
SELECT COUNT(*) AS mode_rows FROM mode;

SELECT DISTINCT s.MODE
FROM shipmt s
LEFT JOIN mode m ON s.MODE = m.MODE_CODE
WHERE m.MODE_CODE IS NULL;

-- 9.4 KEY
-- The foreign key is added after the load: on an empty mode table every
-- shipmt row would be an orphan and the key would fail.
ALTER TABLE shipmt
  ADD CONSTRAINT fk_shipmt_mode
  FOREIGN KEY (MODE) REFERENCES mode (MODE_CODE);


/* =====================================================================
   STEP 10. MODE_COLLAPSE - MODE HIERARCHY (mode -> parent mode)
   ---------------------------------------------------------------------
   Source : MODE_COLLAPSE.csv, built from the data dictionary
   Links  : mode_collapse.MODE_CODE, mode_collapse.LESS_CODE -> mode
   ===================================================================== */

-- 10.1 CREATE (with both foreign keys, because mode is already loaded)
CREATE TABLE mode_collapse (
  MODE_CODE CHAR(3) NOT NULL,
  LESS_CODE CHAR(3) NOT NULL,
  PRIMARY KEY (MODE_CODE),
  CONSTRAINT fk_mode_collapse_mode
    FOREIGN KEY (MODE_CODE) REFERENCES mode (MODE_CODE),
  CONSTRAINT fk_mode_collapse_less
    FOREIGN KEY (LESS_CODE) REFERENCES mode (MODE_CODE)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 10.2 LOAD
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/MODE_COLLAPSE.csv'
INTO TABLE mode_collapse
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(MODE_CODE, LESS_CODE);

-- 10.3 CHECK - 20 rows, and every link has a name on both sides
-- Expected: 20; 20 rows in the join
SELECT COUNT(*) AS mode_collapse_rows FROM mode_collapse;

SELECT mc.MODE_CODE, m1.DESCRIPTION AS mode_description,
       mc.LESS_CODE, m2.DESCRIPTION AS parent_description
FROM mode_collapse mc
JOIN mode m1 ON mc.MODE_CODE = m1.MODE_CODE
JOIN mode m2 ON mc.LESS_CODE = m2.MODE_CODE
ORDER BY mc.MODE_CODE;


/* =====================================================================
   STEP 11. THE ONE KEY WE COULD NOT ADD
   cfs_area.STATE_CODE -> state_fips.STATE_CODE
   ===================================================================== */

-- 11.1 CHECK
-- Result: 1 row, NN-00000 (from App A1). 'NN' is not a FIPS code and is
-- not used in shipmt.
SELECT c.CFS_AREA_CODE, c.STATE_CODE, c.DESCRIPTION
FROM cfs_area c
LEFT JOIN state_fips f ON c.STATE_CODE = f.STATE_CODE
WHERE f.STATE_CODE IS NULL;

-- 11.2 DECISION
-- We do not invent a state 'NN' and we do not delete a row of the source
-- documentation. The foreign key is not created. Recorded as known
-- issue K1 in database_validation_report.md.


/* =====================================================================
   STEP 12. FINAL CHECK
   ===================================================================== */

-- 12.1 Row counts
-- Expected: shipmt 5,978,523 | cfs_area 170 | sector_naic 45 |
--           product_sctg 52 | mode 21 | mode_collapse 20 | hazmat 3 |
--           ma_type 3 | export_country 6 | state_fips 70
SELECT 'shipmt' AS table_name, COUNT(*) AS row_count FROM shipmt
UNION ALL SELECT 'cfs_area',       COUNT(*) FROM cfs_area
UNION ALL SELECT 'sector_naic',    COUNT(*) FROM sector_naic
UNION ALL SELECT 'product_sctg',   COUNT(*) FROM product_sctg
UNION ALL SELECT 'mode',           COUNT(*) FROM mode
UNION ALL SELECT 'mode_collapse',  COUNT(*) FROM mode_collapse
UNION ALL SELECT 'hazmat',         COUNT(*) FROM hazmat
UNION ALL SELECT 'ma_type',        COUNT(*) FROM ma_type
UNION ALL SELECT 'export_country', COUNT(*) FROM export_country
UNION ALL SELECT 'state_fips',     COUNT(*) FROM state_fips;

-- 12.2 Foreign keys
-- Expected: 12 rows
SELECT TABLE_NAME, CONSTRAINT_NAME, COLUMN_NAME,
       REFERENCED_TABLE_NAME, REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'deliveryops'
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

-- Next: run 03_deliveryops_data_quality_checks.sql and
--       04_deliveryops_database_validation.sql
