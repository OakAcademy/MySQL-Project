# DeliveryOps – AI Prompts and Responses

This document records the prompts we gave to AI in the DeliveryOps project, what AI returned, and what we did with the result.

**Rule:** AI drafts, we decide. Every link, license, count and script that came from AI was checked before use.

| # | Step | Prompt | What we used from the response |
|---:|---|---|---|
| 1 | Data research | Plain request → AI writes the research prompt | A structured prompt (section 1.2) |
| 2 | Data research | The research prompt | Candidate datasets; CFS 2017 PUF selected |
| 3 | Loading | LOAD DATA prompt (written by AI) | One LOAD DATA statement per table, with checks |
| 4 | Validation | Validation-script prompt for CFS_AREA and SHIPMT | Check queries, orphan finding, the CFS_AREA fix |
| 5 | Local vs server | PowerShell validation prompt | `Database_Migration_Validation.ps1` and `Run_DeliveryOps.ps1` |

---

## 1. From the Request to a Research Prompt

### 1.1 Our prompt (written by us, in plain language)

<mark style="background:#ffff00">Yellow</mark> = what we need from the data (the request). <mark style="background:#00ff00">Green</mark> = how AI must answer (links, checks) and the task: turn the request into a prompt.

> <mark style="background:#ffff00">I am looking for datasets suitable for import into MySQL and use within Databricks.</mark>
>
> <mark style="background:#ffff00">These must be:</mark>
>
> - <mark style="background:#ffff00">data of a logistical nature suitable for commercial use</mark>
> - <mark style="background:#ffff00">real-world data compiled from one or more sources</mark>
> - <mark style="background:#ffff00">and must contain a total of more than 250,000 records</mark>
>
> <mark style="background:#ffff00">The data must be in a format suitable for import into MySQL (such as CSV or Excel); formats like JSON are not acceptable.</mark>
>
> <mark style="background:#ffff00">Preferred license types are CC0 and CC BY.</mark>
>
> <mark style="background:#ffff00">The dataset must include shipment IDs, pickup locations, and delivery locations; the inclusion of date or time-related information is also highly desirable.</mark>
>
> <mark style="background:#ffff00">Please focus your search on sources such as public institutions, municipalities, and statistical offices.</mark>
>
> <mark style="background:#ffff00">When listing the datasets, provide detailed information regarding the license type, number of records, the real-world origin of the data, the subject scope (logistics), and the specific fields contained within the data tables.</mark>
>
> <mark style="background:#00ff00">Do not direct me to general introductory or catalog pages; instead, provide the link to the official website where the dataset is published, a direct download link, and the relevant data dictionary. Please verify the licenses and ensure that all links provided are functional. Transform this request into an AI prompt designed to yield the best, most targeted results with minimal errors.</mark>

The last sentence is the key: we did not ask AI to search yet. We asked it to **write a better prompt** from our request.

### 1.2 AI's response: the research prompt

