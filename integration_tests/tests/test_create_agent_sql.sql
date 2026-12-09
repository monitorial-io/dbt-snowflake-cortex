-- Copyright 2026 Monitorial.io
-- SPDX-License-Identifier: Apache-2.0
--
-- Test: snowflake__get_create_agent_sql produces correct DDL.
-- A passing test returns zero rows.

{%- set ddl = dbt_monitorial_snowflake_cortex.snowflake__get_create_agent_sql(
    relation='TEST_DB.TEST_SCHEMA.MY_AGENT',
    create_statement='create or replace agent',
    comment='Test agent',
    profile='default_profile',
    specification='name: my_agent\nmodel: claude-4-sonnet'
) | trim -%}

{%- set assertions = [] -%}
{%- if 'create or replace agent' not in ddl | lower -%}
    {%- do assertions.append('missing CREATE OR REPLACE AGENT') -%}
{%- endif -%}
{%- if 'TEST_DB.TEST_SCHEMA.MY_AGENT' not in ddl -%}
    {%- do assertions.append('missing relation name') -%}
{%- endif -%}
{%- if 'FROM SPECIFICATION' not in ddl -%}
    {%- do assertions.append('missing FROM SPECIFICATION') -%}
{%- endif -%}
{%- if 'name: my_agent' not in ddl -%}
    {%- do assertions.append('missing specification content') -%}
{%- endif -%}
{%- if 'copy grants' in ddl | lower -%}
    {%- do assertions.append('COPY GRANTS should not be present when copy_grants is not passed') -%}
{%- endif -%}

{%- set ddl_copy_grants = dbt_monitorial_snowflake_cortex.snowflake__get_create_agent_sql(
    relation='TEST_DB.TEST_SCHEMA.MY_AGENT',
    create_statement='create or replace agent',
    comment='Test agent',
    profile='default_profile',
    specification='name: my_agent\nmodel: claude-4-sonnet',
    copy_grants=true
) | trim -%}

{%- if 'copy grants' not in ddl_copy_grants | lower -%}
    {%- do assertions.append('missing COPY GRANTS when copy_grants=true') -%}
{%- endif -%}
{%- if not modules.re.search('PROFILE\s*=\s*\'default_profile\'\s*COPY GRANTS\s*FROM SPECIFICATION', ddl_copy_grants, modules.re.IGNORECASE) -%}
    {%- do assertions.append('COPY GRANTS should appear immediately before FROM SPECIFICATION, after COMMENT and PROFILE') -%}
{%- endif -%}
{%- if not modules.re.search('(?is)COMMENT\s*=.*PROFILE\s*=.*COPY GRANTS', ddl_copy_grants) -%}
    {%- do assertions.append('clause order must be COMMENT, PROFILE, COPY GRANTS') -%}
{%- endif -%}

{%- set ddl_string_false = dbt_monitorial_snowflake_cortex.snowflake__get_create_agent_sql(
    relation='TEST_DB.TEST_SCHEMA.MY_AGENT',
    create_statement='create or replace agent',
    comment='Test agent',
    profile='default_profile',
    specification='name: my_agent\nmodel: claude-4-sonnet',
    copy_grants='false'
) | trim -%}

{%- if 'copy grants' in ddl_string_false | lower -%}
    {%- do assertions.append("COPY GRANTS should not be present when copy_grants is the string 'false'") -%}
{%- endif -%}

{#- a single quote in profile (e.g. an apostrophe in display_name) must be
   escaped, or the DDL's PROFILE string literal breaks -#}
{%- set ddl_quoted_profile = dbt_monitorial_snowflake_cortex.snowflake__get_create_agent_sql(
    relation='TEST_DB.TEST_SCHEMA.MY_AGENT',
    create_statement='create or replace agent',
    comment='Test agent',
    profile='{"display_name": "Jane\'s Agent"}',
    specification='name: my_agent\nmodel: claude-4-sonnet'
) | trim -%}
{%- if "Jane''s Agent" not in ddl_quoted_profile -%}
    {%- do assertions.append("profile containing a single quote must be escaped (doubled), not dropped") -%}
{%- endif -%}

{%- if assertions | length > 0 -%}
    {{ exceptions.raise_compiler_error('test_create_agent_sql FAILED: ' ~ assertions | join(', ') ~ '\nActual DDL:\n' ~ ddl ~ '\nActual DDL (copy_grants):\n' ~ ddl_copy_grants) }}
{%- endif %}
select 1 where 1 = 0
