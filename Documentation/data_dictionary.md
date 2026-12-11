# DeliveryOps – Data Dictionary

This document lists every table and column in the `deliveryops` database: data type, nullability, keys, meaning, allowed values and source.

- **Database:** `deliveryops`
- **MySQL:** server 8.4.11 (built on local 8.0.46), engine InnoDB, character set `utf8mb4`, collation `utf8mb4_0900_ai_ci` (all tables and all text columns)
- **Tables:** 10 (1 main table, 9 lookup tables)
- **Columns:** 43
- **Structure taken from:** `INFORMATION_SCHEMA` on the server (6 Nov 2026)
- **Column meanings taken from:** *2017 CFS Public Use File User's Guide* and its Appendix A (`cfs-2017-puf-users-guide-app-a-aug2020.xlsx`)

Key legend: **PK** = primary key, **FK** = foreign key, **–** = no key.
No column has a default value, `AUTO_INCREMENT` or a `COMMENT`.

---

## 1. Table Overview

| Table | Type | Rows | Primary key | Source |
|---|---|---:|---|---|
| `shipmt` | Main (fact) table | 5,978,523 | `SHIPMT_ID` | CFS 2017 PUF CSV |
| `cfs_area` | Lookup | 170 | `CFS_AREA_CODE` | CFS Appendix A1 (134 rows) + 36 added rows |
| `sector_naic` | Lookup | 45 | `NAIC_CODE` | CFS documentation |
| `product_sctg` | Lookup | 52 | `SCTG_CODE` | CFS documentation |
| `mode` | Lookup | 21 | `MODE_CODE` | CFS documentation |
| `mode_collapse` | Lookup | 20 | `MODE_CODE` | CFS documentation |
| `hazmat` | Lookup | 3 | `HAZMAT_CODE` | Designed by us from the CFS documentation |
| `ma_type` | Lookup | 3 | `MA_TYPE_CODE` | Designed by us from the CFS documentation |
| `export_country` | Lookup | 6 | `EXPORT_CODE` | Designed by us from the CFS documentation |
| `state_fips` | Lookup | 70 | `STATE_CODE` | Taken from outside the CFS files (FIPS state codes) |

---

## 2. `shipmt` – Shipments

One row is one shipment reported by a U.S. shipper in 2017. The values were loaded as they are in the CSV; no value was changed.

| # | Column | Data type | Null | Key | Description |
|---:|---|---|---|---|---|
| 1 | `SHIPMT_ID` | `char(7)` | NO | PK | Shipment identifier, `0000001` – `5978523` |
| 2 | `ORIG_STATE` | `char(2)` | YES | FK → `state_fips` | FIPS code of the origin state |
| 3 | `ORIG_MA` | `char(5)` | YES | – | Origin metropolitan area code (see 3.1) |
| 4 | `ORIG_CFS_AREA` | `char(8)` | YES | FK → `cfs_area` | Origin CFS area = `ORIG_STATE` + `-` + `ORIG_MA` |
| 5 | `DEST_STATE` | `char(2)` | YES | FK → `state_fips` | FIPS code of the destination state |
| 6 | `DEST_MA` | `char(5)` | YES | – | Destination metropolitan area code |
| 7 | `DEST_CFS_AREA` | `char(8)` | YES | FK → `cfs_area` | Destination CFS area = `DEST_STATE` + `-` + `DEST_MA` |
| 8 | `NAICS` | `char(6)` | YES | FK → `sector_naic` | Industry classification (NAICS) of the shipper |
| 9 | `QUARTER` | `char(2)` | YES | – | Quarter of 2017: `01`, `02`, `03`, `04` |
| 10 | `SCTG` | `char(5)` | YES | FK → `product_sctg` | Commodity code (SCTG) of the product shipped |
| 11 | `MODE` | `char(3)` | YES | FK → `mode` | Transportation mode |
| 12 | `SHIPMT_VALUE` | `bigint unsigned` | YES | – | Shipment value in U.S. dollars |
| 13 | `SHIPMT_WGHT` | `bigint unsigned` | YES | – | Shipment weight in pounds |
| 14 | `SHIPMT_DIST_GC` | `int unsigned` | YES | – | Great-circle distance, in miles |
| 15 | `SHIPMT_DIST_ROUTED` | `int unsigned` | YES | – | Routed distance, in miles |
| 16 | `TEMP_CNTL_YN` | `char(1)` | YES | – | Temperature-controlled shipment: `Y` / `N` |
| 17 | `EXPORT_YN` | `char(1)` | YES | – | Export shipment: `Y` / `N` |
| 18 | `EXPORT_CNTRY` | `char(1)` | YES | FK → `export_country` | Export destination; `N` = not an export |
| 19 | `HAZMAT` | `char(1)` | YES | FK → `hazmat` | Hazardous material status |
| 20 | `WGT_FACTOR` | `decimal(12,3)` | YES | – | Tabulation (weighting) factor, `0.1` – `786,400`; used to estimate national totals |

