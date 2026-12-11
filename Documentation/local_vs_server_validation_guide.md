# DeliveryOps – PowerShell Validation Scripts

This guide explains the PowerShell scripts we used to prove that the data arrived correctly:

| Script | Question it answers |
|---|---|
| `Database_Migration_Validation.ps1` | Is the server database the same as the local database? |
| `Run_DeliveryOps.ps1` | Launcher: checks everything, then runs the script above |
| `CSV_vs_Database_Check.ps1` | Is the data in MySQL the same as in the original CSV files? |

- **Source (local):** MySQL 8.0.46 on `127.0.0.1`
- **Target (server):** MySQL 8.4.11 on `10.10.1.88:3306`
- **All scripts only read.** Nothing is written to any database.

The same local vs server checks also exist as SQL: `05_deliveryops_local_vs_server_validation.sql`. The PowerShell version runs them on both sides at once and compares the results by itself.

---

## 1. Files

Working folder on the computer that runs the checks: `C:\DeliveryOps_Control\`
In the project files the scripts are in `SQL Scripts/DeliveryOps_Control/`.

```
C:\DeliveryOps_Control\
├── Run_DeliveryOps.ps1                  launcher
├── Database_Migration_Validation.ps1    local vs server validation
├── CSV_vs_Database_Check.ps1            CSV vs database check
├── Run.txt                              the one-line start command
├── CSV_vs_Database_<date_time>.csv      report of the CSV check (one per run)
└── Database_Migration_Validation\       reports of the local vs server check
    ├── execution_log.txt
    ├── migration_validation_summary.txt
    ├── metadata_summary.csv
    ├── table_list_comparison.csv
    ├── table_properties_comparison.csv
    ├── table_row_counts.csv
    ├── column_comparison.csv
    ├── index_comparison.csv
    ├── foreign_key_comparison.csv
    ├── constraint_comparison.csv
    ├── view_comparison.csv
    ├── trigger_comparison.csv
    ├── routine_comparison.csv
    └── table_checksums.csv              only with -WithChecksum
```

---

## 2. Requirements

| Requirement | How to check |
|---|---|
| PowerShell | Built into Windows. Windows PowerShell 5.1 and PowerShell 7 both work |
| MySQL client | `C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe` exists |
| `mysql_config_editor.exe` | In the same `bin` folder (used for login paths) |
| Network access to the server | VPN connected; `Test-NetConnection 10.10.1.88 -Port 3306` → `True` |
| MySQL users | `root` on local, `oakacademi_dba` on the server |

---

## 3. Passwords: MySQL Login Paths

No password is written in any script. The scripts connect with two **MySQL login paths**:

| Login path | Host | Port | User |
|---|---|---|---|
| `local_deliveryops` | `127.0.0.1` | 3306 | `root` |
| `server_deliveryops` | `10.10.1.88` | 3306 | `oakacademi_dba` |

A login path stores the host, port, user and an **encrypted** password in the Windows user profile (`%APPDATA%\MySQL\.mylogin.cnf`). `mysql.exe --login-path=local_deliveryops` then connects without asking.

**First run:** if a login path does not exist, `Database_Migration_Validation.ps1` creates it and asks for the password **once** (root for local, oakacademi_dba for the server). Later runs read the saved login paths.

Create or check them by hand:

```powershell
cd "C:\Program Files\MySQL\MySQL Server 8.0\bin"

.\mysql_config_editor.exe set --login-path=local_deliveryops  --host=127.0.0.1  --port=3306 --user=root           --password
.\mysql_config_editor.exe set --login-path=server_deliveryops --host=10.10.1.88 --port=3306 --user=oakacademi_dba --password

