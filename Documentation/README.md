# DeliveryOps – Real-World Logistics Data Source in MySQL

## Purpose

DeliveryOps is a relational MySQL data source built on real, open-licensed U.S. freight shipment data.
It was prepared for a Databricks team that needed logistics data for its trainings and data engineering work.

The request was:

- **Domain:** logistics (transport and shipments)
- **Real data:** official, documented source; no synthetic data
- **License:** suitable for commercial use
- **Volume:** at least 250,000 records
- **Delivery:** a relational MySQL database that the Databricks team reads from
- **No personal data**

Our job is not the analysis. We prepare the foundation it is built on: a structured, checked and validated MySQL data source.
The Databricks team does the analysis and transformations.

## Scope

**In scope**

- Researching and selecting a real open dataset with AI support
- Checking the license and documentation
- Loading the data into MySQL (main table and lookup tables)
- Primary keys, foreign keys and relationships between tables
- Data quality checks and database validation
- Moving the database from local to the server, and local vs server validation
- Documentation

**Out of scope**

- Data cleaning or changing data values. Rule: **we never change data values**; only structural gaps are fixed (missing lookup codes, a missing state table)
- Synthetic data generation
- Analysis, dashboards and transformations (done by the Databricks team)

## Data Source

**2017 Commodity Flow Survey (CFS) Public Use File (PUF)**
U.S. Census Bureau and Bureau of Transportation Statistics (BTS), U.S. Department of Transportation

