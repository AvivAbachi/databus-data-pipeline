{% macro base_parquet(dataset) -%}
{{ env_var("DATA_ROOT", "s3://" ~ env_var("S3_BUCKET", "databus-duckdb")) }}/{{ dataset }}/*/*/*.parquet
{%- endmacro %}
