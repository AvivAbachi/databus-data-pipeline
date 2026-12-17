with rides as (
    select
        siri_ride_id,
        any_value(siri_route_id) as siri_route_id,
        any_value(journey_ref) as journey_ref,
        any_value(scheduled_start_time) as scheduled_start_time,
        any_value(vehicle_ref) as vehicle_ref,
        min(date) as partition_date
    from {{ ref('stg_siri_vehicle_location') }}
    group by siri_ride_id
)

select
    rides.siri_ride_id as id,
    rides.siri_route_id,
    rides.journey_ref,
    rides.scheduled_start_time,
    rides.vehicle_ref,
    durations.first_vehicle_location_id,
    durations.last_vehicle_location_id,
    durations.duration_minutes,
    cast(null as varchar) as journey_gtfs_ride_id,
    cast(null as varchar) as route_gtfs_ride_id,
    cast(null as varchar) as scheduled_time_gtfs_ride_id,
    matches.gtfs_ride_id,
    rides.partition_date as __partition_date
from rides
left join {{ ref('siri_ride_durations') }} as durations
    on durations.siri_ride_id = rides.siri_ride_id
left join {{ ref('siri_ride_gtfs_ride') }} as matches
    on matches.siri_ride_id = rides.siri_ride_id
