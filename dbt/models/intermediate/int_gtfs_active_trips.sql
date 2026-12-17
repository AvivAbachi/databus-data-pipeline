{{ config(materialized='view') }}

select
    trips.date,
    trips.route_id,
    trips.service_id,
    trips.trip_id,
    trips.trip_headsign,
    trips.direction_id,
    trips.shape_id,
    trips.wheelchair_accessible
from {{ ref('stg_gtfs_trips') }} as trips
inner join {{ ref('stg_gtfs_calendar') }} as calendar
    on calendar.date = trips.date
    and calendar.service_id = trips.service_id
where calendar.start_date <= calendar.date
    and calendar.end_date >= calendar.date
    and case isodow(calendar.date)
        when 1 then calendar.monday
        when 2 then calendar.tuesday
        when 3 then calendar.wednesday
        when 4 then calendar.thursday
        when 5 then calendar.friday
        when 6 then calendar.saturday
        when 7 then calendar.sunday
    end = 1
