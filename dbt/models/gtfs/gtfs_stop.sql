select
    cast(stops.date as varchar) || ':' || cast(stops.stop_code as varchar) as id,
    stops.date,
    stops.stop_code as code,
    arg_max(stops.stop_lat, stops.stop_id) as lat,
    arg_max(stops.stop_lon, stops.stop_id) as lon,
    arg_max(stops.stop_name, stops.stop_id) as name,
    arg_max(
        case
            when stops.stop_desc like '%עיר:%' and stops.stop_desc like '%רציף:%'
                then trim(split_part(split_part(stops.stop_desc, 'עיר:', 2), 'רציף:', 1))
        end,
        stops.stop_id
    ) as city,
    stops.date as __partition_date
from {{ ref('stg_gtfs_stops') }} as stops
group by stops.date, stops.stop_code
