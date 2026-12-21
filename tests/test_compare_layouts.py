import json

import duckdb
import pytest

from compare_layouts import compare, verify


@pytest.mark.parametrize("dataset", ["siri", "gtfs"])
def test_layouts(tmp_path, dataset):
    source = tmp_path / "day.parquet"
    output = tmp_path / "results"
    with duckdb.connect() as db:
        db.execute(
            """COPY (
            SELECT i AS id, i AS stop_sequence, i%2 AS gtfs_ride_id, i AS gtfs_stop_id,
                   'op' AS operator_ref, 'line' AS line_ref, 'day' AS data_frame_ref,
                   i%2 AS dated_vehicle_journey_ref,
                   timestamptz '2025-01-01 23:58:00+00' + i * interval 1 minute AS recorded_at_time,
                   recorded_at_time AS arrival_time
            FROM range(12) t(i)
        ) TO ? (FORMAT PARQUET, COMPRESSION ZSTD)""",
            [str(source)],
        )
    before = source.read_bytes()
    compare(dataset, source, output)
    assert before == source.read_bytes()
    layouts = json.loads((output / "report.json").read_text())["layouts"]
    for layout in layouts.values():
        assert layout["profiles"]["ride"]["output_rows"] == 6
        if dataset == "siri":
            assert layout["profiles"]["two_rides"]["output_rows"] == 12
            assert layout["profiles"]["ride_window"]["output_rows"] == 5
        assert layout["profiles"]["window"]["output_rows"] == 10
    path = output / ("hour.parquet" if dataset == "siri" else "ride.parquet")
    ids = duckdb.execute("SELECT id FROM read_parquet(?)", [str(path)]).fetchall()
    assert [i for (i,) in ids] == (
        [0, 1, 2, 4, 6, 8, 10, 3, 5, 7, 9, 11]
        if dataset == "siri"
        else [0, 2, 4, 6, 8, 10, 1, 3, 5, 7, 9, 11]
    )
    with pytest.raises(FileExistsError):
        compare(dataset, source, output)


def test_duplicate_parity():
    with duckdb.connect() as db:
        db.execute("CREATE VIEW original AS VALUES (1), (1), (2)")
        db.execute("CREATE VIEW daily AS VALUES (1), (2), (2)")
        with pytest.raises(ValueError, match="Rows changed"):
            verify(db)