Sample rows (first 3, by `SHIPMT_ID`):

| SHIPMT_ID | ORIG_CFS_AREA | DEST_CFS_AREA | NAICS | QUARTER | SCTG | MODE | VALUE | WGHT | DIST_GC | DIST_ROUTED | TEMP | EXP_YN | EXP_CNTRY | HAZMAT | WGT_FACTOR |
|---|---|---|---|---|---|---|---:|---:|---:|---:|---|---|---|---|---:|
| 0000001 | 06-99999 | 06-260 | 326 | 04 | 43 | 05 | 4380 | 391 | 54 | 60 | N | N | N | N | 328.300 |
| 0000002 | 49-482 | 47-314 | 4541 | 03 | 43 | 14 | 56 | 4 | 1524 | 1810 | N | N | N | N | 8425.300 |
| 0000003 | 06-348 | 06-348 | 4231 | 04 | 34 | 05 | 255 | 440 | 2 | 5 | N | N | N | N | 9120.700 |

Notes:

- The columns allow `NULL`, but the checks found no missing values (see `data_quality_report.md`).
- `TEMP_CNTL_YN`, `EXPORT_YN` and `QUARTER` have no lookup table.
- `SHIPMT_VALUE`, `SHIPMT_WGHT` and the distances are values of one sampled shipment. National totals need `WGT_FACTOR` (value × factor).

---

## 3. `cfs_area` – CFS Areas

Origin and destination areas. A CFS area is a metropolitan area inside a state, or the rest of a state.

| # | Column | Data type | Null | Key | Description |
|---:|---|---|---|---|---|
| 1 | `CFS_AREA_CODE` | `char(8)` | NO | PK | CFS area code, `SS-MMMMM` (8 characters) or `SS-MMM` (6 characters) |
| 2 | `MA_CODE` | `char(5)` | NO | – | Metropolitan area code (see 3.1) |
| 3 | `STATE_CODE` | `char(2)` | NO | – | State FIPS code (no FK, see note) |
| 4 | `MA_TYPE` | `char(1)` | YES | FK → `ma_type` | Area type: `M`, `C` or `R` |
| 5 | `DESCRIPTION` | `varchar(100)` | YES | – | Area name |

### 3.1 `MA_CODE` values

| MA_CODE | MA_TYPE | Meaning | Rows |
|---|---|---|---:|
| 5 digits (e.g. `38060`) | `M` | Metropolitan Statistical Area (MSA) | 16 |
| 3 digits (e.g. `348`) | `C` | Combined Statistical Area (CSA) | 68 |
| `99999` | `R` | Remainder of the state | 48 |
| `00000` | `R` | Origin metro area suppressed (not a real area) | 38 |
| **Total** | | | **170** |

A metro area that crosses state lines has one row per state, for example `34-408`, `36-408`, `42-408` and `09-408` for New York-Newark (NJ, NY, PA and CT parts).

### 3.2 How the 170 rows were built

| Step | Rows | What was done |
|---|---:|---|
| Load `cfs_area.csv` (Appendix A1) | 134 | Loaded unchanged: 132 real areas + `00-00000` and `NN-00000` (both with an empty `MA_TYPE`) |
| `UPDATE cfs_area SET MA_TYPE = 'R' WHERE MA_CODE = '00000'` | 2 updated | The 2 suppressed rows got type `R` |
| `INSERT INTO cfs_area ... SELECT DISTINCT ... FROM shipmt WHERE ORIG_MA = '00000' AND ORIG_STATE <> '00' AND NOT EXISTS (...)` | +36 | One `XX-00000` row for each origin code used in `shipmt` but missing in `cfs_area` |
| **Total** | **170** | |

### 3.3 Suppressed-origin rows (`MA_CODE = '00000'`)

| Code | Description | Meaning |
|---|---|---|
| `00-00000` | Shipment origin suppressed completely | Origin state and metro area are both hidden (31 shipments) |
| `XX-00000` (36 rows) | Origin metro area suppressed, state (XX) still shown | Metro area hidden, state known |
| `NN-00000` | Origin metro area suppressed, state (NN) still shown | From the source file; `NN` is not in `state_fips` and is not used in `shipmt` |

These rows are not real geographic areas. They exist so that every `ORIG_CFS_AREA` in `shipmt` has a matching row.

Note: `STATE_CODE` has no foreign key to `state_fips`, because `NN` does not exist in `state_fips`. This is a known issue (see `database_validation_report.md`).

