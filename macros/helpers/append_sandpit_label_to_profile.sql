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

{% macro append_sandpit_label_to_profile(profile, database) %}
{#-
--  Appends a label derived from `database` to the profile's display_name,
--  e.g. to distinguish one developer's personal sandpit deployment of an
--  agent from another's in Snowsight's Agents / CoWork list, which shows
--  display_name account-wide with no environment context.
--
--  Args:
--  - profile: str - a JSON string (see the Profile Object section of the
--      README), or none/empty. Returned unchanged if falsy or if it has no
--      display_name key.
--  - database: str - typically target.database. The label used is
--      everything after the last '_SANDPIT_' if that marker is present
--      (e.g. 'MYDB_SANDPIT_JANE' -> 'JANE'), otherwise the full value.
--  Returns:
--      A JSON string with display_name suffixed with ' (<label>)', or the
--      original `profile` argument unchanged.
-#}
    {%- if not profile -%}
        {{ return(profile) }}
    {%- endif -%}

    {%- set profile_obj = fromjson(profile) -%}
    {%- if profile_obj is not mapping or not profile_obj.get('display_name') -%}
        {{ return(profile) }}
    {%- endif -%}

    {%- set sandpit_marker = '_SANDPIT_' -%}
    {%- if sandpit_marker in database -%}
        {%- set sandpit_label = database.split(sandpit_marker)[-1] -%}
    {%- else -%}
        {%- set sandpit_label = database -%}
    {%- endif -%}

    {%- do profile_obj.update({'display_name': profile_obj['display_name'] ~ ' (' ~ sandpit_label ~ ')'}) -%}
    {{ return(tojson(profile_obj)) }}
{% endmacro %}
