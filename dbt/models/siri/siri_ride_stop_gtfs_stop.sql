with siri_stops as (
    select
        siri_ride_stop_id,
        any_value(stop_code) as stop_code,
        any_value(scheduled_start_time) as scheduled_start_time,
        min(date) as partition_date
    from {{ ref('stg_siri_vehicle_location') }}
    group by siri_ride_stop_id
)

select
    siri_stops.siri_ride_stop_id,
    gtfs_stops.id as gtfs_stop_id,
    now() as calculated_at,
    siri_stops.partition_date as __partition_date
from siri_stops
inner join {{ ref('gtfs_stop') }} as gtfs_stops
    on gtfs_stops.date = cast(siri_stops.scheduled_start_time at time zone 'Asia/Jerusalem' as date)
    and cast(gtfs_stops.code as varchar) = siri_stops.stop_code