---

## 4. `sector_naic` – Industry Sectors

| # | Column | Data type | Null | Key | Description |
|---:|---|---|---|---|---|
| 1 | `NAIC_CODE` | `char(6)` | NO | PK | NAICS code used in the CFS (3 to 6 digits) |
| 2 | `DESCRIPTION` | `varchar(255)` | NO | – | Industry name |

| Code length | Rows | Examples |
|---|---:|---|
| 3 digits | 22 | `212` Mining (except oil and gas), `311` Food manufacturing … `339` |
| 4 digits | 21 | `4231` – `4249` merchant wholesalers, `4541` Electronic shopping and mail-order houses, `4931` Warehousing and storage, `5111` Publishers |
| 5 digits | 1 | `45431` Fuel dealers |
| 6 digits | 1 | `551114` Corporate, subsidiary, and regional managing offices |

---

## 5. `product_sctg` – Commodity Codes

| # | Column | Data type | Null | Key | Description |
|---:|---|---|---|---|---|
| 1 | `SCTG_CODE` | `char(5)` | NO | PK | SCTG commodity code |
| 2 | `Description` | `varchar(255)` | NO | – | Commodity name |
| 3 | `SCTG_Group` | `varchar(10)` | YES | – | Commodity group the code belongs to |

| Code type | Rows | Example |
|---|---:|---|
| 2-digit commodity (`01` – `41`, `43`) | 42 | `24` Plastics and Rubber, `43` Mixed Freight |
| Group code (`nn-nn`) | 9 | `01-05` SCTG Group 01-05 (used when the 2-digit code is suppressed) |
| Suppressed | 1 | `00` Commodity code suppressed (`SCTG_Group` = `NULL`) |
| **Total** | **52** | |

Groups: `01-05`, `06-09`, `10-14`, `15-19`, `20-24`, `25-30`, `31-34`, `35-38`, `39-43`.
There is no code `42`.

Note: the column names in this table use mixed case (`Description`, `SCTG_Group`). MySQL column names are not case-sensitive, so queries work either way.

---

## 6. `mode` – Transportation Modes

| # | Column | Data type | Null | Key | Description |
|---:|---|---|---|---|---|
| 1 | `MODE_CODE` | `char(3)` | NO | PK | Mode code (2 or 3 characters) |
| 2 | `DESCRIPTION` | `varchar(100)` | NO | – | Mode name |

| Code | Description | Code | Description |
|---|---|---|---|
| `00` | Mode suppressed | `11` | Air (incl truck & air) |
| `02` | Single mode | `12` | Pipeline |
| `03` | Truck | `13` | Multiple mode |
| `04` | For-hire truck | `14` | Parcel, USPS, or courier |
| `05` | Company-owned truck | `15` | Truck and rail |
| `06` | Rail | `16` | Truck and water |
| `07` | Water | `17` | Rail and water |
| `08` | Inland Water | `18` | Other multiple mode |
| `09` | Great Lakes | `19` | Other mode |
| `10` | Deep Sea | `20` | Non-parcel multimode |
| `101` | Multiple Waterways | | |

---

## 7. `mode_collapse` – Mode Hierarchy

Links each mode to its parent (less detailed) mode. Both columns point to `mode`. Every mode except `00` has a parent.

| # | Column | Data type | Null | Key | Description |
|---:|---|---|---|---|---|
| 1 | `MODE_CODE` | `char(3)` | NO | PK, FK → `mode` | Detailed mode code |
| 2 | `LESS_CODE` | `char(3)` | NO | FK → `mode` | Parent mode code |

Hierarchy:

```
00 (top)
├── 02 Single mode
│   ├── 03 Truck
│   │   ├── 04 For-hire truck
│   │   └── 05 Company-owned truck
│   ├── 06 Rail
│   ├── 07 Water
│   │   ├── 08 Inland Water
│   │   ├── 09 Great Lakes
│   │   ├── 10 Deep Sea
│   │   └── 101 Multiple Waterways
│   ├── 11 Air (incl truck & air)
│   ├── 12 Pipeline
│   └── 19 Other mode
└── 13 Multiple mode
    ├── 14 Parcel, USPS, or courier
    └── 20 Non-parcel multimode
        ├── 15 Truck and rail
        ├── 16 Truck and water
        ├── 17 Rail and water
        └── 18 Other multiple mode
```

---

## 8. `hazmat` – Hazardous Material Status

| # | Column | Data type | Null | Key | Description |
|---:|---|---|---|---|---|
| 1 | `HAZMAT_CODE` | `char(1)` | NO | PK | Hazardous material code |
| 2 | `DESCRIPTION` | `varchar(50)` | NO | – | Meaning of the code |

