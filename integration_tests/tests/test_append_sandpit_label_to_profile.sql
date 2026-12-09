-- Copyright 2026 Monitorial.io
-- SPDX-License-Identifier: Apache-2.0
--
-- Test: append_sandpit_label_to_profile appends the expected label to
-- profile.display_name.
-- A passing test returns zero rows.

{%- set assertions = [] -%}

{#- sandpit database with the '_SANDPIT_' marker -#}
{%- set result_sandpit = dbt_monitorial_snowflake_cortex.append_sandpit_label_to_profile(
    '{"display_name": "My Agent", "avatar": "icon.png", "color": "blue"}',
    'MYDB_SANDPIT_JANE'
) -%}
{%- set parsed_sandpit = fromjson(result_sandpit) -%}
{%- if parsed_sandpit.get('display_name') != 'My Agent (JANE)' -%}
    {%- do assertions.append('expected display_name "My Agent (JANE)", got "' ~ parsed_sandpit.get('display_name') ~ '"') -%}
{%- endif -%}
{%- if parsed_sandpit.get('avatar') != 'icon.png' or parsed_sandpit.get('color') != 'blue' -%}
    {%- do assertions.append('other profile keys must be preserved unchanged') -%}
{%- endif -%}

{#- database with no '_SANDPIT_' marker is left unchanged - the full
   database name must not be disclosed account-wide via display_name -#}
{%- set result_no_marker = dbt_monitorial_snowflake_cortex.append_sandpit_label_to_profile(
    '{"display_name": "My Agent"}',
    'REPORTING_PROD'
) -%}
{%- if result_no_marker != '{"display_name": "My Agent"}' -%}
    {%- do assertions.append('expected profile to be returned unchanged when "_SANDPIT_" is absent from database, got "' ~ result_no_marker ~ '"') -%}
{%- endif -%}

{#- a none/falsy database is handled without raising -#}
{%- set result_none_database = dbt_monitorial_snowflake_cortex.append_sandpit_label_to_profile(
    '{"display_name": "My Agent"}',
    none
) -%}
{%- if result_none_database != '{"display_name": "My Agent"}' -%}
    {%- do assertions.append('expected profile to be returned unchanged when database is none, got "' ~ result_none_database ~ '"') -%}
{%- endif -%}

{#- falsy profile is returned unchanged, not raising -#}
{%- set result_none = dbt_monitorial_snowflake_cortex.append_sandpit_label_to_profile(none, 'MYDB_SANDPIT_JANE') -%}
{%- if result_none is not none -%}
    {%- do assertions.append('expected none profile to be returned unchanged, got "' ~ result_none ~ '"') -%}
{%- endif -%}

{#- profile with no display_name key is returned unchanged -#}
{%- set result_no_display_name = dbt_monitorial_snowflake_cortex.append_sandpit_label_to_profile(
    '{"avatar": "icon.png"}',
    'MYDB_SANDPIT_JANE'
) -%}
{%- if result_no_display_name != '{"avatar": "icon.png"}' -%}
    {%- do assertions.append('expected profile without display_name to be returned unchanged, got "' ~ result_no_display_name ~ '"') -%}
{%- endif -%}

{%- if assertions | length > 0 -%}
    {{ exceptions.raise_compiler_error('test_append_sandpit_label_to_profile FAILED: ' ~ assertions | join(', ')) }}
{%- endif %}
select 1 where 1 = 0
