with grouped as (
    select
        siri_ride_id,
        arg_min(id, (recorded_at_time, id)) as first_vehicle_location_id,
        arg_max(id, (recorded_at_time, id)) as last_vehicle_location_id,
        min(recorded_at_time) as first_recorded_at_time,
        max(recorded_at_time) as last_recorded_at_time,
        min(date) as partition_date
    from {{ ref('stg_siri_vehicle_location') }}
    group by siri_ride_id
)

select
    siri_ride_id,
    first_vehicle_location_id,
    last_vehicle_location_id,
    first_recorded_at_time,
    last_recorded_at_time,
    if(
        first_recorded_at_time < last_recorded_at_time
        and last_recorded_at_time < now() - interval 6 hour,
        cast(round(date_diff('second', first_recorded_at_time, last_recorded_at_time) / 60.0) as integer),
        null
    ) as duration_minutes,
    now() as calculated_at,
    partition_date as __partition_date
from grouped
