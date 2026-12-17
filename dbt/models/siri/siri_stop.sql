select
    siri_stop_id as id,
    stop_code as code,
    min(date) as __partition_date
from {{ ref('stg_siri_vehicle_location') }}
group by siri_stop_id, stop_code
