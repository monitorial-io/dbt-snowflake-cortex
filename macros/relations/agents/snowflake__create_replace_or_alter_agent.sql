-- Copyright 2026 Monitorial.io
-- SPDX-License-Identifier: Apache-2.0
--
-- Licensed under the Apache License, Version 2.0 (the "License");
-- you may not use this file except in compliance with the License.
-- You may obtain a copy of the License at
--
-- http://www.apache.org/licenses/LICENSE-2.0
--
-- Unless required by applicable law or agreed to in writing, software
-- distributed under the License is distributed on an "AS IS" BASIS,
-- WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
-- See the License for the specific language governing permissions and
-- limitations under the License.

{% macro snowflake__validate_agent_config() %}
{#-
--  Validates agent materialization config before any session state (such as
--  the query tag set by the `agent` materialization) is mutated, so an
--  invalid config fails fast without leaking a stale query tag onto the
--  session when the macro aborts via raise_compiler_error.
-#}
    {%- set specification = dbt_monitorial_snowflake_cortex.config_meta_get('specification') -%}
    {%- set create_or_replace = dbt_monitorial_snowflake_cortex.config_meta_get('create_or_replace', false) -%}
    {%- set copy_grants = dbt_monitorial_snowflake_cortex.as_bool(dbt_monitorial_snowflake_cortex.config_meta_get('copy_grants', false)) -%}

    {%- if not specification and not sql -%}
        {{ exceptions.raise_compiler_error("Must specify either 'specification' or put the YAML specification as the model's SQL content.") }}
    {%- endif -%}

    {%- if copy_grants and not create_or_replace -%}
        {{ exceptions.raise_compiler_error("'copy_grants' requires 'create_or_replace' to be true. COPY GRANTS is only valid with CREATE OR REPLACE AGENT.") }}
    {%- endif -%}
{% endmacro %}


{% macro snowflake__create_replace_or_alter_agent() %}
    {%- set comment = dbt_monitorial_snowflake_cortex.config_meta_get('comment') -%}
    {%- set profile = dbt_monitorial_snowflake_cortex.config_meta_get('profile') -%}
    {%- set specification = dbt_monitorial_snowflake_cortex.config_meta_get('specification') -%}
    {%- set create_or_replace = dbt_monitorial_snowflake_cortex.config_meta_get('create_or_replace', false) -%}
    {%- set copy_grants = dbt_monitorial_snowflake_cortex.as_bool(dbt_monitorial_snowflake_cortex.config_meta_get('copy_grants', false)) -%}
    {%- set append_environment_to_comment = dbt_monitorial_snowflake_cortex.config_meta_get('append_environment_to_comment', true) -%}
    {%- set append_sandpit_to_display_name = dbt_monitorial_snowflake_cortex.as_bool(dbt_monitorial_snowflake_cortex.config_meta_get('append_sandpit_to_display_name', true)) -%}
    {%- set identifier = model['alias'] -%}

    {%- if not specification -%}
        {# Use the model's SQL content as the specification #}
        {%- set specification = sql -%}
        {%- if not specification -%}
            {{ exceptions.raise_compiler_error("Must specify either 'specification' or put the YAML specification as the model's SQL content.") }}
        {%- endif -%}
    {%- endif -%}

    {%- if copy_grants and not create_or_replace -%}
        {{ exceptions.raise_compiler_error("'copy_grants' requires 'create_or_replace' to be true. COPY GRANTS is only valid with CREATE OR REPLACE AGENT.") }}
    {%- endif -%}

    {% if create_or_replace %}
        {% set create_statement = "create or replace agent" %}
    {% else %}
        {% set create_statement = "create agent if not exists" %}
    {% endif %}

    {%- if append_environment_to_comment and target.name != 'prod' -%}
        {%- set comment = (comment ~ ' [' ~ target.name ~ ']') if comment else '[' ~ target.name ~ ']' -%}
    {%- else -%}
        {%- set comment = comment -%}
    {%- endif -%}

    {#-
    -- profile.display_name is shown account-wide in Snowsight's Agents /
    -- CoWork list with no environment context. target.name is typically the
    -- same (e.g. 'local-dev') across every developer's personal sandpit, so
    -- append_environment_to_comment's target.name suffix can't tell sandpits
    -- apart either - derive a label from the agent's resolved database
    -- instead (not target.database directly, so a model-level `database:`
    -- override is honored rather than always labeling with the target's
    -- default database).
    -#}
    {%- if append_sandpit_to_display_name and target.name != 'prod' -%}
        {%- set profile = dbt_monitorial_snowflake_cortex.append_sandpit_label_to_profile(profile, database) -%}
    {%- endif -%}

    {% set existing_relation = load_relation(this) %}
    {%- set target_relation = api.Relation.create(identifier=identifier, schema=schema, database=database) -%}

    {{ run_hooks(pre_hooks) }}

    {% set statements = [] %}

    {% if create_or_replace or not existing_relation %}
        {% if existing_relation %}
            {{ log("Relation already exists at {}. It will be replaced.".format(existing_relation), info=True) }}
        {% endif %}
        {% call statement('main') -%}
            {{ dbt_monitorial_snowflake_cortex.snowflake__get_create_agent_sql(target_relation, create_statement, comment, profile, specification, copy_grants) }}
        {%- endcall %}
    {% else %}
        {% call statement('main') -%}
            {{ dbt_monitorial_snowflake_cortex.snowflake__get_alter_agent_comment_and_profile_sql(target_relation, comment, profile) }}
        {% endcall %}
        {% call statement('main') -%}
            {{ dbt_monitorial_snowflake_cortex.snowflake__get_alter_agent_specification_sql(target_relation, specification) }}
        {% endcall %}
    {% endif %}

    {{ run_hooks(post_hooks) }}

    {{ return({'relations': [target_relation]}) }}

{% endmacro %}
