# DeliveryOps – ER Diagram

The diagram was created with **MySQL Workbench** (Database > Reverse Engineer) from the `deliveryops` database.

- Image: [`../deliveryops_erd.png`](../deliveryops_erd.png)
- Tables: 10 · Foreign keys: 12
- `shipmt` is the central (fact) table. All other tables are lookup tables.

![DeliveryOps ER diagram](../deliveryops_erd.png)

## Text Version (Mermaid)

GitHub and many Markdown viewers draw this block as a diagram.

```mermaid
erDiagram
    state_fips      ||--o{ shipmt        : "ORIG_STATE"
    state_fips      ||--o{ shipmt        : "DEST_STATE"
    cfs_area        ||--o{ shipmt        : "ORIG_CFS_AREA"
    cfs_area        ||--o{ shipmt        : "DEST_CFS_AREA"
    sector_naic     ||--o{ shipmt        : "NAICS"
    product_sctg    ||--o{ shipmt        : "SCTG"
    mode            ||--o{ shipmt        : "MODE"
    export_country  ||--o{ shipmt        : "EXPORT_CNTRY"
    hazmat          ||--o{ shipmt        : "HAZMAT"
    ma_type         ||--o{ cfs_area      : "MA_TYPE"
    mode            ||--o| mode_collapse : "MODE_CODE"
    mode            ||--o{ mode_collapse : "LESS_CODE"

    shipmt {
        char7 SHIPMT_ID PK
        char2 ORIG_STATE FK
        char5 ORIG_MA
        char8 ORIG_CFS_AREA FK
        char2 DEST_STATE FK
        char5 DEST_MA
        char8 DEST_CFS_AREA FK
        char6 NAICS FK
        char2 QUARTER
        char5 SCTG FK
        char3 MODE FK
        bigint SHIPMT_VALUE
        bigint SHIPMT_WGHT
        int SHIPMT_DIST_GC
        int SHIPMT_DIST_ROUTED
        char1 TEMP_CNTL_YN
        char1 EXPORT_YN
        char1 EXPORT_CNTRY FK
        char1 HAZMAT FK
        decimal WGT_FACTOR
    }
    cfs_area {
        char8 CFS_AREA_CODE PK
        char5 MA_CODE
        char2 STATE_CODE
        char1 MA_TYPE FK
        varchar100 DESCRIPTION
    }
    ma_type {
        char1 MA_TYPE_CODE PK
        varchar100 DESCRIPTION
    }
    state_fips {
        char2 STATE_CODE PK
        varchar100 STATE_NAME
        char2 STATE_ABBR
    }
    sector_naic {
        char6 NAIC_CODE PK
        varchar255 DESCRIPTION
    }
    product_sctg {
        char5 SCTG_CODE PK
        varchar255 Description
        varchar10 SCTG_Group
    }
    mode {
        char3 MODE_CODE PK
        varchar100 DESCRIPTION
    }
    mode_collapse {
        char3 MODE_CODE PK, FK
        char3 LESS_CODE FK
    }
    hazmat {
        char1 HAZMAT_CODE PK
        varchar50 DESCRIPTION
    }
    export_country {
        char1 EXPORT_CODE PK
        varchar50 DESCRIPTION
    }
```

## Relationships

| Parent (one) | Child (many) | Child column(s) | Meaning |
|---|---|---|---|
| `state_fips` | `shipmt` | `ORIG_STATE`, `DEST_STATE` | Origin and destination state |
| `cfs_area` | `shipmt` | `ORIG_CFS_AREA`, `DEST_CFS_AREA` | Origin and destination area |
| `sector_naic` | `shipmt` | `NAICS` | Industry of the shipper |
| `product_sctg` | `shipmt` | `SCTG` | Commodity shipped |
| `mode` | `shipmt` | `MODE` | Transportation mode |
| `export_country` | `shipmt` | `EXPORT_CNTRY` | Export destination |
| `hazmat` | `shipmt` | `HAZMAT` | Hazardous material status |
| `ma_type` | `cfs_area` | `MA_TYPE` | Area type (MSA, CSA, rest of state) |
| `mode` | `mode_collapse` | `MODE_CODE` (one-to-one), `LESS_CODE` | Mode and its parent mode |

`state_fips` and `cfs_area` are each linked to `shipmt` twice (origin and destination). In queries, join them twice with different aliases:

```sql
SELECT o.STATE_NAME AS origin, d.STATE_NAME AS destination, COUNT(*) AS shipments
FROM shipmt s
JOIN state_fips o ON o.STATE_CODE = s.ORIG_STATE
JOIN state_fips d ON d.STATE_CODE = s.DEST_STATE
GROUP BY o.STATE_NAME, d.STATE_NAME;
```

There is no relationship between `cfs_area.STATE_CODE` and `state_fips` (see the known issue `NN-00000` in `database_validation_report.md`).