.\mysql_config_editor.exe print --all                                   # list them (passwords are not shown)
.\mysql.exe --login-path=server_deliveryops -e "SELECT VERSION();"      # test: returns 8.4.11
```

---

## 4. Local vs Server Validation

### 4.1 How to run

1. Put `Run_DeliveryOps.ps1` into `C:\DeliveryOps_Control\`.
2. Put `Database_Migration_Validation.ps1` into your **Downloads** folder (or directly into `C:\DeliveryOps_Control\`).
3. Open **cmd** or **PowerShell** and run one line:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\DeliveryOps_Control\Run_DeliveryOps.ps1"
```

| Part | Meaning |
|---|---|
| `powershell` | Starts PowerShell (works from cmd too) |
| `-NoProfile` | Does not load the user's PowerShell profile; every run is clean and the same |
| `-ExecutionPolicy Bypass` | Allows this script to run for this command only; the system setting does not change |
| `-File "..."` | The script to run |

`Run.txt` keeps this line for copy and paste. Note: the copy in `Run.txt` starts with `NoProfile`; add `powershell -` in front of it before you run it.

### 4.2 What the launcher does (`Run_DeliveryOps.ps1`)

| Step | What happens | On screen |
|---|---|---|
| Settings | Paths at the top: `mysql.exe`, the folder `C:\DeliveryOps_Control`, the script in Downloads | `Downloads file : ...` / `Target script : ...` |
| 1 | Checks that `mysql.exe` exists | `Step 1 OK: MySQL client found` |
| 2 | Checks that port 3306 on `10.10.1.88` answers | `Step 2 OK: server 10.10.1.88:3306 is reachable` |
| 3 | Creates the folder, copies the script from Downloads (if it is there), runs `Unblock-File` | `Step 3: copied from Downloads`, then `Step 3 OK: script ready` |
| 4 | Runs `Database_Migration_Validation.ps1` and returns its exit code | `Step 4: running validation...` |

If the script is not in Downloads, step 3 uses the copy already in the folder (yellow message). Any failed step stops the launcher with a red message and exit code 1.

`Unblock-File`: Windows marks files downloaded from the internet as blocked. This removes the mark so PowerShell can run the file.

### 4.3 What the main script checks (`Database_Migration_Validation.ps1`)

It runs the same query on local and on the server, then compares the two result lists line by line.

| # | Check | Compared | Expected |
|---:|---|---|---:|
| 1 | Connection and version | `SELECT VERSION();` on both sides | 8.0.46 / 8.4.11 |
| 2 | Table list | table names | 10 |
| 3 | Table engine / collation | engine and collation per table | 10 |
| 4 | Row counts | exact `COUNT(*)` per table | 5,978,913 rows in total |
| 5 | Column definitions | name, position, type, null, default, key, charset, collation, extra | 43 |
| 6 | Index definitions | name, column, order, unique, index type, visible | 21 |
| 7 | Foreign key definitions | child column → parent column, update and delete rules | 12 |
| 8 | Constraints | primary keys and foreign keys | 22 |
| 9 | Views, triggers, stored routines | names and types | 0, 0, 0 |
| 10 | `CHECKSUM TABLE` (optional) | checksum per table | only with `-WithChecksum` |

Total rows: 170 + 6 + 3 + 3 + 21 + 20 + 52 + 45 + 5,978,523 + 70 = **5,978,913**.

**Status rules**

| Status | Meaning |
|---|---|
| PASS | Source and target are the same (differences = 0) |
| FAIL | Something is missing or different. In the CSV report a line is `MISSING_IN_TARGET` or `MISSING_IN_SOURCE` |
| WARN | Only for the checksum: a different checksum between MySQL 8.0 and 8.4 can come from the storage format, so it does not fail the run |

**Settings** are parameters at the top of the script (`$MysqlExe`, `$Database`, login path names, hosts, ports, users, `$BaseDir`). Change them there if your paths are different.

**With checksums** (slower; reads every row):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\DeliveryOps_Control\Database_Migration_Validation.ps1" -WithChecksum
```

### 4.4 Result of our run (26 Oct 2026)

`migration_validation_summary.txt`:

```
Source     : local_deliveryops / 127.0.0.1 (MySQL 8.0.46)
Target     : server_deliveryops / 10.10.1.88 (MySQL 8.4.11)
Duration   : 00:00:13