```text
ROLE
You are a data-sourcing researcher specializing in open government data.
Your job is to find real, downloadable logistics datasets and verify every
claim you make about them by checking the official source pages directly.
Accuracy matters more than the number of results.

GOAL
Find datasets that I can import into MySQL and then use in Databricks for
teaching and analysis.

HARD REQUIREMENTS (a dataset must meet ALL of these)
1. Subject: logistics / freight. This means shipments of goods, such as
   freight, cargo, parcel, postal, or courier movements. Passenger trips
   (taxi, ride-hailing, bike share, public transit) do NOT count as
   shipments and must be excluded.
2. Real-world data: collected from actual operations, surveys, or
   administrative records by one or more real sources. No synthetic,
   simulated, or generated data. No Kaggle-style re-uploads unless you
   also give the original official publisher.
3. Size: more than 250,000 records in total. Records may be spread across
   several files or tables of the same dataset.
4. Format: CSV, TSV, TXT (delimited), or Excel (XLS/XLSX). JSON, XML,
   GeoJSON, Parquet-only, API-only, and SAS/SPSS/Stata-only files are NOT
   acceptable. Note: one Excel sheet holds at most 1,048,576 rows, so for
   larger tables prefer CSV.
5. License: allows commercial use. Preferred: CC0 or CC BY (any version).
   Also acceptable if clearly stated: public domain (e.g., U.S. federal
   government works), Open Government Licence, or Open Data Commons
   PDDL/ODC-BY. Exclude anything with NC (non-commercial), ND, share-alike-
   only terms you cannot confirm, registration-gated access with
   restrictive terms of use, or no stated license.
6. Required fields: a shipment identifier (shipment ID, consignment
   number, waybill/record ID that identifies one shipment), a pickup /
   origin location, and a delivery / destination location. Date or time
   fields (shipment date, pickup time, delivery time, quarter, etc.) are
   strongly preferred.

SOURCE PRIORITY
Search primarily on official publishers: national statistical offices,
transport ministries and agencies, customs authorities, port and airport
authorities, postal operators owned by the state, municipalities and city
open-data portals, and intergovernmental bodies (e.g., Eurostat, OECD, UN,
World Bank). Look in multiple countries and languages, not only
English-language portals. Example of the type of source to check (verify
it yourself; do not assume it qualifies): U.S. Bureau of Transportation
Statistics / Census Bureau Commodity Flow Survey Public Use File.

VERIFICATION RULES (mandatory)
- Open every link you report and confirm it works. Report the date you
  checked it.
- Do NOT give general catalog, search, or "about our data" pages. For each
  dataset, give:
  (a) the official dataset page where the publisher hosts it,
  (b) a direct download link to the data file itself,
  (c) a link to the data dictionary / codebook / field documentation.
  If one of these does not exist, write "NOT AVAILABLE" and do not
  substitute another link.
- License: link to the page where the license is stated for THIS dataset
  (not a portal-wide default unless the dataset page says it applies), and
  quote the license wording in 15 words or fewer.
- Record count: give the exact or official figure and say where it comes
  from (publisher's metadata, documentation, or file row count). If you
  could not confirm it, write "UNVERIFIED: estimated ~N" and explain.
- Field list: copy the actual column names from the data dictionary or
  file header. Do not invent or rename fields.
- If you are unsure about any fact, mark it "UNVERIFIED" rather than
  guessing. Never fabricate URLs, counts, or licenses.

OUTPUT FORMAT
For each qualifying dataset, give one block:

[Dataset name]
- Publisher (organization and country):
- Official dataset page: [link]
- Direct download link(s): [link] — file format, file size if shown
- Data dictionary: [link]
- License: [name + version] — license page: [link] — quote: "..."
- Commercial use allowed: Yes / No / Unclear (explain)
- Number of records: [figure] — source of figure:
- Real-world origin: how the data was collected (survey, customs
  declarations, administrative records, sensor/AVL, etc.) and time period
  covered
- Logistics scope: what is being shipped, transport modes, geographic
  coverage
- Fields:
  - Shipment ID field: [column name]
  - Pickup/origin field(s): [column names + level of detail, e.g., ZIP,
    city, region, coordinates]
  - Delivery/destination field(s): [column names + level of detail]
  - Date/time field(s): [column names, or "none"]
  - Other notable fields: [column names]
- MySQL/Databricks notes: delimiter, encoding, header row, number of
  files/tables, any join keys between tables
- Links checked on: [date]

Then add:
1. A summary table comparing all qualifying datasets (name, publisher,
   license, records, has date/time Y/N, format).
2. A separate section "Near misses" listing up to 5 datasets that fail
   exactly ONE requirement, stating which one (e.g., "no shipment ID —
   aggregated flows only", "JSON only", "CC BY-NC").

Aim for 5–10 fully qualifying datasets. If you find fewer, report only
what truly qualifies and say so plainly. Do not pad the list.
```

### 1.3 What AI added that our request did not have

| Our request said | The AI prompt made it |
|---|---|
| "logistical nature" | Freight, cargo, parcel, postal or courier; **passenger trips excluded** |
| "real-world data" | Operations, surveys or administrative records; **no synthetic data, no Kaggle re-uploads without the original publisher** |
| "CSV or Excel, not JSON" | Full allowed / not allowed list, and the **Excel row limit of 1,048,576** |
| "CC0 and CC BY preferred" | Also public domain, OGL, PDDL, ODC-BY; **NC, ND and no license excluded** |
| "verify licenses and links" | Mandatory rules: link check date, license quote, source of the record count, **UNVERIFIED** instead of guessing |
| "provide detailed information" | A fixed output block per dataset, a summary table and a **Near misses** section |

**Lesson:** a prompt written by AI from our request is more detailed and structured: it closes gaps, adds verification rules and fixes the output format. We still read it before we used it.

---

