# DeliveryOps – Database Validation Report

This report shows the final checks on the `deliveryops` database on the server: objects, row counts, keys, indexes, settings, the local vs server migration check and the known issues.

| Item | Value |
|---|---|
| Server | `10.10.1.88:3306` |
| MySQL version | Server 8.4.11 · Local 8.0.46 |
| Database | `deliveryops` |
| Checked with | `INFORMATION_SCHEMA` queries, `deliveryops_validation_1_structure_lookups.sql`, local vs server comparison script |
| Date | 6 Nov 2026 (structure and row counts); 25 Oct 2026 (validation part 1) |

---

## 1. Result Summary

| # | Check | Expected | Found | Status |
|---:|---|---:|---:|---|
| 1 | Tables | 10 | 10 | PASS |
| 2 | Columns | 43 | 43 | PASS |
| 3 | Primary keys | 10 | 10 | PASS |
| 4 | Foreign keys | 12 | 12 | PASS (one link not created, see K1) |
| 5 | Constraints (PK + FK) | 22 | 22 | PASS |
| 6 | Indexes | 21 | 21 | PASS |
| 7 | Row counts | see 3 | match | PASS |
| 8 | Engine InnoDB on all tables | 10 | 10 | PASS |
| 9 | Collation `utf8mb4_0900_ai_ci` on all tables and text columns | all | all | PASS |
| 10 | Orphan records | 0 | 0 | PASS |
| 11 | Local vs server comparison | identical | identical | PASS |

---

## 2. Tables and Settings

| Table | Engine | Collation | Columns |
|---|---|---|---:|
| `cfs_area` | InnoDB | utf8mb4_0900_ai_ci | 5 |
| `export_country` | InnoDB | utf8mb4_0900_ai_ci | 2 |
| `hazmat` | InnoDB | utf8mb4_0900_ai_ci | 2 |
| `ma_type` | InnoDB | utf8mb4_0900_ai_ci | 2 |
| `mode` | InnoDB | utf8mb4_0900_ai_ci | 2 |
| `mode_collapse` | InnoDB | utf8mb4_0900_ai_ci | 2 |
| `product_sctg` | InnoDB | utf8mb4_0900_ai_ci | 3 |
| `sector_naic` | InnoDB | utf8mb4_0900_ai_ci | 2 |
| `shipmt` | InnoDB | utf8mb4_0900_ai_ci | 20 |
| `state_fips` | InnoDB | utf8mb4_0900_ai_ci | 3 |
| **Total** | | | **43** |

All 38 text columns use `utf8mb4` / `utf8mb4_0900_ai_ci`. The 5 numeric columns (`SHIPMT_VALUE`, `SHIPMT_WGHT`, `SHIPMT_DIST_GC`, `SHIPMT_DIST_ROUTED`, `WGT_FACTOR`) have no character set. No column has a default value or an `AUTO_INCREMENT`.

---

## 3. Row Counts

Exact counts with `COUNT(*)` on the server:

| Table | Expected | Server | Status |
|---|---:|---:|---|
| `shipmt` | 5,978,523 | 5,978,523 | PASS |
| `cfs_area` | 170 | 170 | PASS |
| `sector_naic` | 45 | 45 | PASS |
| `product_sctg` | 52 | 52 | PASS |
| `mode` | 21 | 21 | PASS |
| `mode_collapse` | 20 | 20 | PASS |
| `hazmat` | 3 | 3 | PASS |
| `ma_type` | 3 | 3 | PASS |
| `export_country` | 6 | 6 | PASS |
| `state_fips` | 70 | 70 | PASS |

---

## 4. Primary Keys

| Table | Primary key | Type | Status |
|---|---|---|---|
| `shipmt` | `SHIPMT_ID` | `char(7)` | PASS |
| `cfs_area` | `CFS_AREA_CODE` | `char(8)` | PASS |
| `sector_naic` | `NAIC_CODE` | `char(6)` | PASS |
| `product_sctg` | `SCTG_CODE` | `char(5)` | PASS |
| `mode` | `MODE_CODE` | `char(3)` | PASS |
| `mode_collapse` | `MODE_CODE` | `char(3)` | PASS |
| `hazmat` | `HAZMAT_CODE` | `char(1)` | PASS |
| `ma_type` | `MA_TYPE_CODE` | `char(1)` | PASS |
| `export_country` | `EXPORT_CODE` | `char(1)` | PASS |
| `state_fips` | `STATE_CODE` | `char(2)` | PASS |

