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
--  - database: str - typically target.database, or none. The label used is
--      everything after the last '_SANDPIT_' marker. If `database` is
--      falsy, or does not contain that marker, `profile` is returned
--      unchanged rather than appending the full database name - the
--      account-wide visibility of display_name means an arbitrary database
--      name should not be disclosed to every agent viewer by default.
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
    {%- if not database or sandpit_marker not in database -%}
        {{ return(profile) }}
    {%- endif -%}
    {%- set sandpit_label = database.split(sandpit_marker)[-1] -%}

    {%- do profile_obj.update({'display_name': profile_obj['display_name'] ~ ' (' ~ sandpit_label ~ ')'}) -%}
    {{ return(tojson(profile_obj)) }}
{% endmacro %}
