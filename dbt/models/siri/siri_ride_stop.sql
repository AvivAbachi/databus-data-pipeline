with ride_stops as (
    select
        siri_ride_stop_id as id,
        any_value(siri_stop_id) as siri_stop_id,
        any_value(siri_ride_id) as siri_ride_id,
        try_cast(any_value(stop_order) as integer) as "order",
        min(date) as partition_date
    from {{ ref('stg_siri_vehicle_location') }}
    group by siri_ride_stop_id
),

nearest_locations as (
    select
        siri_ride_stop_id,
        arg_min(siri_vehicle_location_id, distance_from_gtfs_stop_meters)
            as nearest_siri_vehicle_location_id
    from {{ ref('int_siri_vehicle_location_gtfs_stop_distance') }}
    group by siri_ride_stop_id
)

select
    ride_stops.id,
    ride_stops.siri_stop_id,
    ride_stops.siri_ride_id,
    ride_stops."order",
    matches.gtfs_stop_id,
    nearest_locations.nearest_siri_vehicle_location_id,
    ride_stops.partition_date as __partition_date
from ride_stops
left join {{ ref('siri_ride_stop_gtfs_stop') }} as matches
    on matches.siri_ride_stop_id = ride_stops.id
left join nearest_locations
    on nearest_locations.siri_ride_stop_id = ride_stops.id
