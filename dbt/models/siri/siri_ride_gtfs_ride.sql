with siri_rides as (
    select
        siri_ride_id,
        any_value(line_ref) as line_ref,
        any_value(operator_ref) as operator_ref,
        any_value(scheduled_start_time) as scheduled_start_time,
        min(date) as partition_date
    from {{ ref('stg_siri_vehicle_location') }}
    group by siri_ride_id
)

select
    siri_rides.siri_ride_id,
    gtfs_rides.id as gtfs_ride_id,
    now() as calculated_at,
    siri_rides.partition_date as __partition_date
from siri_rides
inner join (
    select
        rides.id,
        rides.start_time,
        routes.line_ref,
        routes.operator_ref
    from {{ ref('gtfs_ride') }} as rides
    inner join {{ ref('gtfs_route') }} as routes
        on routes.id = rides.gtfs_route_id
) as gtfs_rides
    on gtfs_rides.start_time = siri_rides.scheduled_start_time
    and cast(gtfs_rides.line_ref as varchar) = siri_rides.line_ref
    and cast(gtfs_rides.operator_ref as varchar) = siri_rides.operator_ref