## 2. Data Research with the AI Prompt

### 2.1 Prompt

The research prompt in section 1.2, unchanged.

### 2.2 AI's response (summary)

**Qualifying datasets**

| Dataset | Publisher | License | Records | Date/time | Format |
|---|---|---|---:|---|---|
| CFS 2017 PUF | Census / BTS (USA) | Public domain (CC0 in Census catalog) | 5,978,523 | Yes (quarter) | CSV in ZIP |
| CFS 2012 PUF | Census / BTS (USA) | Public domain | 4,547,661 | Yes (quarter) | CSV in ZIP |
| CFS 2022 PUMS | Census / BTS (USA) | Public domain (UNVERIFIED for this file) | UNVERIFIED | Not confirmed | CSV in ZIP |

**Near misses**

| Dataset | Fails on |
|---|---|
| STB Public Use Waybill Sample (USA, rail) | Format: fixed-width records, not delimited text |
| ANTT SIADE "Produção Origem Destino" (Brazil, rail) | Shipment ID: monthly totals, not shipments |
| Freight Analysis Framework FAF6 (USA) | Shipment ID: aggregated origin–destination flows |
| Canadian Freight Analysis Framework | Shipment ID: aggregated tonnage and value |

AI returned fewer than 5 qualifying datasets and said so, as the prompt asked ("Do not pad the list").

### 2.3 What we did with it

- Opened every link on the publisher's page and checked the license, the record count and the data dictionary (checked on 2026-10-15).
- Kept **UNVERIFIED** items as unverified (CFS 2022) and did not choose them.
- **Decision: CFS 2017 PUF**: public domain, 5,978,523 shipments, CSV with a header row, shipment ID, origin and destination.

Full results: `dataset_research.md`.

---

## 3. LOAD DATA Prompt

### 3.1 AI's prompt for loading the data

This prompt was **written by AI** from our request, in the same way as the research prompt in section 1. We read it, then gave it to AI to get the LOAD DATA statements.

> I will use Commodity Flow Survey 2017 – Public Use File (CFS 2017 PUF). Examine the available dataset files, data documentation, and tables in the MySQL database, and create a separate LOAD DATA INFILE or, where appropriate, LOAD DATA LOCAL INFILE SQL statement for each table.
>
> - Create a separate SQL statement for each table.
> - Use the actual CSV filenames, column order, and file contents.
> - Check the existing table structures, column names, data types, primary keys, and foreign keys.
> - Add a column named DESCRIPTION to each table to store the descriptions provided in the documentation. Choose an appropriate data type and length, such as VARCHAR or TEXT.
> - Populate the DESCRIPTION field with descriptions specified in the documentation that explain the meaning of the relevant table or record. Do not invent descriptions. Clearly identify any information that is not documented.
> - If descriptions apply at the table level, use a description of the table; if they apply at the row level, use the description corresponding to each record. Do not confuse these two cases.
> - If the CSV file does not contain a DESCRIPTION field, specify how this column should be populated during data loading. If the required descriptions are available in a separate document or reference file, match them to the correct records.
> - If the CSV file contains a header row, use IGNORE 1 LINES.
> - Determine the field delimiter, text enclosure character, and line-ending characters based on the actual file structure.
> - Handle empty fields, NULL values, date formats, and codes with leading zeros correctly.
> - Before making any changes to existing table structures, explicitly show the required modifications. If a DESCRIPTION column already exists, do not add it again.
> - Specify the requirements for file paths, MySQL permissions, and LOCAL INFILE settings.
> - Identify which CSV file is loaded into which MySQL table for each statement.
> - After loading, provide validation queries to check record counts, the completeness of the description fields, and any potential errors.
> - Do not use Python or MySQL Workbench.
> - Do not assume any information that cannot be verified from the files, tables, or documentation. Clearly identify missing information and ask me for it when necessary.
>
> Organize the output by table and include the following for each table: required table structure modifications, population of the description field, a separate LOAD DATA statement, and post-load validation queries.

### 3.2 What we used from the response

The response to this prompt was not saved as text. These are the statements we ran, built from it:

- **One LOAD DATA statement per table**, reading from the `secure_file_priv` folder (`C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/`), with `IGNORE 1 LINES` for the header row.
- **DESCRIPTION columns** in the lookup tables, filled from the data dictionary.
- **Codes stored as text** (`CHAR`), so leading zeros stay (`01`, not `1`).
- **Post-load checks** after each load: row count, missing values, duplicates.

