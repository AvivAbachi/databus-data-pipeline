{{ config(materialized='view') }}

select *
from read_parquet('{{ base_parquet("gtfs_stop_times") }}')