Checks:
  Table list                 source=10       target=10       differences=0    PASS
  Table engine/collation     source=10       target=10       differences=0    PASS
  Row counts (total rows)    source=5978913  target=5978913  differences=0    PASS
  Column definitions         source=43       target=43       differences=0    PASS
  Index definitions          source=21       target=21       differences=0    PASS
  Foreign key definitions    source=12       target=12       differences=0    PASS
  Constraints                source=22       target=22       differences=0    PASS
  Views                      source=0        target=0        differences=0    PASS
  Triggers                   source=0        target=0        differences=0    PASS
  Stored routines            source=0        target=0        differences=0    PASS

Row counts per table:
  cfs_area      170 / 170      PASS
  export_country  6 / 6        PASS
  hazmat          3 / 3        PASS
  ma_type         3 / 3        PASS
  mode           21 / 21       PASS
  mode_collapse  20 / 20       PASS
  product_sctg   52 / 52       PASS
  sector_naic    45 / 45       PASS
  shipmt    5978523 / 5978523  PASS
  state_fips     70 / 70       PASS

OVERALL RESULT: PASS
```

The report ends with this note, and it is important: **equal row counts and metadata do not prove that every value is identical.** For a data-level check use `-WithChecksum`, or the CSV check in section 5.

### 4.5 Reading the reports

| File | Content |
|---|---|
| `execution_log.txt` | Every step with date and time, and every error message |
| `migration_validation_summary.txt` | The summary above, ready to share |
| `metadata_summary.csv` | One line per check: source, target, differences, status |
| `table_row_counts.csv` | Row count of each table on both sides |
| `*_comparison.csv` | Every definition line with `InSource`, `InTarget` and `MATCH` / `MISSING_IN_TARGET` / `MISSING_IN_SOURCE` |

The folder `Database_Migration_Validation\` has **no date in its name**. Each run deletes the previous reports, so it always shows the last run.

**Exit code:** `0` = PASS, `1` = FAIL. Check it after a run with `$LASTEXITCODE`.

---

## 5. CSV vs Database Check (`CSV_vs_Database_Check.ps1`)

### 5.1 What it checks

It compares the **original CSV files** with the tables in MySQL, on **both** login paths (local and server).

**1) `shipmt`**: the script reads the 5.9-million-row CSV (with a fast C# reader inside the script) and, **for each quarter**, compares:

- number of rows
- `SUM(SHIPMT_VALUE)`, `SUM(SHIPMT_WGHT)`, `SUM(SHIPMT_DIST_GC)`, `SUM(SHIPMT_DIST_ROUTED)`, `SUM(WGT_FACTOR)`

Equal sums per quarter are much stronger proof than equal row counts: a changed or cut value would change a sum. It also reports CSV lines it had to skip (expected: 0).

**2) Lookup tables**: for every lookup table that has a `<table>.csv` file, it compares:

- number of rows
- codes only in the CSV (expected 0)
- codes only in the database (expected 0)

It shows the first 10 different codes on screen.

### 5.2 How to run

The two paths are required parameters:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\DeliveryOps_Control\CSV_vs_Database_Check.ps1" `
  -ShipmtCsv "C:\ProgramData\MySQL\MySQL Server 8.0\Uploads\CFS 2017 PUF CSV.csv" `
  -CsvDir    "C:\ProgramData\MySQL\MySQL Server 8.0\Uploads"
```

| Parameter | Required | Default | Meaning |
|---|---|---|---|
| `-ShipmtCsv` | Yes | – | Full path of the shipment CSV |
| `-CsvDir` | Yes | – | Folder with the lookup CSV files, named like the tables (`cfs_area.csv`, `mode.csv` …) |
| `-LoginPaths` | No | `local_deliveryops`, `server_deliveryops` | Databases to compare with the CSV |
| `-MysqlExe` | No | MySQL 8.0 `bin\mysql.exe` | MySQL client |
| `-Database` | No | `deliveryops` | Database name |