Example (main table):

```sql
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/CFS 2017 PUF CSV.csv'
INTO TABLE shipmt
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(SHIPMT_ID, ORIG_STATE, ORIG_MA, ORIG_CFS_AREA, DEST_STATE, DEST_MA, DEST_CFS_AREA,
 NAICS, QUARTER, SCTG, MODE, SHIPMT_VALUE, SHIPMT_WGHT, SHIPMT_DIST_GC,
 SHIPMT_DIST_ROUTED, TEMP_CNTL_YN, EXPORT_YN, EXPORT_CNTRY, HAZMAT, WGT_FACTOR);
```

### 3.3 What we still had to check ourselves

| Problem | Fix |
|---|---|
| `QUARTER` was `CHAR(1)` (the dictionary says 1–4), but the file has `01`–`04` | Table created again with `CHAR(2)` |
| `sector_naic.csv` has Unix line endings | `LINES TERMINATED BY '\n'` instead of `'\r\n'` |

All statements: `../SQL Scripts/01_deliveryops_build_step_by_step.sql`.

---

## 4. Validation Script Prompt (CFS_AREA and SHIPMT)

### 4.1 Our prompt

> NOW write data validation check control script prompt. In this prompt, also include checks to compare the columns corresponding to the `shipmt` table and identify any orphaned records.

Again we asked AI first for a **prompt**, not for the script.

### 4.2 AI's response: the validation prompt (beginning)

> Here's the prompt for the `cfs_area` data validation script. It includes the orphan checks against `shipmt` in both directions.

```text
ROLE
You are a MySQL 8.0 data quality engineer. Write a read-only data
validation script for a lookup table and its link to a fact table.
Base every rule on the facts below. Do not invent rules or values.

CONTEXT
- Database: deliveryops
- Lookup table: cfs_area (134 rows, loaded unchanged from cfs_area.csv)
- Fact table: shipmt (5,978,523 shipment rows)
- Data dictionary: cfs-2017-puf-users-guide-app-a-aug2020.xlsx,
  tab "App A1" (2017 CFS Areas)
- Neither table has a primary key or foreign key, so duplicates and
  orphaned records are possible.

CFS_AREA STRUCTURE
MA_CODE        CHAR(5)    Metro area code (ORIG_MA, DEST_MA)
...
```

*(The rest of this prompt is not kept in our files.)*

### 4.3 What the generated script found

**Missing values in CFS_AREA**

```sql
SELECT SUM(MA_CODE       IS NULL OR MA_CODE       = '') AS missing_ma_code,
       SUM(STATE_CODE    IS NULL OR STATE_CODE    = '') AS missing_state_code,
       SUM(CFS_AREA_CODE IS NULL OR CFS_AREA_CODE = '') AS missing_cfs_area_code,
       SUM(MA_TYPE       IS NULL OR MA_TYPE       = '') AS missing_ma_type,
       SUM(DESCRIPTION   IS NULL OR DESCRIPTION   = '') AS missing_description
FROM cfs_area;
```

| missing_ma_code | missing_state_code | missing_cfs_area_code | missing_ma_type | missing_description |
|---:|---:|---:|---:|---:|
| 0 | 0 | 0 | **2** | 0 |

The 2 rows: `00-00000` (Shipment origin suppressed completely) and `NN-00000` (Origin metro area suppressed, state (NN) still shown).

**Orphan records**

```sql
SELECT COUNT(*)
FROM SHIPMT s
LEFT JOIN CFS_AREA c ON s.DEST_CFS_AREA = c.CFS_AREA_CODE
WHERE c.CFS_AREA_CODE IS NULL;
```

| Check | Result |
|---|---:|
| Destination orphans | 0 |
| Origin orphans | 12,940 shipments |
| Shipments with origin `00-00000` | 31 (the row already exists) |

The origin orphans used 36 codes of the form `XX-00000` (for example `06-00000`, `21-00000`): origin metro area hidden, state shown.

### 4.4 AI's response: the fix script

