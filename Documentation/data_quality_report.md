# DeliveryOps – Data Quality Report

This report lists the data quality checks run on the `deliveryops` database, their results, the structural fixes made, and the known issues that were left as they are.

- **Database:** `deliveryops` (built on local MySQL 8.0.46, moved to server MySQL 8.4.11)
- **Data:** 2017 CFS Public Use File (5,978,523 shipments) and 9 lookup tables
- **Main rule:** **we never change data values.** Only structural gaps were fixed (missing lookup codes). Cleaning is out of scope; the Databricks team decides how to treat the issues below.

---

## 1. Summary

| Area | Result |
|---|---|
| Row count against the source documentation | PASS – 5,978,523 |
| Primary key uniqueness (all 10 tables) | PASS |
| Missing values in `shipmt` | PASS – none found |
| Orphan records (`shipmt` → lookups) | PASS after fix – 0 (36 missing area codes were added to `cfs_area`) |
| Code values in `shipmt` covered by the lookup tables | PASS – all values found |
| Lookup text quality | KNOWN – trailing and repeated spaces (not changed) |
| `state_fips` abbreviations | KNOWN – `MI` and `NV` each used by 2 codes |
| `cfs_area` row `NN-00000` | KNOWN – state `NN` not in `state_fips` |
| Repeated-looking `shipmt` rows | OPEN – kept as they are, not removed |

---

## 2. Main Table `shipmt`

### 2.1 Volume and identifiers

