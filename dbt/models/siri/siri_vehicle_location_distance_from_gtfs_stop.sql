select
    siri_ride_stop_id,
    vehicle_location_latitude,
    vehicle_location_longitude,
    min(distance_from_gtfs_stop_meters) as distance_from_gtfs_stop_meters,
    now() as calculated_at,
    min(date) as __partition_date
from {{ ref('int_siri_vehicle_location_gtfs_stop_distance') }}
group by
    siri_ride_stop_id,
    gtfs_stop_id,
    vehicle_location_latitude,
    vehicle_location_longitude