---

## 5. Foreign Keys

All use `ON UPDATE NO ACTION` / `ON DELETE NO ACTION`: a lookup row that is in use cannot be deleted or have its code changed.

| # | Constraint | Child → Parent | Status |
|---:|---|---|---|
| 1 | `fk_shipmt_orig_state` | `shipmt.ORIG_STATE` → `state_fips.STATE_CODE` | PASS |
| 2 | `fk_shipmt_dest_state` | `shipmt.DEST_STATE` → `state_fips.STATE_CODE` | PASS |
| 3 | `fk_shipmt_orig_cfs_area` | `shipmt.ORIG_CFS_AREA` → `cfs_area.CFS_AREA_CODE` | PASS |
| 4 | `fk_shipmt_dest_cfs_area` | `shipmt.DEST_CFS_AREA` → `cfs_area.CFS_AREA_CODE` | PASS |
| 5 | `fk_shipmt_naic` | `shipmt.NAICS` → `sector_naic.NAIC_CODE` | PASS |
| 6 | `fk_shipmt_sctg` | `shipmt.SCTG` → `product_sctg.SCTG_CODE` | PASS |
| 7 | `fk_shipmt_mode` | `shipmt.MODE` → `mode.MODE_CODE` | PASS |
| 8 | `fk_shipmt_export_country` | `shipmt.EXPORT_CNTRY` → `export_country.EXPORT_CODE` | PASS |
| 9 | `fk_shipmt_hazmat` | `shipmt.HAZMAT` → `hazmat.HAZMAT_CODE` | PASS |
| 10 | `fk_cfs_area_ma_type` | `cfs_area.MA_TYPE` → `ma_type.MA_TYPE_CODE` | PASS |
| 11 | `fk_mode_collapse_mode` | `mode_collapse.MODE_CODE` → `mode.MODE_CODE` | PASS |
| 12 | `fk_mode_collapse_less` | `mode_collapse.LESS_CODE` → `mode.MODE_CODE` | PASS |
| – | *(not created)* | `cfs_area.STATE_CODE` → `state_fips.STATE_CODE` | KNOWN (K1) |

---

## 6. Indexes (21)

| Table | Index | Column | Unique |
|---|---|---|---|
| `shipmt` | `PRIMARY` | `SHIPMT_ID` | YES |
| `shipmt` | `fk_shipmt_orig_state` | `ORIG_STATE` | NO |
| `shipmt` | `fk_shipmt_dest_state` | `DEST_STATE` | NO |
| `shipmt` | `fk_shipmt_orig_cfs_area` | `ORIG_CFS_AREA` | NO |
| `shipmt` | `fk_shipmt_dest_cfs_area` | `DEST_CFS_AREA` | NO |
| `shipmt` | `fk_shipmt_naic` | `NAICS` | NO |
| `shipmt` | `fk_shipmt_sctg` | `SCTG` | NO |
| `shipmt` | `fk_shipmt_mode` | `MODE` | NO |
| `shipmt` | `fk_shipmt_export_country_idx` | `EXPORT_CNTRY` | NO |
| `shipmt` | `fk_shipmt_hazmat` | `HAZMAT` | NO |
| `cfs_area` | `PRIMARY` | `CFS_AREA_CODE` | YES |
| `cfs_area` | `fk_cfs_area_ma_type` | `MA_TYPE` | NO |
| `mode_collapse` | `PRIMARY` | `MODE_CODE` | YES |
| `mode_collapse` | `fk_mode_collapse_less` | `LESS_CODE` | NO |
| `sector_naic`, `product_sctg`, `mode`, `hazmat`, `ma_type`, `export_country`, `state_fips` | `PRIMARY` | primary key column | YES |

Notes:

- Every foreign key column has an index (MySQL needs one). `mode_collapse.MODE_CODE` uses its primary key index.
- No extra indexes were added; only primary key and foreign key indexes exist.
- The index for `EXPORT_CNTRY` is named `fk_shipmt_export_country_idx` (name created by Workbench); its constraint is `fk_shipmt_export_country`. This is a naming difference only.

---

## 7. Orphan Record Checks

