select
    cast(stops.date as varchar) || ':' || cast(stops.stop_id as varchar) as id,
    cast(stops.date as varchar) || ':' || cast(stops.stop_code as varchar) as gtfs_stop_id,
    stops.stop_id as mot_id,
    stops.date as __partition_date
from {{ ref('stg_gtfs_stops') }} as stops
