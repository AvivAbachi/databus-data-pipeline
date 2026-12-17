select
    siri_route_id as id,
    line_ref,
    operator_ref,
    min(date) as __partition_date
from {{ ref('stg_siri_vehicle_location') }}
group by siri_route_id, line_ref, operator_ref