| Child | Parent | Orphans |
|---|---|---:|
| `shipmt.ORIG_STATE` / `DEST_STATE` | `state_fips` | 0 |
| `shipmt.ORIG_CFS_AREA` / `DEST_CFS_AREA` | `cfs_area` | 0 |
| `shipmt.NAICS` | `sector_naic` | 0 |
| `shipmt.SCTG` | `product_sctg` | 0 |
| `shipmt.MODE` | `mode` | 0 |
| `shipmt.EXPORT_CNTRY` | `export_country` | 0 |
| `shipmt.HAZMAT` | `hazmat` | 0 |
| `cfs_area.MA_TYPE` | `ma_type` | 0 |
| `mode_collapse.MODE_CODE` / `LESS_CODE` | `mode` | 0 |

Before the fix, `shipmt.ORIG_CFS_AREA` had orphans: 36 `XX-00000` codes were missing from `cfs_area`. They were added (see `data_quality_report.md`, section 3.1).

---

## 8. Local vs Server Migration Check

The database was built locally, copied to the server with `mysqldump`, and compared object by object.

| Compared | Local | Server | Status |
|---|---:|---:|---|
| Tables | 10 | 10 | PASS |
| Row counts per table | 10 tables | match | PASS |
| Columns (name, type, null, key) | 43 | 43 | PASS |
| Indexes | 21 | 21 | PASS |
| Foreign keys | 12 | 12 | PASS |
| Constraints | 22 | 22 | PASS |

Reports of this run: `../SQL Scripts/DeliveryOps_Control/Database_Migration_Validation/` (`migration_validation_summary.txt`, `execution_log.txt` and the comparison CSV files).

---

## 9. Validation Runs

### 9.1 Part 1 – structure and lookups

Script: `deliveryops_validation_1_structure_lookups.sql` – run on 25 Oct 2026.
All checks PASS except the known issues K1–K4 below.

### 9.2 Part 2 – main table `shipmt`

Checks B1–B7 (`04_deliveryops_database_validation.sql`, Part B). They run as separate queries, because full scans of 5.9 million rows can drop the Workbench connection.

| Check | What is checked | Result | Status |
|---|---|---|---|
| B1 Completeness | Row count 5,978,523; `SHIPMT_ID` 0000001–5978523, 7 digits, no duplicates; no NULL or empty values | All as expected | PASS |
| B2 Values | Flags Y/N; `EXPORT_CNTRY` C/M/E/A/S/N; `HAZMAT` P/H/N; quarters 01–04; state codes 2 characters | 0 invalid values | PASS |
| B3 Numbers | Value, weight and distances within the dictionary limits; `WGT_FACTOR` 0.1–786,400 with one decimal | 0 out of range | PASS |
| B4 Column rules | `ORIG/DEST_CFS_AREA` = state + `-` + metro area; `EXPORT_YN` consistent with `EXPORT_CNTRY` | 0 differences | PASS |
| B5 Integrity | Codes in `shipmt` missing in a lookup table | 0 | PASS |
| B6 Baseline | Rows per quarter equal to the first load: 1,574,464 / 1,556,104 / 1,491,395 / 1,356,560 | Equal | PASS |
| B7 Weighted totals | National estimates with `WGT_FACTOR` (information only) | – | INFO |

## 10. Known Issues

The tables are already used by the Databricks team and the course videos are recorded, so these issues were documented and **not changed**.

| ID | Issue | Impact | Decision |
|---|---|---|---|
| K1 | `cfs_area` row `NN-00000` has `STATE_CODE = 'NN'`, which is not in `state_fips`. Because of this, the foreign key `cfs_area.STATE_CODE` → `state_fips` was not created | No integrity check on `cfs_area.STATE_CODE`. `NN-00000` is not used in `shipmt` | Accepted. A future fix: add `NN` to `state_fips`, then create the foreign key |
| K2 | Trailing space in 49 `cfs_area.DESCRIPTION` values and in `hazmat` code `P` | Exact text comparisons can fail | Accepted. Use `TRIM()`; join on codes |
| K3 | Double spaces in 84 `cfs_area` descriptions (triple in `48-29700`) | Display only | Accepted |
| K4 | `state_fips.STATE_ABBR` is not unique: `MI` (26, 71), `NV` (32, 76) | Grouping by abbreviation merges 2 places | Accepted. Use `STATE_CODE` |

---

## 11. Conclusion

The `deliveryops` database on the server has all 10 tables, 43 columns, 10 primary keys, 12 foreign keys and 21 indexes, with the expected row counts and no orphan records. The server copy is identical to the local copy. The 4 known issues are documented and do not block use.

**Status: VALIDATED – ready for the Databricks team.**
