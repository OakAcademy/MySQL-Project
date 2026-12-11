# DeliveryOps – Data Contract

This contract describes what the DeliveryOps data source delivers to its users: structure, field formats, allowed values, quality guarantees and usage rules.

---

## 1. Parties and Dataset

| Item | Value |
|---|---|
| Provider | DeliveryOps project (data preparation team) |
| Consumer | Databricks team (trainings and data engineering work) |
| Dataset | 2017 Commodity Flow Survey (CFS) Public Use File |
| Original source | U.S. Census Bureau and Bureau of Transportation Statistics |
| License | Public domain (U.S. federal government data); credit the source |
| Personal data | None. Shippers and shipments are anonymous |
| Delivery | MySQL database `deliveryops` on `10.10.1.88:3306`, user `oakacademi_dba` |
| Engine / character set | MySQL 8.4.11 (server; built on local MySQL 8.0.46), InnoDB, `utf8mb4` / `utf8mb4_0900_ai_ci` |
| Update frequency | None – one-time load of a fixed 2017 dataset |
| Contract version | 1.0 (6 Nov 2026) |

---

## 2. Schema

10 tables, 43 columns, 10 primary keys, 12 foreign keys. Full column list: `data_dictionary.md`. Diagram: `er_diagram.md`.

| Table | Grain (one row is …) | Key | Rows |
|---|---|---|---:|
| `shipmt` | one shipment | `SHIPMT_ID` | 5,978,523 |
| `cfs_area` | one CFS area (or one suppressed-origin code) | `CFS_AREA_CODE` | 170 |
| `sector_naic` | one industry code | `NAIC_CODE` | 45 |
| `product_sctg` | one commodity or commodity group code | `SCTG_CODE` | 52 |
| `mode` | one transportation mode | `MODE_CODE` | 21 |
| `mode_collapse` | one mode → parent mode link | `MODE_CODE` | 20 |
| `hazmat` | one hazardous material status | `HAZMAT_CODE` | 3 |
| `ma_type` | one area type | `MA_TYPE_CODE` | 3 |
| `export_country` | one export destination | `EXPORT_CODE` | 6 |
| `state_fips` | one state or territory | `STATE_CODE` | 70 |

---

## 3. Field Rules for `shipmt`

All code columns are **text**, not numbers. Leading zeros are part of the value (`01`, not `1`).

| Column | Format | Allowed values | Unit |
|---|---|---|---|
| `SHIPMT_ID` | 7 digits | `0000001` – `5978523`, unique | – |
| `ORIG_STATE`, `DEST_STATE` | 2 characters | a `state_fips.STATE_CODE` | – |
| `ORIG_MA`, `DEST_MA` | 3 or 5 digits | metro area code, `99999` (rest of state) or `00000` (suppressed) | – |
| `ORIG_CFS_AREA`, `DEST_CFS_AREA` | `SS-MMM` or `SS-MMMMM` | a `cfs_area.CFS_AREA_CODE`; = state + `-` + metro area | – |
| `NAICS` | 3–6 digits | a `sector_naic.NAIC_CODE` | – |
| `QUARTER` | 2 digits | `01`, `02`, `03`, `04` | quarter of 2017 |
| `SCTG` | `nn`, `nn-nn` or `00` | a `product_sctg.SCTG_CODE` | – |
| `MODE` | 2–3 digits | a `mode.MODE_CODE` | – |
| `SHIPMT_VALUE` | whole number | ≥ 0 | U.S. dollars |
| `SHIPMT_WGHT` | whole number | ≥ 0 | pounds |
| `SHIPMT_DIST_GC` | whole number | ≥ 0 | miles (great-circle) |
| `SHIPMT_DIST_ROUTED` | whole number | ≥ 0 | miles (routed) |
| `TEMP_CNTL_YN` | 1 character | `Y`, `N` | – |
| `EXPORT_YN` | 1 character | `Y`, `N` | – |
| `EXPORT_CNTRY` | 1 character | `A`, `C`, `E`, `M`, `N`, `S` | – |
| `HAZMAT` | 1 character | `H`, `N`, `P` | – |
| `WGT_FACTOR` | decimal, 1 decimal place used | `0.1` – `786,400` | – |

