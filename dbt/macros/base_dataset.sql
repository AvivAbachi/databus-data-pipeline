{% macro build_date() -%}
{%- set value = var('build_date', none) -%}
{%- if value is not string or modules.re.fullmatch('[0-9]{4}-[0-9]{2}-[0-9]{2}', value) is none -%}
{{ exceptions.raise_compiler_error("build_date var must be set to a UTC archive date in YYYY-MM-DD format") }}
{%- endif -%}
{%- set parsed = modules.datetime.datetime.strptime(value, '%Y-%m-%d') -%}
{{- value -}}
{%- endmacro %}

{% macro base_parquet(dataset) -%}
{%- set day = build_date() -%}
{{ env_var("DATA_ROOT", "s3://" ~ env_var("S3_BUCKET", "databus-duckdb")) }}/{{ dataset }}/{{ day.replace('-', '/') }}.parquet
{%- endmacro %}