Reading the big CSV takes a few minutes. The report is written to `C:\DeliveryOps_Control\CSV_vs_Database_<date_time>.csv`, and the screen ends with `Checks: … PASS: … FAIL: …`.

Which CSV folder to use:

| `-CsvDir` | Result |
|---|---|
| `Data\First CSV` (the files we loaded) | Shows the expected differences below, caused by our structural fixes |
| `Data\Last CSV` (the final tables exported for Databricks) | Every lookup table has a file; row counts should match the database (for example `cfs_area` 170) |

### 5.3 Expected differences with `First CSV` (not errors)

Some lookup results **must** differ from the CSV, because of the structural fixes we made on purpose:

| Table | What you will see | Why |
|---|---|---|
| `cfs_area` | 134 rows in the CSV, 170 in the database | 36 `XX-00000` rows were added for the orphan origin codes |
| `cfs_area` | Many "codes only in csv / only in db" | The script compares the **first column**. The first column of `cfs_area.csv` is `MA_CODE`, but the first column of the table is `CFS_AREA_CODE`, so these lists compare different things. Check this table with the SQL scripts instead |
| `product_sctg`, `hazmat`, `ma_type`, `export_country`, `state_fips` | `SKIP … .csv not found` | These tables were filled with `INSERT`, not from a CSV file |

`shipmt`, `sector_naic`, `mode` and `mode_collapse` must show PASS everywhere.

---

## 6. When Something Goes Wrong

| Message / problem | Cause | Fix |
|---|---|---|
| `running scripts is disabled on this system` | Execution policy | Run with the full command, including `-ExecutionPolicy Bypass` |
| `Step 1 FAILED: mysql.exe not found` | Different MySQL folder | Change `$Mysql` (launcher) and `$MysqlExe` (scripts) at the top |
| `Step 2 FAILED: cannot reach 10.10.1.88:3306` | VPN off, firewall or server MySQL service stopped | Connect the VPN; check the MySQL service on the server |
| `Step 3 FAILED: script not found` | The script is neither in Downloads nor in the folder | Put `Database_Migration_Validation.ps1` into one of them |
| `MySQL error on login path ...: Access denied` | Wrong password saved in the login path | Create the login path again (section 3) |
| Row counts FAIL | Restore did not finish | Check that the dump file ends with `-- Dump completed`; restore again |
| Index / FK / column FAIL | Structure differs | Open the matching `*_comparison.csv`; the line marked `MISSING_IN_...` shows what differs |
| CSV check: `column not found in csv header` | Wrong file given to `-ShipmtCsv` | Give the original `CFS 2017 PUF CSV.csv` |

---

## 7. Rules the Scripts Follow

These rules were given to AI when the scripts were written, and the result was checked before use.

1. Runs with **one line**.
2. **No passwords** in the scripts; MySQL login paths only. A missing login path is created and the password is asked once.
3. **Read only**: no change in any database.
4. Colored **PASS / FAIL** for every check and an **OVERALL RESULT**. Exit code `0` = PASS, `1` = FAIL.
5. Reports in a **fixed folder with no date** in its name; previous reports are deleted on each run. CSV reports, a summary `.txt` and a log file.
6. On errors, a **clear message** on screen and in the log.
7. All settings are **parameters at the top** of the script.
8. A separate **launcher** checks `mysql.exe` and the server port, copies the script from Downloads, runs `Unblock-File` and starts it.
9. Optional `CHECKSUM TABLE` with `-WithChecksum`; a difference is **WARN**, not FAIL.

---

## 8. Order of Work

```
01 build  →  03 quality  →  04 validation (local)
          →  02 dump and restore
          →  Run_DeliveryOps.ps1        (local vs server)  →  OVERALL RESULT: PASS
          →  CSV_vs_Database_Check.ps1  (CSV vs local and server)
          →  04 validation (server)
          →  deliver to the Databricks team
```