- **Records:** 5,978,523 shipments (source: CFS 2017 PUF User's Guide)
- **License:** public domain (U.S. federal government data)
- **Origin:** a mandatory federal survey of U.S. shippers, reporting real shipments sent in 2017

See [dataset_research.md](dataset_research.md) for the research, the links and the reasons for this choice.

## Database

| Item | Value |
|---|---|
| Database | `deliveryops` |
| Server | `10.10.1.88` |
| Port | `3306` |
| MySQL version | Server 8.4.11 · built on local 8.0.46 |
| Access user | `oakacademi_dba` |
| Character set / collation | `utf8mb4` / `utf8mb4_0900_ai_ci` |
| Engine | InnoDB |

Permissions of the access user:

```sql
GRANT USAGE ON *.* TO `oakacademi_dba`@`%`;
GRANT ALL PRIVILEGES ON `deliveryops`.* TO `oakacademi_dba`@`%`;
```

Passwords are not stored in any document; ask the project owner.

## Tables

| Table | Description | Rows | Source |
|---|---|---:|---|
| `shipmt` | Main table; each row is one shipment (20 CFS variables) | 5,978,523 | CFS 2017 PUF CSV |
| `cfs_area` | Origin and destination area of a shipment | 170 | CFS documentation (134) + 36 added rows |
| `sector_naic` | Industry sector of the shipper (NAICS) | 45 | CFS documentation |
| `product_sctg` | Commodity code of the product shipped (SCTG) | 52 | CFS documentation (43) + 9 group codes |
| `mode` | Transportation mode codes | 21 | CFS documentation |
| `mode_collapse` | Parent code for each mode (MODE_CODE → LESS_CODE) | 20 | CFS documentation |
| `hazmat` | Hazardous material status codes | 3 | Designed by us from the code list |
| `ma_type` | Area type of a CFS area (CSA, MSA, rest of state) | 3 | Designed by us from the code list |
| `export_country` | Export destination country or region | 6 | Designed by us from the code list |
| `state_fips` | State FIPS code and name | 70 | U.S. Census Bureau FIPS codes (not in the CFS files) |

**Totals:** 10 tables, 43 columns, 10 primary keys, 12 foreign keys, 21 indexes.

**Relationships**

- `shipmt` → `cfs_area` (origin and destination area), `state_fips` (origin and destination state), `sector_naic`, `product_sctg`, `mode`, `hazmat`, `export_country`
- `cfs_area` → `ma_type`
- `mode_collapse` → `mode` (both columns)

ER diagram: [er_diagram.md](er_diagram.md), `../deliveryops_erd.png` and `model.pdf`.

## Structural Fixes (No Data Value Changed)

| Table | Fix | Why |
|---|---|---|
| `cfs_area` | 2 empty `MA_TYPE` values set to `R` | Rows `00-00000` and `NN-00000` are suppressed origins, not metro areas; an empty value would block the foreign key to `ma_type` |
| `cfs_area` | 36 rows added (`XX-00000`) | `shipmt` used these origin codes, but they were not in the CFS area list (orphan records) |
| `product_sctg` | 9 group codes added (`01-05` … `39-43`) | `shipmt` uses group codes when the 2-digit commodity code is suppressed |
| `state_fips` | Table added, including code `00` | The state columns of `shipmt` had no lookup table; `00` means "state suppressed" |

Known issue: `cfs_area.STATE_CODE` has no foreign key to `state_fips`, because row `NN-00000` uses state `NN`. See [database_validation_report.md](database_validation_report.md).

## Data Files

The `../Data/` folder has two sets of CSV files:

| Folder | What it is | Files |
|---|---|---|
| `First CSV/` | The **source files we loaded** into MySQL | `CFS 2017 PUF CSV.zip` (the shipment CSV), `cfs_area.csv` (134 rows, from the CFS area list), `mode.csv`, `mode_collapse.csv`, `sector_naic.csv` |
| `Last CSV/` | The **final tables of `deliveryops`**, exported as CSV and given to the Databricks team | `CFS 2017 PUF CSV (5).zip` (shipments), `cfs_area.csv` (170 rows), `export_country.csv`, `hazmat.csv`, `ma_type.csv`, `mode.csv`, `mode_collapse.csv`, `product_sctg.csv`, `sector_naic.csv`, `state_fips.csv` |

Why two sets:

- `First CSV` shows the data **as published**. Tables that were filled with `INSERT` (`hazmat`, `ma_type`, `export_country`, `product_sctg`, `state_fips`) have no file here.
- `Last CSV` shows the data **after the structural fixes**: for example `cfs_area` has the 36 added `XX-00000` rows, `product_sctg` the 9 group codes, and `state_fips` code `00`.
- `shipmt` values were never changed, so the shipment data is the same in both sets.

## Quick Start: Restore the Ready Database

The project files include a full export of the database:

| Item | Value |
|---|---|
| File | `../SQL Scripts/DeliveryOps_DUMP/deliveryops_dump.sql` |
| Size | about 665 MB (680,962 KB) |
| Created | 23 Oct 2026, with `mysqldump` from the local database |
| Content | The `deliveryops` database with all 10 tables, data, keys and indexes |

To get the database without building it step by step (cmd):

```bat
cd "C:\Program Files\MySQL\MySQL Server 8.0\bin"
mysql -u root -p < "C:\OAK\Project Files\SQL Scripts\DeliveryOps_DUMP\deliveryops_dump.sql"
```

The file creates the `deliveryops` database by itself (it was made with `--databases deliveryops`). Change the `bin` folder if your MySQL version is different. The restore of `shipmt` takes several minutes; when the prompt comes back with no message, it is done. Then run the checks in `../Validation Scripts/`.

## How to Build the Database Step by Step

1. Install **MySQL Community Server** and **MySQL Workbench** (see `setup_mysql.docx` in this folder). Do not skip the server configuration step.
2. Put the files from `../Data/First CSV/` into the folder shown by `SHOW VARIABLES LIKE 'secure_file_priv';` (unzip `CFS 2017 PUF CSV.zip` first)
3. Run `../SQL Scripts/01_deliveryops_build_step_by_step.sql`. It follows the order: create → load → check → fix → check again → add the key.
4. Run the checks in `../Validation Scripts/`:
   - `03_deliveryops_data_quality_checks.sql`: content of the tables
   - `04_deliveryops_database_validation.sql`: structure, keys and orphan records (PASS / FAIL)

## How to Move It to the Server

`../SQL Scripts/02_deliveryops_dump_restore.sql`

On the local computer (cmd):

```bat
cd "C:\Program Files\MySQL\MySQL Server 8.0\bin"
mysqldump -u root -p --single-transaction --routines --triggers --events --databases deliveryops > "C:\DeliveryOps_DUMP\deliveryops_dump.sql"
```

The dump file made this way is the one in `../SQL Scripts/DeliveryOps_DUMP/`.


Copy the file to the server (`C:\Dump\`), then on the server (cmd):

```bat
cd "C:\Program Files\MySQL\MySQL Server 8.4\bin"
mysql -u root -p < "C:\Dump\deliveryops_dump.sql"
```

Then prove that both sides are the same:

- SQL: `../Validation Scripts/05_deliveryops_local_vs_server_validation.sql` (run on local and on the server, compare)
- PowerShell: one command, colored PASS / FAIL and reports. Scripts in `../SQL Scripts/DeliveryOps_Control/`, guide in [local_vs_server_validation_guide.md](local_vs_server_validation_guide.md)

## Documentation

| File | Content |
|---|---|
| `README.md` | Project purpose, scope, tables and how to build and move the database (this file) |
| `dataset_research.md` | Data sources, links, licenses and why this dataset was chosen |
| `data_dictionary.md` | Tables, columns, data types and code values |
| `data_quality_report.md` | Quality checks and their results |
| `data_contract.md` | Field formats, allowed values, meaning rules and quality guarantees |
| `er_diagram.md` | ER diagram and relationships |
| `database_validation_report.md` | Final checks: row counts, keys, indexes, migration and known issues |
| `local_vs_server_validation_guide.md` | How to run the PowerShell scripts: local vs server validation and CSV vs database check |
| `ai_prompts_and_responses.md` / `.docx` | The prompts we gave to AI and what we used from the answers |
| `setup_mysql.docx` | MySQL Community Server and Workbench installation, screen by screen |
| `model.pdf` | ER diagram exported from MySQL Workbench (PDF) |

The `.md` files are plain text. To read them formatted, open them in VS Code and press **Ctrl + Shift + V**.

## How AI Was Used

AI was used as a working partner in every step: turning the request into a research prompt, finding the dataset and its license, writing the SQL scripts (tables, loads, checks), writing the local vs server validation scripts and drafting the documentation.

**AI drafts, we decide.** Every link, license, count and script was checked before use.

## License

The CFS 2017 PUF is U.S. federal government data in the public domain.
Please credit the source: *U.S. Census Bureau and Bureau of Transportation Statistics, 2017 Commodity Flow Survey Public Use File.*