```sql
-- 1. Update existing rows: MA_TYPE = 'R' for all MA_CODE = '00000' rows
--    (NN-00000, 00-00000 and any XX-00000 rows already inserted).
--    Source: CFS 2017 PUF User's Guide (PDF), App A1 table.
UPDATE cfs_area
SET MA_TYPE = 'R'
WHERE MA_CODE = '00000';

-- Rows updated. Expected: 2 (or 38 if the earlier insert was already run)
SELECT ROW_COUNT() AS rows_updated;

-- 2. Insert one row per suppressed-origin code used in shipmt (XX-00000, XX <> '00'),
--    with MA_TYPE = 'R'. NOT EXISTS skips rows that already exist.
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

-- Rows inserted. Expected: 36 (or 0 if they were already inserted)
```

### 4.5 What we did with it

| Step | Result |
|---|---|
| Ran the `SELECT DISTINCT` part alone first, without the INSERT | 36 codes listed; we checked them before inserting |
| `UPDATE ... WHERE MA_CODE = '00000'` | Run again in a form that filters on the primary key (`CFS_AREA_CODE IN (SELECT ... ) AS x`), which also works with Workbench Safe Updates on |
| `INSERT ... SELECT` | `36 row(s) affected  Records: 36  Duplicates: 0  Warnings: 0` |
| Orphan check again | 0, so the foreign keys could be created |

**Lesson:** AI wrote the fix, but we ran its parts one by one, read the result, and adapted the UPDATE when Workbench stopped it.

---

## 5. PowerShell Local vs Server Validation Prompt

### 5.1 Our prompt (the parts we kept)

> 9. Optional CHECKSUM TABLE with a -WithChecksum parameter (a difference should be WARN, not FAIL)
>
> Rules:
> - It must run with one line: `powershell -NoProfile -ExecutionPolicy Bypass -File "C:\DB_Control\Database_Migration_Validation.ps1"`
> - No passwords in the script; use MySQL login paths. If a login path does not exist, the script should create it and ask for the password.
> - The script must not change anything in the databases; read only.
> - Show a colored PASS/FAIL on screen for every check and an OVERALL RESULT at the end. Exit code: 0 = PASS, 1 = FAIL.
> - Write the reports to a fixed folder with no date in its name: `C:\DB_Control\Database_Migration_Validation\` (delete the previous reports on each run). Besides the CSV reports, create a summary .txt and a log file.
> - On errors, show a clear message and write it to the log.
> - Keep the settings as parameters at the top of the script.
>
> Also write me a separate launcher file, Run_Validation.ps1: it should check mysql.exe, test that the target server's port is reachable, copy the script from Downloads to `C:\DB_Control\`, run Unblock-File on it and then run it.

*(Checks 1–8 of this prompt are not kept in our files. They match the checks in the result below.)*

### 5.2 What we used from the response

- `Database_Migration_Validation.ps1`: the main validation script
- `Run_DeliveryOps.ps1`: the launcher (we used this name instead of `Run_Validation.ps1`)
- Folder `C:\DeliveryOps_Control\` instead of `C:\DB_Control\`

### 5.3 Result (run on 26 Oct 2026)

```
Step 1 OK: MySQL client found
Step 2 OK: server 10.10.1.88:3306 is reachable
Step 3: copied from Downloads

Check                     Source  Target  Differences  Status
Table list                    10      10            0  PASS
Table engine/collation        10      10            0  PASS
Row counts (total rows)  5978913 5978913            0  PASS
Column definitions            43      43            0  PASS
Index definitions             21      21            0  PASS
Foreign key definitions       12      12            0  PASS
Constraints                   22      22            0  PASS
Views                          0       0            0  PASS
Triggers                       0       0            0  PASS
Stored routines                0       0            0  PASS

OVERALL RESULT: PASS
```

How to run it: `local_vs_server_validation_guide.md`.

---

## 6. What We Learned About Prompts

| Do | Why |
|---|---|
| State the goal, the hard requirements and the output format | Results become comparable and easy to check |
| Let AI turn a plain request into a structured prompt, then read it | AI adds the rules and details we forget |
| Ask AI to mark what it could not verify (UNVERIFIED) | It keeps guesses out of the answer |
| Give real facts: table names, row counts, column types | AI then writes checks for our data, not for a general case |
| Say what must not happen: read only, no passwords, do not invent values | Limits are part of the request |
| Run AI's SQL in parts and read each result | A script that looks right can still stop or do too much |

| Do not | Why |
|---|---|
| Share passwords, IP addresses or user names unmasked | Privacy and security |
| Use a link, count or license without opening the source | AI can sound sure and still be wrong |
| Let AI make the final license or data decision | The decision and the responsibility are ours |