| Code | Description |
|---|---|
| `H` | Other HAZMAT |
| `N` | Not HAZMAT |
| `P` | Class 3.0 HAZMAT (flammable liquids) |

---

## 9. `ma_type` – Area Types

| # | Column | Data type | Null | Key | Description |
|---:|---|---|---|---|---|
| 1 | `MA_TYPE_CODE` | `char(1)` | NO | PK | Area type code |
| 2 | `DESCRIPTION` | `varchar(100)` | NO | – | Meaning of the code |

| Code | Description |
|---|---|
| `C` | Combined Statistical Area (CSA) type CFS Area |
| `M` | Metropolitan Statistical Area (MSA) type CFS Area |
| `R` | Remainder of State type CFS Area |

---

## 10. `export_country` – Export Destinations

| # | Column | Data type | Null | Key | Description |
|---:|---|---|---|---|---|
| 1 | `EXPORT_CODE` | `char(1)` | NO | PK | Export country or region code |
| 2 | `DESCRIPTION` | `varchar(50)` | NO | – | Country or region name |

| Code | Description |
|---|---|
| `A` | Asia & Oceania |
| `C` | Canada |
| `E` | Europe & Africa |
| `M` | Mexico |
| `N` | Not an export |
| `S` | Rest of the Americas |

---

## 11. `state_fips` – States

| # | Column | Data type | Null | Key | Description |
|---:|---|---|---|---|---|
| 1 | `STATE_CODE` | `char(2)` | NO | PK | State FIPS code |
| 2 | `STATE_NAME` | `varchar(100)` | NO | – | State name |
| 3 | `STATE_ABBR` | `char(2)` | YES | – | Postal abbreviation |

| Content | Rows |
|---|---:|
| `00` State and metro area suppressed (`STATE_ABBR` = `NULL`) | 1 |
| 50 states + District of Columbia (`01` – `56`) | 51 |
| U.S. territories and minor islands (`60` – `95`) | 18 |
| **Total** | **70** |

Notes:

- This table is not part of the CFS files. It was added so that `ORIG_STATE` and `DEST_STATE` link to a state name.
- `MI` is used by both `26` Michigan and `71` Midway Islands; `NV` by both `32` Nevada and `76` Navassa Island. Join on `STATE_CODE`, never on `STATE_ABBR`.

---

## 12. Foreign Keys (12)

All foreign keys use `ON UPDATE NO ACTION` and `ON DELETE NO ACTION`.

| # | Constraint | Child column | Parent column |
|---:|---|---|---|
| 1 | `fk_shipmt_orig_state` | `shipmt.ORIG_STATE` | `state_fips.STATE_CODE` |
| 2 | `fk_shipmt_dest_state` | `shipmt.DEST_STATE` | `state_fips.STATE_CODE` |
| 3 | `fk_shipmt_orig_cfs_area` | `shipmt.ORIG_CFS_AREA` | `cfs_area.CFS_AREA_CODE` |
| 4 | `fk_shipmt_dest_cfs_area` | `shipmt.DEST_CFS_AREA` | `cfs_area.CFS_AREA_CODE` |
| 5 | `fk_shipmt_naic` | `shipmt.NAICS` | `sector_naic.NAIC_CODE` |
| 6 | `fk_shipmt_sctg` | `shipmt.SCTG` | `product_sctg.SCTG_CODE` |
| 7 | `fk_shipmt_mode` | `shipmt.MODE` | `mode.MODE_CODE` |
| 8 | `fk_shipmt_export_country` | `shipmt.EXPORT_CNTRY` | `export_country.EXPORT_CODE` |
| 9 | `fk_shipmt_hazmat` | `shipmt.HAZMAT` | `hazmat.HAZMAT_CODE` |
| 10 | `fk_cfs_area_ma_type` | `cfs_area.MA_TYPE` | `ma_type.MA_TYPE_CODE` |
| 11 | `fk_mode_collapse_mode` | `mode_collapse.MODE_CODE` | `mode.MODE_CODE` |
| 12 | `fk_mode_collapse_less` | `mode_collapse.LESS_CODE` | `mode.MODE_CODE` |

Code columns with **no** foreign key: `shipmt.ORIG_MA`, `shipmt.DEST_MA`, `shipmt.QUARTER`, `shipmt.TEMP_CNTL_YN`, `shipmt.EXPORT_YN`, `cfs_area.STATE_CODE`.

---

## 13. How to Regenerate

The structure in this document comes from `INFORMATION_SCHEMA` on the server. To check it again, run `../Validation Scripts/04_deliveryops_database_validation.sql` (Part A) and `03_deliveryops_data_quality_checks.sql`.
