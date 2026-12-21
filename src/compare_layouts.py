"""Compare local daily Parquet layouts without invoking the pipeline.

Run uv run python src/compare_layouts.py siri DAY.parquet NEW_DIRECTORY
or replace siri with gtfs. Use a fresh directory for each run. Results go to
report.json alongside the candidates. The baseline is the untouched source,
so it has no write time. Write times cover local rewrites only.

Each probe uses the same example keys across layouts. Supply a trusted JSON
object of case names to SQL queries with --queries to replace the probes.
For example {"first_page": "SELECT * FROM daily ORDER BY id LIMIT 50"}.
Queries run with local DuckDB privileges. Use deterministic pagination.

Set DATABUS_SORT_PARQUET=1 on the SIRI loader or dbt build to exercise
the hour or GTFS ride layout respectively. Use isolated destinations.
The comparison script itself always builds all candidates locally.

These are native DuckDB scan profiles in one session with potentially warm
caches. Browser request counts, transfer sizes and endpoint parity still
need separate DuckDB-Wasm testing before any rollout.
"""

import argparse
import json
from pathlib import Path
from time import perf_counter

import duckdb

from parquet_layouts import RIDE, SIRI_HOUR_ORDER, TIME

ORDERS = {
    "siri": {
        "hour": SIRI_HOUR_ORDER,
        "timestamp": TIME,
        "ride": f"{RIDE}, {TIME}",
    },
    "gtfs": {
        "ride": "gtfs_ride_id, stop_sequence",
        "arrival": "arrival_time, gtfs_stop_id, gtfs_ride_id",
    },
}


def probes(db, dataset):
    if dataset == "siri":
        keys = RIDE.split(", ")
        columns = [*keys, TIME]
        cases = {
            "ride": keys,
            "ride_window": [*keys, TIME],
            "line": keys[:2],
            "window": [TIME],
            "full_day": [],
        }
    else:
        columns = ["gtfs_ride_id", "gtfs_stop_id", "arrival_time", "id"]
        cases = {
            "ride": ["gtfs_ride_id"],
            "stop": ["gtfs_stop_id"],
            "stop_window": ["gtfs_stop_id", "arrival_time"],
            "window": ["arrival_time"],
            "id": ["id"],
            "full_day": [],
        }
    present = " AND ".join(f"{key} IS NOT NULL" for key in columns)
    row = db.execute(f"SELECT {', '.join(columns)} FROM daily WHERE {present} LIMIT 1").fetchone()
    if row is None:
        raise ValueError("No complete sample row. Provide explicit cases with --queries.")
    values = dict(zip(columns, row))
    queries = {}
    for name, filters in cases.items():
        predicates = []
        params = []
        for key in filters:
            if key in (TIME, "arrival_time"):
                predicates.append(f"{key} >= ? AND {key} < ? + INTERVAL 10 MINUTE")
                params.extend([values[key]] * 2)
            else:
                predicates.append(f"{key} = ?")
                params.append(values[key])
        where = " WHERE " + " AND ".join(predicates) if predicates else ""
        queries[name] = ("SELECT * FROM daily" + where, params)
    if dataset == "siri":
        # The map pushes a list of journey IDs into the raw Parquet scan.
        prefix = " AND ".join(f"{key} = ?" for key in keys[:-1])
        journey = keys[-1]
        params = queries["ride"][1]
        other = db.execute(
            f"SELECT {journey} FROM daily WHERE {prefix} AND {journey} <> ? LIMIT 1",
            params,
        ).fetchone()
        if other:
            queries["two_rides"] = (
                f"SELECT * FROM daily WHERE {prefix} AND {journey} IN (?, ?)",
                [*params, other[0]],
            )
    return queries


def profile(db, sql, params):
    raw = db.execute("EXPLAIN (ANALYZE, FORMAT JSON) " + sql, params).fetchone()[1]
    plan = json.loads(raw)
    query = plan["query"]
    # DuckDB 2.0 wraps the query root in RESULT_COLLECTOR and EXPLAIN_ANALYZE.
    result = plan["operator"][0]["children"][0]["children"][0]
    return {
        "seconds": query["total_time"],
        "bytes_scanned": query["total_bytes_scanned"],
        "groups_scanned": query["total_row_groups_scanned"],
        "groups_total": query["total_row_groups_to_scan"],
        "output_rows": result["intermediate_rows"],
        "output_intermediate_bytes": result["intermediate_size_bytes"],
    }


def verify(db):
    if db.execute("DESCRIBE original").fetchall() != db.execute("DESCRIBE daily").fetchall():
        raise ValueError("Schema changed")
    # Compare both directions with multiplicity, independent of physical order.
    for left, right in [("original", "daily"), ("daily", "original")]:
        if db.execute(f"SELECT * FROM {left} EXCEPT ALL SELECT * FROM {right} LIMIT 1").fetchone():
            raise ValueError("Rows changed")


def compare(dataset: str, source: Path, output: Path, queries=None):
    if not source.is_file() or any(c in str(source) for c in "*?["):
        raise ValueError("Expected one local Parquet file")
    output.mkdir(parents=True, exist_ok=False)
    with duckdb.connect() as db:
        db.execute("SET TimeZone = 'UTC'")
        db.read_parquet(str(source)).create_view("original")
        db.execute("CREATE VIEW daily AS FROM original")
        cases = (
            probes(db, dataset)
            if queries is None
            else {name: (sql, []) for name, sql in queries.items()}
        )
        report = {
            "source": str(source.resolve()),
            "duckdb": duckdb.__version__,
            "cases": cases,
            "layouts": {},
        }
        for name, order in {"current": None, **ORDERS[dataset]}.items():
            path = source
            elapsed = None
            if order:
                path = output / f"{name}.parquet"
                start = perf_counter()
                db.execute(
                    f"COPY (FROM original ORDER BY {order}) TO ? (FORMAT PARQUET, COMPRESSION ZSTD)",
                    [str(path)],
                )
                elapsed = perf_counter() - start
                db.read_parquet(str(path)).create_view("daily", replace=True)
                verify(db)
            report["layouts"][name] = {
                "file_bytes": path.stat().st_size,
                "write_seconds": elapsed,
                "profiles": {key: profile(db, *case) for key, case in cases.items()},
            }
        (output / "report.json").write_text(json.dumps(report, default=str, indent=2) + "\n")
        return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("dataset", choices=ORDERS)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--queries", type=Path)
    args = parser.parse_args()
    compare(
        args.dataset,
        args.source,
        args.output,
        json.loads(args.queries.read_text()) if args.queries else None,
    )
