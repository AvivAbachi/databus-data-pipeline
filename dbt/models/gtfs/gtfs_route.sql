with active_routes as (
    select distinct date, route_id
    from {{ ref('int_gtfs_active_trips') }}
)

select
    cast(routes.date as varchar) || ':' || cast(routes.route_id as varchar) as id,
    routes.date,
    routes.route_id as line_ref,
    routes.agency_id as operator_ref,
    routes.route_short_name,
    routes.route_long_name,
    case
        when len(string_split(routes.route_desc, '-')) = 3
            then split_part(routes.route_desc, '-', 1)
    end as route_mkt,
    case
        when len(string_split(routes.route_desc, '-')) = 3
            then split_part(routes.route_desc, '-', 2)
    end as route_direction,
    case
        when len(string_split(routes.route_desc, '-')) = 3
            then split_part(routes.route_desc, '-', 3)
    end as route_alternative,
    agencies.agency_name,
    cast(routes.route_type as varchar) as route_type,
    routes.date as __partition_date
from {{ ref('stg_gtfs_routes') }} as routes
inner join active_routes
    on active_routes.date = routes.date
    and active_routes.route_id = routes.route_id
left join {{ ref('stg_gtfs_agency') }} as agencies
    on agencies.date = routes.date
    and agencies.agency_id = routes.agency_id
