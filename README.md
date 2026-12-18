# DataBus Data Pipeline

Public transport data from Israel's Ministry of Transport (MOT), cleaned and
published as Parquet for analysis.

The pipeline ingests SIRI stop-monitoring and GTFS data and publishes clean
Parquet to a public-read S3 bucket. dbt models build production GTFS and SIRI
entities, rides, durations, and GTFS links on top.

## Output

```text
s3://<bucket>/siri_vehicle_location/YYYY/MM/DD.parquet
s3://<bucket>/gtfs_*/YYYY/MM/DD.parquet
s3://<bucket>/<derived_model>/YYYY/MM/DD.parquet
```

- Follows the production data model in
  [`hasadna/open-bus-stride-db`](https://github.com/hasadna/open-bus-stride-db),
  with [`open-bus-stride-clickhouse`](https://github.com/hasadna/open-bus-stride-clickhouse)
  as the current query implementation.
- One row per observed monitored stop visit; identical repeated reports collapse
  to the earliest snapshot.
- Timestamps are stored as UTC with a timezone.
- Only Parquet data files are written. The archive remains the raw system of
  record; no raw copies or manifests are stored in the bucket.

## Run

```bash
uv sync
cp .env.example .env
uv run src/load_siri.py --from 2026-12-01 --to 2026-12-01
uv run src/load_gtfs.py --from 2026-12-01 --to 2026-12-01
```

Or run **Load SIRI vehicle locations**, **Load GTFS data**, or **Build dbt
models** manually from GitHub Actions. The loaders take a UTC archive date.
**Load data and build dbt models** loads SIRI and GTFS in parallel, then builds
dbt for that date. It is also scheduled nightly at 03:30 Israel time (04:30
during daylight saving) to load the previous UTC day.

Configuration lives in `.env.example`; credentials are never committed. Use
`--overwrite` to reload a day that already exists.

## Data use

Source data remains subject to Hasadna/MOT terms and attribution requirements.
The repository code is licensed under the MIT License; see `LICENSE`.
