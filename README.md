# dbt-snowflake-cortex
The dbt package to support Snowflake Cortex Agents and Cortex Search as custom materializations.

This [dbt](https://github.com/dbt-labs/dbt) package contains Snowflake Cortex related materializations and macros that can be (re)used across dbt projects. Fully compatible with [dbt Projects on Snowflake (dbt Fusion)](https://docs.snowflake.com/en/user-guide/data-engineering/dbt-projects-on-snowflake).

> require-dbt-version: [">=1.9.4", "<3.0.0"]
----

## Installation Instructions
Add the following to your `packages.yml` file:

**Via dbt Hub / Package Registry:**
```yaml
packages:
  - package: monitorial-io/dbt_monitorial_snowflake_cortex
    version: [">=1.3.0", "<2.0.0"]
```

**Via Git:**
```yaml
packages:
  - git: "https://github.com/monitorial-io/dbt-snowflake-cortex.git"
    revision: 1.3.0
```

Then run:
```bash
dbt deps
```

## Contents

### Materializations
* **`agent`** - Create and manage Snowflake Cortex Agents
* **`cortex_search`** - Create and manage Snowflake Cortex Search services (Form 1: ON search_column, Form 2: TEXT INDEXES / VECTOR INDEXES)

### Grant Macros
* `grant_semantic_views_privileges` - Manage SELECT grants on semantic views
* `grant_agent_usage` - Manage USAGE grants on agents
* `grant_cortex_search_usage` - Manage USAGE grants on Cortex Search services
* `grant_cortex_ownership` - Transfer ownership of all Cortex objects to a specified role

### Snowflake Intelligence Macros
* `add_snowflake_intelligence_agent` - Attach one or more Cortex Agents to a Snowflake Intelligence (CoWork) object
* `remove_snowflake_intelligence_agent` - Detach one or more Cortex Agents from a Snowflake Intelligence (CoWork) object
* `publish_snowflake_intelligence_agents` - Attach every agent model opted in via `meta.co_work_targets` for the current target (intended as an `on-run-end` hook)
* `unpublish_snowflake_intelligence_agents` - Detach every agent model NOT opted in via `meta.co_work_targets` for the current target (intended as an `on-run-end` hook)
* `sync_snowflake_intelligence_agents` - Calls `publish_snowflake_intelligence_agents` then `unpublish_snowflake_intelligence_agents` to fully reconcile CoWork attachments with `meta.co_work_targets` (intended as an `on-run-end` hook)

---

## Macro Reference

### grant_semantic_views_privileges
**Description:**
Grants SELECT privileges on all semantic views in eligible schemas to specified roles. Excludes schemas as needed.

**Parameters:**
- `exclude_schemas` (list): Schemas to exclude from processing. Optional.
- `grant_roles` (list): Roles to grant SELECT privileges to. Required.

**Example Usage:**
```sql
{% do dbt_monitorial_snowflake_cortex.grant_semantic_views_privileges(['EXCLUDED_SCHEMA'], ['ANALYST_ROLE', 'DATA_SCIENTIST']) %}
```

---

### grant_agent_usage
**Description:**
Grants USAGE privileges on all agents in eligible schemas to specified roles. Excludes schemas as needed.

**Parameters:**
- `exclude_schemas` (list): Schemas to exclude from processing. Optional.
- `grant_roles` (list): Roles to grant USAGE privileges to. Required.

**Example Usage:**
```sql
{% do dbt_monitorial_snowflake_cortex.grant_agent_usage(['EXCLUDED_SCHEMA'], ['ANALYST_ROLE', 'DATA_SCIENTIST']) %}
```

---

### grant_cortex_ownership
**Description:**
Grants OWNERSHIP on semantic views, agents, and Cortex Search services to a specified role, across all eligible schemas in the target database.

**Parameters:**
- `exclude_schemas` (list): Schemas to exclude from processing. Optional.
- `role_name` (str): Role to grant ownership to. Required.

**Example Usage:**
```sql
{% do dbt_monitorial_snowflake_cortex.grant_cortex_ownership(['EXCLUDED_SCHEMA'], 'ADMIN_ROLE') %}
```

---


### grant_cortex_search_usage
**Description:**
Grants USAGE privileges on all Cortex Search services in eligible schemas to specified roles. Revokes USAGE from any roles not in the list.

**Parameters:**
- `exclude_schemas` (list): Schemas to exclude from processing. Optional.
- `grant_roles` (list): Roles to grant USAGE privileges to. Required.

**Example Usage:**
```sql
{% do dbt_monitorial_snowflake_cortex.grant_cortex_search_usage(['EXCLUDED_SCHEMA'], ['ANALYST_ROLE', 'DATA_SCIENTIST']) %}
```

---


# Snowflake Agent Materialization

This materialization allows you to create and manage Snowflake Cortex Agents using dbt.

## Usage

### YAML Specification as SQL Content (Recommended)

For the cleanest approach, you can put the YAML specification directly as the model's SQL content:

```sql
{{
    config(
        materialized='agent',
        static_analysis='off',
        meta={
            'comment': 'Description of your agent',
            'profile': '{"display_name": "Agent Name", "avatar": "icon.png", "color": "blue"}'
        }
    )
}}

models:
  orchestration: claude-4-sonnet

orchestration:
  budget:
    seconds: 30
    tokens: 16000

instructions:
  response: "Your response instructions"
  orchestration: "Your orchestration instructions"
  system: "Your system instructions"

tools:
  - tool_spec:
      type: "cortex_analyst_text_to_sql"
      name: "AnalystTool"
      description: "Tool description"

tool_resources:
  AnalystTool:
    semantic_view: "database.schema.view_name"
```


**Run normally:**
```bash
dbt run --models my_agent
```

## Configuration Parameters

All custom parameters should be nested under the `meta` key in the model config for dbt Fusion (dbt Projects on Snowflake) compatibility. For standard dbt Core users, top-level config keys are also supported as a fallback.

| Parameter                       | Description                                                | Required | Default |
|---------------------------------|------------------------------------------------------------|----------|---------|
| `materialized`                  | Must be set to `'agent'` (top-level config)                | Yes      | -       |
| `meta.comment`                  | Description of the agent                                   | No       | None    |
| `meta.profile`                  | JSON string containing display name, avatar, and color     | No       | None    |
| `meta.append_environment_to_comment` | Specifies whether to append the environment name (`target.name`) to the comment | No       | true    |
| `meta.append_sandpit_to_display_name` | Specifies whether to append a sandpit label to `profile.display_name`, derived from the agent's resolved database (honoring a model-level `database:` override, otherwise `target.database`). Only applied when that database name contains a `_SANDPIT_` marker (e.g. `MYDB_SANDPIT_JANE` appends ` (JANE)`); left unchanged when the database is unset or the marker is absent, so an arbitrary database name is never disclosed account-wide. Suppressed when `target.name == 'prod'`. Useful because `target.name` is often identical across every developer's personal sandpit (e.g. `local-dev`), so `append_environment_to_comment` alone can't distinguish whose agent is whose in Snowsight's Agents / CoWork list, which shows `display_name` account-wide. | No | true |
| `meta.create_or_replace`        | Use `CREATE OR REPLACE AGENT` instead of `CREATE AGENT IF NOT EXISTS` / `ALTER AGENT` | No | `false` |
| `meta.copy_grants`              | Adds `COPY GRANTS` so a replaced agent retains the original agent's access privileges. Requires `meta.create_or_replace: true`. | No | `false` |
| `meta.co_work_targets`          | List of target names (e.g. `['prod']`) for which this agent should be attached to the account's Snowflake Intelligence (CoWork) object. See [Snowflake Intelligence Integration](#snowflake-intelligence-integration). | No | `[]` (not attached to any target) |


## Profile Object

The profile parameter should be a JSON string with the following structure:
```json
{
  "display_name": "Agent Display Name",
  "avatar": "image-file.png",
  "color": "blue"
}
```

## Specification Object

The specification parameter contains the agent's YAML configuration including:

- **models**: Model configuration (e.g., `orchestration: claude-4-sonnet`)
- **orchestration**: Budget constraints (seconds, tokens)
- **instructions**: Response, orchestration, and system instructions
- **tools**: Array of available tools for the agent
- **tool_resources**: Configuration for each tool

For complete specification format, see the [Snowflake Agent documentation](https://docs.snowflake.com/en/sql-reference/sql/create-agent).

## Examples

- `docs/models/agents_example/my_business_agent.sql` - Example using YAML as SQL content
- `docs/models/cortex_search_example/my_product_search.sql` - Example cortex search configuration

## Requirements

- Snowflake account with Cortex functionality enabled
- Appropriate privileges to create agents in the target schema
- Access to any semantic views or search services referenced in tool_resources


# Snowflake Cortex Search Materialization

This materialization creates and manages Snowflake Cortex Search services using dbt. The model's SQL body is the `AS <query>` clause, so `ref()` and `source()` work normally for lineage tracking. Two CREATE forms are supported.

## Form 1: `ON <search_column>` (text search)

Use this form to create a full-text search index on a single text column.

```sql
{{
    config(
        materialized='cortex_search',
        meta={
            'warehouse': 'COMPUTE_WH',
            'search_column': 'description',
            'attributes': ['product_name', 'category'],
            'target_lag': '1 day',
            'comment': 'Product catalog search'
        }
    )
}}

SELECT
    product_name,
    description,
    category
FROM {{ ref('products') }}
```

## Form 2: `TEXT INDEXES` / `VECTOR INDEXES`

Use this form to index multiple text or vector columns. Supply `text_indexes` instead of `search_column`.

```sql
{{
    config(
        materialized='cortex_search',
        meta={
            'warehouse': 'COMPUTE_WH',
            'text_indexes': ['title', 'body'],
            'vector_indexes': ['embedding'],
            'attributes': ['category', 'author'],
            'primary_key': ['doc_id'],
            'target_lag': '6 hours'
        }
    )
}}

SELECT
    doc_id,
    title,
    body,
    embedding,
    category,
    author
FROM {{ ref('documents') }}
```

## Configuration Parameters

All custom parameters should be nested under the `meta` key in the model config for dbt Fusion (dbt Projects on Snowflake) compatibility. For standard dbt Core users, top-level config keys are also supported as a fallback.

### Shared parameters

| Parameter                            | Description                                        | Required | Default |
|--------------------------------------|----------------------------------------------------|----------|---------|
| `materialized`                       | Must be `'cortex_search'` (top-level config)       | Yes      | -       |
| `meta.warehouse`                     | Warehouse used to build and refresh the index      | Yes      | -       |
| `meta.target_lag`                    | Refresh frequency, e.g. `'1 day'`, `'6 hours'`     | Yes      | -       |
| `meta.attributes`                    | Columns available for filtering/retrieval          | No       | `[]`    |
| `meta.primary_key`                   | Primary key column(s), e.g. `['id']`               | No       | None    |
| `meta.refresh_mode`                  | `FULL` or `INCREMENTAL`                            | No       | None    |
| `meta.initialize`                    | `ON_CREATE` or `ON_SCHEDULE`                       | No       | None    |
| `meta.full_index_build_interval_days` | Override for full rebuild interval                 | No       | None    |
| `meta.comment`                       | Description of the service                         | No       | None    |
| `meta.create_or_replace`             | Use `CREATE OR REPLACE` instead of `IF NOT EXISTS` | No       | `false` |

### Form 1 only

| Parameter               | Description                                                 | Required |
|-------------------------|-------------------------------------------------------------|----------|
| `meta.search_column`    | Column to build the full-text search index on (`ON` clause) | Yes      |
| `meta.embedding_model`  | Embedding model name                                        | No       |

### Form 2 only

| Parameter              | Description                             | Required |
|------------------------|-----------------------------------------|----------|
| `meta.text_indexes`    | Text column(s) to index                 | Yes      |
| `meta.vector_indexes`  | Vector column specification(s) to index | No       |

> `meta.search_column` and `meta.text_indexes` are mutually exclusive.

## Alter behaviour

On subsequent `dbt run` calls (when `create_or_replace=false` and the service already exists), only the mutable properties are updated via `ALTER ... SET`: `warehouse`, `target_lag`, `primary_key`, `full_index_build_interval_days`, and `comment`. Changes to `search_column`, `attributes`, `text_indexes`, `vector_indexes`, or the AS query require `create_or_replace=true`.

## Utility ALTER macros

These macros are available for use in run-operations:

```sql
-- Suspend / resume (scope: INDEXING or SERVING, or omit for both)
{% do dbt_monitorial_snowflake_cortex.snowflake__get_alter_cortex_search_suspend_resume_sql(this, 'SUSPEND', 'INDEXING') %}

-- Force an immediate refresh
{% do dbt_monitorial_snowflake_cortex.snowflake__get_alter_cortex_search_refresh_sql(this) %}

-- Remove the primary key
{% do dbt_monitorial_snowflake_cortex.snowflake__get_alter_cortex_search_unset_sql(this, unset_primary_key=true) %}

-- Add / drop a scoring profile
{% do dbt_monitorial_snowflake_cortex.snowflake__get_alter_cortex_search_add_scoring_profile_sql(this, 'my_profile', scoring_profile, if_not_exists=true) %}
{% do dbt_monitorial_snowflake_cortex.snowflake__get_alter_cortex_search_drop_scoring_profile_sql(this, 'my_profile', if_exists=true) %}
```

## Requirements for Cortex Search

- Snowflake account with Cortex Search functionality enabled
- Appropriate privileges to create Cortex Search services in the target schema
- Access to the source table or view specified in configuration
- Valid warehouse with appropriate compute resources

# Snowflake Intelligence Integration

These macros attach and detach Cortex Agents from this account's Snowflake Intelligence (CoWork) object.
`ALTER SNOWFLAKE INTELLIGENCE ... ADD/DROP AGENT` is not idempotent in Snowflake -- adding an
already-attached agent, or dropping one that isn't attached, raises an error -- so each macro checks
`SHOW AGENTS IN SNOWFLAKE INTELLIGENCE` first and only issues the statements that are actually needed.

## add_snowflake_intelligence_agent
**Description:**
Attaches one or more Cortex Agents to a Snowflake Intelligence (CoWork) object.

**Parameters:**
- `si_name` (string): Name of the Snowflake Intelligence (CoWork) object to modify. An account-level object, never qualified with the target database. Required.
- `agents` (List[string]): `'SCHEMA.AGENT_NAME'` strings identifying agents in the current target database to attach. Not pre-qualified with the database name -- `target.database` is prepended automatically. Required.

**Example Usage:**
```sql
{% do dbt_monitorial_snowflake_cortex.add_snowflake_intelligence_agent('SNOWFLAKE_INTELLIGENCE_OBJECT_DEFAULT', ['PUBLIC.MY_AGENT']) %}
```

---

## remove_snowflake_intelligence_agent
**Description:**
Detaches one or more Cortex Agents from a Snowflake Intelligence (CoWork) object.

**Parameters:**
- `si_name` (string): Name of the Snowflake Intelligence (CoWork) object to modify. An account-level object, never qualified with the target database. Required.
- `agents` (List[string]): `'SCHEMA.AGENT_NAME'` strings identifying agents in the current target database to detach. Not pre-qualified with the database name -- `target.database` is prepended automatically. Required.

**Example Usage:**
```sql
{% do dbt_monitorial_snowflake_cortex.remove_snowflake_intelligence_agent('SNOWFLAKE_INTELLIGENCE_OBJECT_DEFAULT', ['PUBLIC.MY_AGENT']) %}
```

---

## publish_snowflake_intelligence_agents
**Description:**
Attaches every agent model (`materialized='agent'`) that opts in to the current target via
`config(meta={'co_work_targets': [...]})` to this account's Snowflake Intelligence (CoWork) object. The
agent list is derived entirely from the manifest -- an agent model is skipped if it has no
`co_work_targets` entry, or if `co_work_targets` does not include the current `target.name`. Delegates
to `add_snowflake_intelligence_agent`, so repeated calls are safe (idempotent, additive only -- it never
detaches an agent; use `remove_snowflake_intelligence_agent` for that). Logs and exits cleanly if the
account has no Snowflake Intelligence object yet.

**Parameters:**
None.

**Example Usage:**

Opt an agent model in for a given target:
```sql
{{ config(materialized='agent', meta={'co_work_targets': ['prod']}) }}
```

Call as an `on-run-end` hook in `dbt_project.yml`:
```yaml
on-run-end:
  - "{{ dbt_monitorial_snowflake_cortex.publish_snowflake_intelligence_agents() }}"
```

---

## unpublish_snowflake_intelligence_agents
**Description:**
Detaches every agent model (`materialized='agent'`) that does **not** opt in to the current target via
`config(meta={'co_work_targets': [...]})` from this account's Snowflake Intelligence (CoWork) object.
Mirror image of `publish_snowflake_intelligence_agents`: an agent model is queued for removal if it has
no `co_work_targets` entry, or if `co_work_targets` does not include the current `target.name`.
Delegates to `remove_snowflake_intelligence_agent`, so repeated calls are safe (idempotent -- no-ops for
agents that aren't currently attached). Logs and exits cleanly if the account has no Snowflake
Intelligence object yet.

**Parameters:**
None.

**Example Usage:**

Call as an `on-run-end` hook in `dbt_project.yml`:
```yaml
on-run-end:
  - "{{ dbt_monitorial_snowflake_cortex.unpublish_snowflake_intelligence_agents() }}"
```

---

## sync_snowflake_intelligence_agents
**Description:**
Reconciles this account's Snowflake Intelligence (CoWork) object with every agent model's
`co_work_targets` entry for the current target: calls `publish_snowflake_intelligence_agents` first to
attach every opted-in agent, then `unpublish_snowflake_intelligence_agents` to detach every agent that
is no longer opted in. Use this instead of calling `publish_snowflake_intelligence_agents` alone when
agents should also be automatically detached from CoWork as their `co_work_targets` entries are
removed.

**Parameters:**
None.

**Example Usage:**

Call as an `on-run-end` hook in `dbt_project.yml` (replaces the need to call `publish_snowflake_intelligence_agents` and `unpublish_snowflake_intelligence_agents` separately):
```yaml
on-run-end:
  - "{{ dbt_monitorial_snowflake_cortex.sync_snowflake_intelligence_agents() }}"
```

## Requirements for Snowflake Intelligence

- A Snowflake Intelligence (CoWork) object must already exist in the account -- create it once via Snowsight (AI & ML -> Agents -> CoWork tab -> Open settings) or `CREATE SNOWFLAKE INTELLIGENCE <name>` as `ACCOUNTADMIN`. These macros do not create it.
- The role running dbt needs `MODIFY` on the Snowflake Intelligence object to run `ALTER SNOWFLAKE INTELLIGENCE ... ADD/DROP AGENT` -- per Snowflake's documentation, `MODIFY` is the dedicated privilege for adding/removing agents, and is less than full `OWNERSHIP` of the object. `USAGE` alone is not sufficient (it only allows viewing the agent list). Grant it once:
  ```sql
  GRANT MODIFY ON SNOWFLAKE INTELLIGENCE <name> TO ROLE <dbt_role>;
  ```
  If Snowflake still rejects the statement with `003001 (42501): Insufficient privileges ... must have OWNERSHIP granted` (confirmed live on at least one account, possibly due to the finer-grained `MODIFY` privilege not yet being rolled out to every account), fall back to:
  ```sql
  GRANT OWNERSHIP ON SNOWFLAKE INTELLIGENCE <name> TO ROLE <dbt_role>;
  ```

### Known limitations

- **Deleted agent models are never detached.** `unpublish_snowflake_intelligence_agents` (and therefore `sync_snowflake_intelligence_agents`) only considers agent models currently present in the manifest. If an agent model is deleted, renamed, or its `materialized` config changed away from `'agent'`, any prior CoWork attachment for it is not automatically cleaned up -- detach it manually with `remove_snowflake_intelligence_agent` before or after removing the model.
- **Case-sensitive quoted identifiers are not preserved.** Agent and Snowflake Intelligence names are uppercased for comparison; an agent created with a quoted, case-sensitive identifier may not match correctly.
- **No protection against concurrent dbt invocations.** Two simultaneous runs modifying the same Snowflake Intelligence object can each read the same attachment snapshot before issuing their `ALTER` statements, and the later one can fail with an "already present" / "was not found" error from Snowflake. Avoid running `publish`/`unpublish`/`sync` concurrently against the same account.
- **Multi-statement operations are not transactional.** Each `ADD`/`DROP AGENT` is a separate `ALTER SNOWFLAKE INTELLIGENCE` statement; if one statement in a batch fails, earlier statements in the same macro call are not rolled back.

