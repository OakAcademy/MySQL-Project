# Dataset Research

## 1. Goal

Find a real, open-licensed logistics dataset that can be imported into MySQL and used by a Databricks team.

**Requirements**

| # | Requirement |
|---|---|
| 1 | Subject: logistics / freight (shipments of goods; passenger trips excluded) |
| 2 | Real-world data from an official, documented source; no synthetic data |
| 3 | More than 250,000 records |
| 4 | Format importable into MySQL: CSV, TSV, delimited TXT or Excel (no JSON, XML, API-only or SAS-only) |
| 5 | License allows commercial use (preferred: CC0 or CC BY; public domain accepted) |
| 6 | Fields: shipment ID, origin (pickup) location, destination (delivery) location; date/time strongly preferred |
| 7 | No personal data |

## 2. Method

1. The business request was written down in plain language.
2. AI was asked to turn it into a structured research prompt (role, goal, hard requirements, source priority, verification rules, output format). The final prompt is in [Appendix A](#appendix-a-ai-data-search-prompt).
3. AI searched official publishers (statistics offices, transport agencies, open data portals) and returned candidates with links, licenses, record counts and fields. Figures it could not confirm were marked **UNVERIFIED**.
4. Every candidate was checked by us on the publisher's page: link, license, record count, data dictionary and fields.

Links checked on: **2026-10-15**.

## 3. Qualifying Candidates

### 3.1 Commodity Flow Survey 2017 – Public Use File (CFS 2017 PUF) ✅ Selected

| Item | Detail |
|---|---|
| Publisher | U.S. Census Bureau and Bureau of Transportation Statistics (BTS), U.S. Department of Transportation — USA |
| Official dataset page | https://www.census.gov/data/datasets/2017/econ/cfs/historical-datasets.html |
| Direct download | https://www2.census.gov/programs-surveys/cfs/datasets/2017/CFS%202017%20PUF%20CSV.zip (ZIP containing CSV, 118.8 MB) |
| BTS archive copy | https://rosap.ntl.bts.gov/view/dot/56173/dot_56173_DS2.zip (CSV + dictionary + README; DOI 10.21949/1522584) |
| Data dictionary | https://www2.census.gov/programs-surveys/cfs/datasets/2017/cfs-2017-puf-users-guide-app-a-aug2020.xlsx |
| User's guide | https://www2.census.gov/programs-surveys/cfs/datasets/2017/cfs_2017_puf_users_guide.pdf |
| License | Public domain (U.S. federal government data). The BTS README states: *"These data are in the Public Domain."* — https://rosap.ntl.bts.gov/view/dot/56173/dot_56173_DS1.pdf. Census catalog entries are tagged Creative Commons CCZero. |
| Commercial use | Yes |
| Records | **5,978,523 shipments** — source: Census 2017 PUF User's Guide |
| Real-world origin | Mandatory federal survey of about 60,000 responding U.S. shippers; businesses report real shipments sent during 2017 |
| Logistics scope | Domestic freight shipments by establishments in mining, manufacturing, wholesale and selected retail and services; all modes (truck, rail, water, air, parcel, multimode) |
| Date/time | Quarter |
| Format | CSV in ZIP, comma-delimited, header row |

### 3.2 Commodity Flow Survey 2012 – Public Use Microdata File (CFS 2012 PUF)

| Item | Detail |
|---|---|
| Publisher | U.S. Census Bureau and BTS — USA |
| Official dataset page | https://www.census.gov/data/datasets/2012/econ/cfs/historical-datasets.html |
| Direct download | https://www2.census.gov/programs-surveys/cfs/datasets/2012/2012-pums-files/cfs-2012-pumf-csv.zip (ZIP containing CSV, 90.4 MB) |
| BTS archive record | https://rosap.ntl.bts.gov/view/dot/56175 |
| Data dictionary | https://www2.census.gov/programs-surveys/cfs/datasets/2012/2012-pums-files/cfs-2012-pum-file-users-guide-app-a-jun2015.xlsx |
| License | Public domain. BTS README: *"These data are in the Public Domain."* — https://rosap.ntl.bts.gov/view/dot/56175/dot_56175_DS1.pdf |
| Commercial use | Yes |
| Records | 4,547,661 shipments — source: BTS README for `bts_cfs_2012_pumf.csv` |
| Real-world origin | The same federal shipper survey, reporting real shipments made in 2012 |
| Fields | 20 variables (README). Exact column names **UNVERIFIED**; expected to match 2017 |
| Date/time | Quarter |
| Note | A natural year-over-year companion to 2017 |

### 3.3 Commodity Flow Survey 2022 – Public Use Microdata Sample (CFS 2022 PUMS)

| Item | Detail |
|---|---|
| Publisher | U.S. Census Bureau and BTS — USA (released January 2026) |
| Official dataset page | https://www.census.gov/data/datasets/2022/econ/cfs/historical-datasets.html |
| Direct download | https://www2.census.gov/programs-surveys/cfs/datasets/2022/cfs_2022_pums.zip (ZIP containing CSV, 680 MB) |
| Data dictionary | https://www2.census.gov/programs-surveys/cfs/datasets/2022/cfs_2022_pums_data_dictionary.xlsx |
| User's guide | https://www2.census.gov/programs-surveys/cfs/datasets/2022/cfs_2022_pums_users_guide.pdf |
| License | Public domain as a U.S. federal government work. **UNVERIFIED** for this file: no license statement on the page and no BTS README yet |
| Commercial use | Yes (expected for federal data) |
| Records | **UNVERIFIED** (millions likely) |
| Date/time | Not yet confirmed |

## 4. Summary

| Dataset | Publisher | License | Records | Date/time | Format |
|---|---|---|---:|---|---|
| CFS 2017 PUF | Census / BTS (USA) | Public domain (CC0 in Census catalog) | 5,978,523 | Yes (quarter) | CSV in ZIP |
| CFS 2012 PUF | Census / BTS (USA) | Public domain | 4,547,661 | Yes (quarter) | CSV in ZIP |
| CFS 2022 PUMS | Census / BTS (USA) | Public domain (UNVERIFIED for this file) | UNVERIFIED | Not confirmed | CSV in ZIP |

## 5. Near Misses

Datasets that fail exactly one requirement:

| Dataset | Link | Fails on |
|---|---|---|
| STB Public Use Waybill Sample (USA, rail, 1996–2024) | https://www.stb.gov/reports-data/waybill | **Format:** fixed-width 247-byte records, not delimited text; no license stated (very likely public domain as a federal work) |
| ANTT SIADE "Produção Origem Destino" (Brazil, rail freight, 2006–2026) | https://dados.antt.gov.br/dataset/sistema-de-acompanhamento-do-desempenho-operacional-das-concessionarias-siade | **Shipment ID:** rows are monthly totals, not shipments (CC BY, CSV) |
| Freight Analysis Framework FAF6 (USA, base year 2022) | https://www.bts.gov/faf | **Shipment ID:** aggregated origin–destination flows, partly built from the CFS |
| Canadian Freight Analysis Framework (Statistics Canada) | https://open.canada.ca/data/en/dataset/273e0c22-21b6-4065-9223-40167c56a5aa | **Shipment ID:** aggregated tonnage and value by origin and destination (Open Government Licence – Canada) |

## 6. Decision

**Selected: CFS 2017 PUF.**

| Requirement | Result |
|---|---|
| Logistics / freight | ✅ Real U.S. freight shipments, all modes |
| Real, official data | ✅ U.S. Census Bureau and BTS, documented survey method |
| > 250,000 records | ✅ 5,978,523 (about 24 times the target) |
| MySQL-friendly format | ✅ Comma-delimited CSV with header row |
| Commercial use | ✅ Public domain |
| Shipment ID, origin, destination | ✅ `SHIPMT_ID`, origin and destination state / metro / CFS area |
| Date/time | ⚠️ Quarter only |
| Personal data | ✅ None; shippers are anonymous |

**Why not the others**

- **CFS 2012:** valid, but older and smaller; kept as a possible future addition.
- **CFS 2022:** newest, but its license statement and record count could not be verified when we checked.
- **Near misses:** aggregated flows or an unsupported file format.

**Known limitations of CFS 2017**

- Locations are at state, metro and CFS-area level, not street addresses or coordinates.
- The only time field is the quarter; there are no pickup or delivery timestamps.
- Coded columns (mode, NAICS, SCTG, area, hazmat) need lookup tables; these come from the data dictionary, which made the relational model natural.

## 7. License Record

| Source | License | Where it is stated | Date checked |
|---|---|---|---|
| CFS 2017 PUF | Public domain | BTS README: https://rosap.ntl.bts.gov/view/dot/56173/dot_56173_DS1.pdf | 2026-10-15 |

Credit line: *U.S. Census Bureau and Bureau of Transportation Statistics, 2017 Commodity Flow Survey Public Use File.*

This record is not legal advice. If in doubt, ask the publisher or a lawyer.

---

## Appendix A: AI Data Search Prompt

**Original request (plain language)**

> I am looking for datasets suitable for import into MySQL and use within Databricks. These must be data of a logistical nature suitable for commercial use, real-world data compiled from one or more sources, and must contain a total of more than 250,000 records. The data must be in a format suitable for import into MySQL (such as CSV or Excel); formats like JSON are not acceptable. Preferred license types are CC0 and CC BY. The dataset must include shipment IDs, pickup locations and delivery locations; date or time information is also highly desirable. Please focus on public institutions, municipalities and statistical offices.

**Final prompt used**

**ROLE** – You are a data-sourcing researcher specializing in open government data. Your job is to find real, downloadable logistics datasets and verify every claim you make about them by checking the official source pages directly. Accuracy matters more than the number of results.

**GOAL** – Find datasets that I can import into MySQL and then use in Databricks for teaching and analysis.

**HARD REQUIREMENTS** (a dataset must meet ALL of these)

1. Subject: logistics / freight (freight, cargo, parcel, postal or courier movements). Passenger trips do NOT count and must be excluded.
2. Real-world data from actual operations, surveys or administrative records. No synthetic data. No Kaggle-style re-uploads unless the original official publisher is also given.
3. Size: more than 250,000 records in total (may be spread across several files of the same dataset).
4. Format: CSV, TSV, delimited TXT or Excel. JSON, XML, GeoJSON, Parquet-only, API-only and SAS/SPSS/Stata-only files are NOT acceptable. One Excel sheet holds at most 1,048,576 rows, so prefer CSV for larger tables.
5. License: allows commercial use. Preferred CC0 or CC BY; also acceptable if clearly stated: public domain, Open Government Licence, ODC PDDL/ODC-BY. Exclude NC, ND, unconfirmed share-alike terms, restrictive registration-gated access or no stated license.
6. Required fields: shipment identifier, pickup/origin location and delivery/destination location. Date or time fields strongly preferred.

**SOURCE PRIORITY** – National statistical offices, transport ministries and agencies, customs, port and airport authorities, state-owned postal operators, municipal open-data portals and intergovernmental bodies (Eurostat, OECD, UN, World Bank), in multiple countries and languages.

**VERIFICATION RULES** – Open every link and report the date checked. For each dataset give the official dataset page, a direct download link and the data dictionary (or "NOT AVAILABLE"). Link the license page for THIS dataset and quote it in 15 words or fewer. Give the record count with its source, or "UNVERIFIED". Copy real column names; never invent fields, URLs, counts or licenses.

**OUTPUT FORMAT** – One block per dataset (publisher, links, license, commercial use, records, origin, scope, fields, MySQL/Databricks notes, date checked), then a summary table and a "Near misses" section of up to 5 datasets failing exactly one requirement. Aim for 5–10 qualifying datasets; do not pad the list.
