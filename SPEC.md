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

## Production alignment

Entity names and semantics follow [`hasadna/open-bus-stride-db`](https://github.com/hasadna/open-bus-stride-db), with [`hasadna/open-bus-stride-clickhouse`](https://github.com/hasadna/open-bus-stride-clickhouse) as the query/dbt reference. Do not rename production entities or restructure columns without checking the production dbt project first.

dbt owns derived entities, casts, deterministic ids, aliases, rides, stops, durations, and GTFS matches. The current SIRI payload has no `distance_from_journey_start`, so that legacy field cannot be populated. Operational metadata tables are outside the analytical model.

## Idempotency

Existing daily partitions are skipped by default. A failed run uploads nothing because each daily file is built in a temporary location before upload. dbt rebuilds derived outputs from all loaded base files, writing daily partition files keyed by the source archive date.

## Non-goals

- Direct ingestion from MOT APIs.
- Raw-data archiving in the output bucket.
- A public API, routing, or journey planning.
- Storing personally identifiable information.
