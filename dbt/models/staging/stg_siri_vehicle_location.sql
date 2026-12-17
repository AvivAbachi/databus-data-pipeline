{{ config(materialized='view') }}

select
    cast(
        regexp_extract(filename, '/([0-9]{4})/([0-9]{2})/([0-9]{2})[.]parquet$', 1)
        || '-' || regexp_extract(filename, '/([0-9]{4})/([0-9]{2})/([0-9]{2})[.]parquet$', 2)
        || '-' || regexp_extract(filename, '/([0-9]{4})/([0-9]{2})/([0-9]{2})[.]parquet$', 3)
        as date
    ) as date,
    siri_snapshot_id,
    recorded_at_time,
    line_ref,
    data_frame_ref,
    dated_vehicle_journey_ref,
    operator_ref,
    origin_aimed_departure_time,
    vehicle_location_longitude,
    vehicle_location_latitude,
    bearing,
    velocity,
    vehicle_ref,
    stop_point_ref,
    stop_order,
    distance_from_stop,
    data_frame_ref || '-' || dated_vehicle_journey_ref as journey_ref,
    line_ref || ';' || operator_ref as siri_route_id,
    origin_aimed_departure_time as scheduled_start_time,
    line_ref || ';' || operator_ref || ';' || data_frame_ref || '-' || dated_vehicle_journey_ref as siri_ride_id,
    stop_point_ref as stop_code,
    stop_point_ref as siri_stop_id,
    line_ref || ';' || operator_ref || ';' || data_frame_ref || '-' || dated_vehicle_journey_ref || ';' || stop_point_ref || ';' || stop_order as siri_ride_stop_id,
    replace(strftime(recorded_at_time at time zone 'UTC', '%Y-%m-%d %H:%M:%S'), ' ', ';')
        || ';' || line_ref
        || ';' || operator_ref
        || ';' || data_frame_ref || '-' || dated_vehicle_journey_ref
        || ';' || vehicle_ref as id
from read_parquet('{{ base_parquet("siri_vehicle_location") }}', filename=true)