| Check | Expected | Result | Status |
|---|---|---|---|
| Row count | 5,978,523 (PUF User's Guide) | 5,978,523 | PASS |
| `SHIPMT_ID` range | `0000001` – `5978523` | `0000001` – `5978523` | PASS |
| `SHIPMT_ID` unique | No duplicates | Primary key created | PASS |

### 2.2 Completeness

| Check | Result | Status |
|---|---|---|
| `NULL` or empty values, all 20 columns | 0 | PASS |
| `MODE`, `HAZMAT`, `EXPORT_CNTRY`, `SCTG` value counts add up to the row count | 5,978,523 each | PASS |

### 2.3 Value ranges

| Column | Check | Result | Status |
|---|---|---|---|
| `QUARTER` | Only `01`–`04` | 01 = 1,574,464 · 02 = 1,556,104 · 03 = 1,491,395 · 04 = 1,356,560 (total 5,978,523) | PASS |
| `WGT_FACTOR` | Positive, 1 decimal | `0.1` – `786,400` | PASS |

### 2.4 Value distribution of code columns

**Transportation mode (`MODE`)** – all 21 codes in `mode` are used.

| Code | Mode | Rows | % |
|---|---|---:|---:|
| `04` | For-hire truck | 2,354,704 | 39.39 |
| `05` | Company-owned truck | 1,825,760 | 30.54 |
| `14` | Parcel, USPS, or courier | 1,566,194 | 26.20 |
| `11` | Air (incl truck & air) | 93,633 | 1.57 |
| `16` | Truck and water | 43,929 | 0.73 |
| `15` | Truck and rail | 36,685 | 0.61 |
| `06` | Rail | 26,280 | 0.44 |
| | 14 other codes | 31,338 | 0.52 |

**Hazardous material (`HAZMAT`)**

| Code | Meaning | Rows | % |
|---|---|---:|---:|
| `N` | Not HAZMAT | 5,568,426 | 93.14 |
| `H` | Other HAZMAT | 216,361 | 3.62 |
| `P` | Class 3.0 HAZMAT (flammable liquids) | 193,736 | 3.24 |

**Export destination (`EXPORT_CNTRY`)**

| Code | Meaning | Rows |
|---|---|---:|
| `N` | Not an export | 5,760,182 |
| `A` | Asia & Oceania | 66,191 |
| `C` | Canada | 64,037 |
| `E` | Europe & Africa | 46,267 |
| `M` | Mexico | 24,138 |
| `S` | Rest of the Americas | 17,708 |

218,341 shipments (3.65 %) are exports.

**Commodity (`SCTG`)** – 51 of the 52 codes in `product_sctg` are used. Code `16` (Crude Petroleum) does not appear in `shipmt`. Largest: `43` Mixed Freight (402,700), `35` Electronics (398,144), `40` Miscellaneous Manufactured Products (367,619).

### 2.5 Aggregated and suppressed codes

To protect respondent confidentiality, the Census Bureau replaced some detailed codes with a less detailed code. These rows are **valid** and were kept. Users must know about them when they group or filter.

| Column | Code(s) | Meaning | Rows |
|---|---|---|---:|
| `MODE` | `00` | Mode suppressed | 487 |
| `MODE` | `02`, `03`, `07`, `13`, `20` | Parent mode used instead of a detailed one (see `mode_collapse`) | 16,003 |
| `SCTG` | `00` | Commodity suppressed | 487 |
| `SCTG` | 9 group codes (`01-05` … `39-43`) | Commodity group used instead of the 2-digit code | 13,996 |
| `ORIG_CFS_AREA` | `00-00000` | Origin state and metro area suppressed | 31 |
| `ORIG_CFS_AREA` | `XX-00000` | Origin metro area suppressed, state shown | see 3.1 |

---

## 3. Referential Integrity (Orphan Records)

### 3.1 Found and fixed: missing origin area codes

| Item | Detail |
|---|---|
| Check | `shipmt.ORIG_CFS_AREA` LEFT JOIN `cfs_area.CFS_AREA_CODE`, rows with no match |
| Finding | Shipments with `ORIG_MA = '00000'` used codes such as `06-00000`, `21-00000` that were not in Appendix A1 |
| Cause | The source documentation lists only `00-00000` and `NN-00000`; the state-level suppressed codes are used in the data but not listed |
| Fix | 36 rows inserted into `cfs_area` (one per missing code), `MA_TYPE = 'R'`, description "Origin metro area suppressed, state (XX) still shown". The 2 existing `00000` rows got `MA_TYPE = 'R'` |
| Data values changed | None – `shipmt` was not touched |
| Result after fix | 0 orphans |

### 3.2 Found and fixed: no state lookup

The CFS files have no state table. `state_fips` (70 FIPS codes, including `00` for "State and metro area suppressed") was added so that `ORIG_STATE` and `DEST_STATE` can be linked.

### 3.3 Final orphan check

| Child column | Parent | Orphans | Status |
|---|---|---:|---|
| `shipmt.ORIG_CFS_AREA` | `cfs_area` | 0 | PASS |
| `shipmt.DEST_CFS_AREA` | `cfs_area` | 0 | PASS |
| `shipmt.ORIG_STATE`, `DEST_STATE` | `state_fips` | 0 | PASS |
| `shipmt.NAICS` | `sector_naic` | 0 | PASS |
| `shipmt.SCTG` | `product_sctg` | 0 | PASS |
| `shipmt.MODE` | `mode` | 0 | PASS |
| `shipmt.EXPORT_CNTRY` | `export_country` | 0 | PASS |
| `shipmt.HAZMAT` | `hazmat` | 0 | PASS |
| `cfs_area.MA_TYPE` | `ma_type` | 0 | PASS |
| `mode_collapse.MODE_CODE`, `LESS_CODE` | `mode` | 0 | PASS |

All 12 foreign keys were created on these columns.

---

## 4. Lookup Tables

| Check | Table | Finding | Status |
|---|---|---|---|
| Row counts | all 9 | `cfs_area` 170, `sector_naic` 45, `product_sctg` 52, `mode` 21, `mode_collapse` 20, `hazmat` 3, `ma_type` 3, `export_country` 6, `state_fips` 70 | PASS |
| Missing values | `cfs_area` | 0 after the update (before: `MA_TYPE` empty on 2 rows) | PASS |
| Trailing space | `cfs_area.DESCRIPTION` | 49 rows end with a space, e.g. `Birmingham-Hoover-Talladega, AL  CFS Area ` | KNOWN |
| Trailing space | `hazmat.DESCRIPTION` | Code `P`: `Class 3.0 HAZMAT (flammable liquids) ` | KNOWN |
| Repeated spaces | `cfs_area.DESCRIPTION` | 84 rows have 2 spaces before "CFS Area"; `48-29700` (Laredo, TX) has 3 | KNOWN |
| Duplicate abbreviation | `state_fips.STATE_ABBR` | `MI` = `26` Michigan and `71` Midway Islands; `NV` = `32` Nevada and `76` Navassa Island | KNOWN |
| Unknown state | `cfs_area` | `NN-00000` uses state `NN`, which is not in `state_fips`; not used in `shipmt` | KNOWN |
| Unused code | `product_sctg` | `16` Crude Petroleum is not used in `shipmt` | INFO |
| Column naming | `product_sctg` | `Description` and `SCTG_Group` use mixed case | INFO |

The spaces come from the source files. They were kept because the tables are already used by the Databricks team and the course videos are recorded. Use `TRIM()` when you compare or display these texts.

---

## 5. Repeated-Looking Shipment Rows

Some `shipmt` rows look repeated: their values match, but their `SHIPMT_ID` is different.

| Item | Detail |
|---|---|
| Status | OPEN |
| Action | None – rows kept as they are |
| Reason | The PUF is a sample of real shipments. Two shipments from the same type of shipper, on the same route, with the same commodity, weight and value can be separate shipments. Without the original survey records, we cannot prove they are entry errors |
| Advice for users | Do not deduplicate on the business columns. Treat `SHIPMT_ID` as the unique shipment |

---

## 6. Rules Between Columns and Value Checks on `shipmt`

Results from our data validation run on `shipmt`:

| Check | Rule | Result | Status |
|---|---|---:|---|
| Origin area code | `ORIG_CFS_AREA` = `CONCAT(ORIG_STATE, '-', ORIG_MA)` | 0 differences | PASS |
| Destination area code | `DEST_CFS_AREA` = `CONCAT(DEST_STATE, '-', DEST_MA)` | 0 differences | PASS |
| Export consistency | `EXPORT_YN = 'N'` but a country given | 0 | PASS |
| Export consistency | `EXPORT_YN = 'Y'` but `EXPORT_CNTRY = 'N'` | 0 | PASS |
| Flag and code values | `TEMP_CNTL_YN`, `EXPORT_YN` only Y/N; `EXPORT_CNTRY` only C/M/E/A/S/N; `HAZMAT` only P/H/N | 0 invalid | PASS |
| State code length | `ORIG_STATE`, `DEST_STATE` are 2 characters | 0 invalid | PASS |
| Numeric ranges | value and weight ≤ 9,999,999,999; distances ≤ 99,999 (dictionary limits) | 0 out of range | PASS |
| `WGT_FACTOR` decimals | Rounded to one decimal (dictionary) | 0 rows with more decimals | PASS |
| Header row | Header line not loaded as data | 0 | PASS |

Values worth reviewing (allowed by the dictionary, reported as INFO by `04_deliveryops_database_validation.sql`): shipments with value 0 or weight 0, and routed distance shorter than great-circle distance.

---

## 7. Scripts Used

| Script | Content |
|---|---|
| `deliveryops_validation_1_structure_lookups.sql` | Structure, lookup tables, orphan checks |
| `deliveryops_validation_2_shipmt.sql` | Checks on the main table (B1–B7) |
| `03_deliveryops_data_quality_checks.sql` | All data quality checks in one script |
| `04_deliveryops_database_validation.sql` | Structure, keys and orphan records (PASS / FAIL) and B1–B7 |
