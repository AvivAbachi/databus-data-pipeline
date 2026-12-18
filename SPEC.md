# DataBus Pipeline Specification

## Architecture

```text
Hasadna .br archive (persistent raw source)     Hasadna GTFS archive (persistent raw source)
        │  Python: fetch, flatten, dedupe               │  Python: fetch, parse
        ▼                                               ▼
S3: siri_vehicle_location/...                    S3: gtfs_*/YYYY/MM/DD.parquet
        └───────────────────┬───────────────────────────┘
                            │  dbt: aliases, rides, GTFS joins
                            ▼
              S3: <derived_model>/YYYY/MM/DD.parquet
```

## Dataset contract

- **SIRI (`siri_vehicle_location/YYYY/MM/DD.parquet`):**
  - Read from Hasadna's persistent `.br` archive at `https://open-bus-siri-requester.hasadna.org.il`.
  - **Grain:** one row per distinct observation of a monitored stop visit per archive day.
  - **Dedupe:** identical observations (all columns except `siri_snapshot_id`) collapse to the earliest snapshot. Lossy compression, reversible because the `.br` archive persists.
  - **Types:** source values remain strings except timestamps.
  - **Timestamps & date semantics:** timezone-aware UTC; archive paths and daily partitions use UTC dates, not Israeli service days. Convert to `Asia/Jerusalem` downstream for local-time analysis.
  - **Source identity:** `siri_snapshot_id` uses `YYYY/MM/DD/HH/MM`.
- **GTFS (`gtfs_*/YYYY/MM/DD.parquet`):**
  - Read from Hasadna's persistent archive at `https://open-bus-stride-public.s3.eu-west-1.amazonaws.com/gtfs_archive/`.
  - Cleaned daily Parquet base tables retaining all fields needed to derive downstream GTFS entities.
- **Derived datasets (`<derived_model>/YYYY/MM/DD.parquet`):**
  - Each file is the complete output for one UTC archive date and is built only from that date's inputs.

## Production alignment

Entity names and semantics follow [`hasadna/open-bus-stride-db`](https://github.com/hasadna/open-bus-stride-db), with [`hasadna/open-bus-stride-clickhouse`](https://github.com/hasadna/open-bus-stride-clickhouse) as the query/dbt reference. Do not rename production entities or restructure columns without checking the production dbt project first.

dbt owns derived entities, casts, deterministic ids, aliases, rides, stops, durations, and GTFS matches. The current SIRI payload has no `distance_from_journey_start`, so that legacy field cannot be populated. Operational metadata tables are outside the analytical model.

## Daily build semantics

Each UTC archive date is an independent dataset. A derived build for date `D` reads only date `D`'s base partitions, exposes only date `D` to dependent models, and writes only date `D`'s derived partitions. No build implicitly reads all stored dates. Dates can be built in any order, in parallel, or rebuilt individually, and no derived output depends on another date's inputs or outputs.

Because days are independent:

- Cross-day grouping is not performed. Rides or stop visits spanning UTC midnight are split at the date boundary; ride durations, first/last locations, and other aggregates are computed within the day only.
- SIRI-to-GTFS matching uses only GTFS data from the same archive date; references requiring another date are not resolved.
- Unique keys are scoped to a daily partition. GTFS ids include the archive date; production-shaped SIRI ids may recur across daily partitions.

## Idempotency

Existing daily partitions are skipped by default. Overwrite/full-refresh rebuilds selected dates. A failed model publishes nothing because its daily file is built in a temporary location before promotion. A retry resumes from missing partitions.

## Non-goals

- Direct ingestion from MOT APIs.
- Raw-data archiving in the output bucket.
- A public API, routing, or journey planning.
- Storing personally identifiable information.
