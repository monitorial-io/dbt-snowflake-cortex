-- Copyright 2026 Monitorial.io
-- SPDX-License-Identifier: Apache-2.0
--
-- Test: as_bool coerces various truthy/falsy representations correctly.
-- A passing test returns zero rows.

{%- set assertions = [] -%}

{%- if dbt_monitorial_snowflake_cortex.as_bool(true) is not true -%}
    {%- do assertions.append('as_bool(true) should be true') -%}
{%- endif -%}
{%- if dbt_monitorial_snowflake_cortex.as_bool(false) is not false -%}
    {%- do assertions.append('as_bool(false) should be false') -%}
{%- endif -%}
{%- if dbt_monitorial_snowflake_cortex.as_bool('true') is not true -%}
    {%- do assertions.append("as_bool('true') should be true") -%}
{%- endif -%}
{%- if dbt_monitorial_snowflake_cortex.as_bool('True') is not true -%}
    {%- do assertions.append("as_bool('True') should be true") -%}
{%- endif -%}
{%- if dbt_monitorial_snowflake_cortex.as_bool('false') is not false -%}
    {%- do assertions.append("as_bool('false') should be false") -%}
{%- endif -%}
{%- if dbt_monitorial_snowflake_cortex.as_bool('False') is not false -%}
    {%- do assertions.append("as_bool('False') should be false") -%}
{%- endif -%}
{%- if dbt_monitorial_snowflake_cortex.as_bool('') is not false -%}
    {%- do assertions.append("as_bool('') should be false") -%}
{%- endif -%}
{%- if dbt_monitorial_snowflake_cortex.as_bool(none) is not false -%}
    {%- do assertions.append('as_bool(none) should default to false') -%}
{%- endif -%}
{%- if dbt_monitorial_snowflake_cortex.as_bool(none, true) is not true -%}
    {%- do assertions.append('as_bool(none, default=true) should return the provided default') -%}
{%- endif -%}

{%- if assertions | length > 0 -%}
    {{ exceptions.raise_compiler_error('test_as_bool FAILED: ' ~ assertions | join(', ')) }}
{%- endif %}
select 1 where 1 = 0
