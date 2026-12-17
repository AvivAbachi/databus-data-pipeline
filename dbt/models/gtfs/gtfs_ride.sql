with aggregated as (
    select
        gtfs_ride_id,
        arg_min(id, stop_sequence) as first_gtfs_ride_stop_id,
        arg_max(id, stop_sequence) as last_gtfs_ride_stop_id,
        arg_min(departure_time, stop_sequence) as start_time,
        arg_max(arrival_time, stop_sequence) as end_time
    from {{ ref('gtfs_ride_stop') }}
    group by gtfs_ride_id
)

select
    cast(trips.date as varchar) || ':' || cast(trips.trip_id as varchar) as id,
    cast(trips.date as varchar) || ':' || cast(trips.route_id as varchar) as gtfs_route_id,
    trips.trip_id as journey_ref,
    aggregated.first_gtfs_ride_stop_id,
    aggregated.last_gtfs_ride_stop_id,
    aggregated.start_time,
    aggregated.end_time,
    trips.date as __partition_date
from {{ ref('int_gtfs_active_trips') }} as trips
left join aggregated
    on aggregated.gtfs_ride_id = cast(trips.date as varchar) || ':' || cast(trips.trip_id as varchar)
