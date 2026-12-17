{% materialization external_dataset, adapter="duckdb" %}

  {%- set language = model['language'] -%}
  {%- set target_relation = this.incorporate(type='view') -%}
  {%- set temp_relation = make_intermediate_relation(this.incorporate(type='table'), suffix='__dbt_tmp') -%}
  {%- set existing_relation = load_cached_relation(this) -%}
  {%- set partition_column = config.get('partition_date_column', '__partition_date') -%}

  {{ drop_relation_if_exists(temp_relation) }}
  {{ drop_relation_if_exists(existing_relation) }}

  {{ run_hooks(pre_hooks, inside_transaction=False) }}
  {{ run_hooks(pre_hooks, inside_transaction=True) }}

  {% call statement('create_table', language=language) -%}
    {{ create_table_as(False, temp_relation, compiled_code, language, table_options='') }}
  {%- endcall %}

  {%- set location = adapter.external_root() ~ '/' ~ this.identifier -%}
  {%- set dates_sql -%}
    select distinct cast("{{ partition_column }}" as date) as partition_date
    from {{ temp_relation }}
    where "{{ partition_column }}" is not null
    order by 1
  {%- endset -%}
  {%- set date_results = run_query(dates_sql) -%}

  {%- if execute -%}
    {%- set dates = date_results.columns[0].values() -%}
  {%- else -%}
    {%- set dates = [] -%}
  {%- endif -%}

  {%- for day in dates -%}
    {%- set day_index = loop.index -%}
    {%- set day_string = day.strftime('%Y-%m-%d') -%}
    {%- set file_location = location ~ '/' ~ day.strftime('%Y/%m/%d') ~ '.parquet' -%}
    {#- Local DuckDB COPY does not create missing parent directories; a zero-row
        partitioned write creates the directory without leaving files behind. -#}
    {%- if '://' not in location -%}
      {%- set ns = namespace(path='') -%}
      {%- set absolute = location.startswith('/') -%}
      {%- for part in (location ~ '/' ~ day.strftime('%Y/%m')).split('/') -%}
        {%- if part -%}
          {%- if ns.path == '' -%}
            {%- set ns.path = ('/' if absolute else '') ~ part -%}
          {%- else -%}
            {%- set ns.path = ns.path ~ '/' ~ part -%}
          {%- endif -%}
          {% call statement('mkdir_' ~ day_index ~ '_' ~ loop.index, language='sql') -%}
            copy (select 1 as x, null as k where false)
            to '{{ adapter.escape_sql_string(ns.path) }}'
            (FORMAT PARQUET, PARTITION_BY (k), OVERWRITE_OR_IGNORE 1)
          {%- endcall %}
        {%- endif -%}
      {%- endfor -%}
    {%- endif -%}
    {% call statement('write_partition_' ~ day_index, language='sql') -%}
      copy (
        select * exclude ("{{ partition_column }}")
        from {{ temp_relation }}
        where cast("{{ partition_column }}" as date) = date '{{ day_string }}'
      ) to '{{ adapter.escape_sql_string(file_location) }}'
      (FORMAT PARQUET, COMPRESSION ZSTD)
    {%- endcall %}
  {%- endfor -%}

  {% call statement('main', language='sql') -%}
    {% if dates | length > 0 -%}
      create or replace view {{ target_relation }} as (
        select * from read_parquet(
          '{{ adapter.escape_sql_string(location ~ '/*/*/*.parquet') }}'
        )
      )
    {%- else -%}
      create or replace view {{ target_relation }} as (
        select * from {{ temp_relation }} limit 0
      )
    {%- endif %}
  {%- endcall %}

  {{ run_hooks(post_hooks, inside_transaction=True) }}

  {% do adapter.commit() %}

  {{ run_hooks(post_hooks, inside_transaction=False) }}

  {% if dates | length > 0 %}
    {{ drop_relation_if_exists(temp_relation) }}
  {% endif %}

  {{ return({'relations': [target_relation]}) }}

{% endmaterialization %}