Missing values: none are delivered, although the columns allow `NULL`.

---

## 4. Meaning Rules

Users must apply these rules to get correct results.

1. **Weighting.** Each row is one sampled shipment. To estimate national totals, multiply by `WGT_FACTOR` (for example `SUM(SHIPMT_VALUE * WGT_FACTOR)`). A plain `SUM` or `COUNT` describes only the sample.
2. **Suppressed codes are valid values, not errors.**
   - `MODE = '00'` and `SCTG = '00'`: the value is hidden.
   - `ORIG_CFS_AREA = '00-00000'`: origin state and metro area are hidden.
   - `ORIG_CFS_AREA = 'XX-00000'`: origin metro area is hidden, the state is known.
   - `00000` rows in `cfs_area` are **not real geographic areas**. Exclude them from maps and area rankings.
3. **Aggregated codes.** Some rows carry a parent code instead of a detailed one:
   - `MODE`: `02` Single mode, `03` Truck, `07` Water, `13` Multiple mode, `20` Non-parcel multimode. Use `mode_collapse` to roll detailed modes up to the same level before comparing.
   - `SCTG`: group codes `01-05` … `39-43`. Use `product_sctg.SCTG_Group` to compare at group level.
4. **States.** Join on `STATE_CODE`. Do not join or group on `STATE_ABBR`: `MI` and `NV` each belong to 2 codes.
5. **Text values.** Some descriptions end with a space or contain double spaces. Use `TRIM()` when comparing texts. Join on codes, never on descriptions.
6. **Duplicates.** `SHIPMT_ID` is the only unique identifier. Rows that look the same with different IDs are separate records; do not remove them.
7. **Export flag.** `EXPORT_CNTRY = 'N'` means "Not an export".

---

## 5. Quality Guarantees

At delivery, the provider guarantees:

| Guarantee | Check |
|---|---|
| `shipmt` has exactly 5,978,523 rows | `SELECT COUNT(*) FROM shipmt;` |
| Every primary key is unique | 10 primary keys exist |
| No orphan records | 12 foreign keys exist; orphan checks return 0 |
| No data value was changed | Only structural rows were added (36 `cfs_area` rows, `state_fips` table) and 2 empty `MA_TYPE` values were set to `R` |
| Server copy equals the local copy | Local vs server validation: tables, columns, indexes, foreign keys, constraints and row counts all PASS |

Details: `data_quality_report.md` and `database_validation_report.md`.

---

## 6. Known Limitations

| Issue | Impact | Workaround |
|---|---|---|
| `cfs_area.NN-00000` has state `NN`, which is not in `state_fips` | No foreign key on `cfs_area.STATE_CODE` | Not used in `shipmt`; ignore it |
| Trailing and repeated spaces in `cfs_area` and `hazmat` descriptions | Text comparisons may fail | `TRIM()`; join on codes |
| `STATE_ABBR` not unique (`MI`, `NV`) | Grouping by abbreviation merges 2 places | Use `STATE_CODE` |
| `product_sctg` column names in mixed case | Only a naming style difference | None needed |
| Data is from 2017 | Not current freight activity | Use for training, modelling and methods |

---

## 7. Access and Usage Rules

- The Databricks team **reads** from `deliveryops`. Changes to tables or data are made only by the provider.
- Passwords are not stored in documents. Ask the project owner for access.
- Credit the source in any published work: *U.S. Census Bureau and Bureau of Transportation Statistics, 2017 Commodity Flow Survey Public Use File.*
- CFS PUF records must not be used to try to identify individual shippers.

---

## 8. Change Policy

| Change | Rule |
|---|---|
| Data values | Never changed |
| New lookup rows (structural gaps) | Allowed; documented in `data_quality_report.md` and announced to the consumer |
| New or changed columns, tables, keys | Announced to the consumer before the change; contract version increased |
| Views and audit structures | Planned for a later stage; will be added without changing existing tables |
