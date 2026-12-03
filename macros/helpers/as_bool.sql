# Copyright 2026 Monitorial.io
# SPDX-License-Identifier: Apache-2.0
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
# http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

{% macro as_bool(value, default=false) %}
{#-
--  Coerces a config value into a real boolean, since YAML/meta values that
--  come through as a quoted string (e.g. "false") are truthy in Jinja.
--
--  Args:
--  - value: any - the raw config value to coerce.
--  - default: bool - value to return when `value` is none. Defaults to false.
--  Returns:
--      A Python bool.
-#}
    {%- if value is none -%}
        {{ return(default) }}
    {%- elif value is string -%}
        {{ return(value | trim | lower in ['true', 'yes', '1', 'on']) }}
    {%- else -%}
        {{ return(true if value else false) }}
    {%- endif -%}
{% endmacro %}
