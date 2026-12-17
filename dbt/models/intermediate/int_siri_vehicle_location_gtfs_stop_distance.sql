{{ config(materialized='view') }}

select
    locations.date as date,
    locations.id as siri_vehicle_location_id,
    locations.siri_ride_stop_id,
    matches.gtfs_stop_id,
    locations.vehicle_location_latitude,
    locations.vehicle_location_longitude,
    cast(round(
        2 * 6371000 * asin(sqrt(
            power(sin(radians((
                gtfs_stops.lat - cast(locations.vehicle_location_latitude as double)
            ) / 2)), 2)
            + cos(radians(cast(locations.vehicle_location_latitude as double)))
            * cos(radians(gtfs_stops.lat))
            * power(sin(radians((
                gtfs_stops.lon - cast(locations.vehicle_location_longitude as double)
            ) / 2)), 2)
        ))
    ) as integer) as distance_from_gtfs_stop_meters
from {{ ref('stg_siri_vehicle_location') }} as locations
inner join {{ ref('siri_ride_stop_gtfs_stop') }} as matches
    on matches.siri_ride_stop_id = locations.siri_ride_stop_id
inner join {{ ref('gtfs_stop') }} as gtfs_stops
    on gtfs_stops.id = matches.gtfs_stop_id
where try_cast(locations.vehicle_location_latitude as double) between 30 and 34
    and try_cast(locations.vehicle_location_longitude as double) between 32 and 36
    and gtfs_stops.lat is not null
    and gtfs_stops.lon is not null
    and gtfs_stops.lat between 30 and 34
    and gtfs_stops.lon between 32 and 36
