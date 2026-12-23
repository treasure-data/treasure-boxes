# Adform Taxonomy Unique-Set Sample Workflow

**Scope:** Audience Studio Activation Actions (Adform Export) · **Created:** 2026-12-23 · **Status:** Draft

## Overview

When a segment is activated to Adform DMP, an Activation Actions workflow can create the taxonomy (audience definitions) for that segment. Adform requires audiences to exist before user data can be added to them, so the taxonomy export must run first.

The activation output has one row per profile. If the segment ID and name are output as columns, the same values repeat on every row. This workflow reduces them to one row per segment, validates the result, and exports it to Adform.

Use this sample when you activate a new segment to Adform.

Where things are defined:

- **Taxonomy values** (`ref_id`, `name`, `category`, `ttl`, `frequency`, `fee`, `status`, `data_type`) come from String Builder columns in the activation's Output Mapping. The SQL only casts them to the types Adform expects.
- **The Adform connection and its settings** (connection name, DMP Account ID, target) come from the activation through built-in parameters. They are not written in the `.dig` file.
- **The `.dig` file** contains the workflow steps and the database setting.

## How It Works

```
Audience Studio activation (Enable Activation Actions)
  │
  ├─ Profiles written to an internal table, including String Builder columns (Segment Id, Segment Name, and the taxonomy values)
  │     → activation_actions_table
  │
  └─ User-defined workflow runs automatically  ← this sample
       1. Log built-in parameters (echo>)
       2. Build one taxonomy row per segment with DISTINCT (td>, create_table)
       3. Validate row count, duplicates, and invalid values (td>, if>, fail>)
       4. Check that the activation target is taxonomy (if>, fail>)
       5. Export the taxonomy to Adform (td>, result_connection / result_settings from parameters)
```

An activation succeeds only if both the activation and the workflow succeed. If validation fails, the workflow stops, and the activation is marked as failed.

## Assumptions and Verified Facts

| Item | Source | Status |
|---|---|---|
| The workflow runs automatically on each activation | Activation Actions | Verified in official docs |
| Built-in parameters (`segment_id`, `segment_name`, `activation_id`, `activation_actions_db`, `activation_actions_table`, and others) are available as variables | Activation Actions Parameters | Verified |
| `activation_actions_table` is a fully qualified `database.table` name, so SQL reads it as `${activation_actions_table}` | treasure-boxes `activation_actions/README.md` and `filter_by_target_list/` | Verified in treasure-boxes. The Activation Actions Parameters page shows a bare table name (`cdp_syndication_x`) and an example query that prefixes `${activation_actions_db}`. This sample follows treasure-boxes. |
| Work tables are created in the activation database (`activation_actions_db`) | treasure-boxes `incremental_wf/` (tables created in the activation database) | Verified as a sample pattern |
| Connector information is passed to the workflow through parameters, and `result_connection: ${result_connection_name}` and `result_settings: ${result_connection_settings}` is the documented pattern | Activation Actions Data Export ("Parameter Passing"); Activation Actions Parameters (workflow example); treasure-boxes `restrict_and_add_column/` | Verified for the general pattern |
| The contents of `result_connection_settings` for an Adform activation (keys such as `type`, `dmp_account_id`, `target`) | The parameter page describes the field only generically, with an S3 example. Adform is not mentioned. | To verify by a test run |
| Adform settings (Target, Product, ID Type, Operation) are set in the activation's Details panel. The Adform Authentication holds the DMP Account ID. | Activate a Segment in Audience Studio (shared partial used by the Adform Export Integration page); Adform Export Integration (Authentication fields) | Verified |
| String Builder can output Segment Id (segment number) and Segment Name (segment name) | Activate a Segment in Audience Studio; Create New Strings for Export Using String Builder | Verified |
| Adform treats a missing optional column (for example `iab_taxonomy_id`) as its default, so the sample does not send that column | Adform Export Integration (Taxonomy Columns) | Verified |
| The Output Mapping UI has a String Builder section with **Add string**, an **Output Column Name** field, a value type dropdown, and **Add value** | Create Activation > Output Mapping screenshot (`images/output-mapping-string-builder.png`) | Verified in the UI |
| String Builder columns appear as columns in `activation_actions_table` | Activation Actions Data Export only says results are stored in an internal table | To verify |
| Taxonomy columns, required and optional rules, and value constraints | Adform Export Integration | Verified |
| Output column names `ref_id`, `name`, `category`, `ttl`, `frequency`, `fee`, `status`, `data_type`, all from String Builder | This sample's design | Design choice (changeable) |

## Built-in Parameters Used

| Parameter | Use in this sample |
|---|---|
| `activation_actions_db` | Database for all queries in the workflow (`_export td database`), including the work table |
| `activation_actions_table` | Input profile table, fully qualified (`database.table`), referenced as `${activation_actions_table}` in `build_unique_taxonomy.sql` |
| `result_connection_name` | Connection for the export (`result_connection`) |
| `result_connection_settings` | Export settings (`result_settings`). The guard step also reads its `target` key. |
| `segment_id` / `segment_name` / `activation_id` | Logged only. Taxonomy values come from the String Builder columns. |

## Files

```
adform_taxonomy_unique/
  README.md                          … this document
  adform_taxonomy_unique.dig         … main workflow (steps and database setting; no Adform settings)
  images/                            … screenshot used in this README
  queries/
    build_unique_taxonomy.sql        … one taxonomy row per segment, cast from String Builder columns; rebuilds the work table
    check_taxonomy.sql               … validation (returns one row)
    export_taxonomy.sql              … column list for the Adform taxonomy file
```

The layout follows the treasure-boxes `activation_actions/` samples (for example `restrict_and_add_column/`): README, `.dig`, `queries/`, and `images/`.

## Processing Steps

### 1. Build one taxonomy row per segment

`queries/build_unique_taxonomy.sql` does the following:

1. Reads the eight String Builder columns from `${activation_actions_table}`: `ref_id` (Segment Id), `name` (Segment Name), and the six taxonomy value columns.
2. Applies `DISTINCT`. All profiles in a segment share the same values, so the result has one row per segment.
3. Casts the taxonomy value columns to the types Adform expects: `ttl`, `frequency`, and `data_type` to `BIGINT`, `fee` to `DOUBLE`, and `category` and `status` to text. The values themselves are set in Output Mapping, not in the SQL. `iab_taxonomy_id` is not sent, because Adform applies its default to a missing optional column.

The result is written to `adform_taxonomy_unique` with `create_table`, in the activation database. It is rebuilt on each run, so re-running gives the same result.

`fee` is cast to `DOUBLE` because Adform accepts `long` or `double`. A `BIGINT` cast would truncate a value such as `0.5` to `0` without raising an error.

### 2. Validate

`queries/check_taxonomy.sql` counts the following problems. If `problem_count` is 1 or more, `if>` and `fail>` stop the workflow before anything is exported.

| Check | Action when it fails |
|---|---|
| Zero rows (including when the segment has no profiles, so no taxonomy row was created) | Stop, so that an empty taxonomy file is never sent |
| Duplicate `ref_id` values | Stop (the docs do not say how Adform handles duplicate IDs) |
| `ref_id`, `name`, or `category` is NULL or blank | Stop (Adform's default is to skip the record silently, which would drop the audience without any error) |
| `ref_id` contains a character other than `a-z`, `A-Z`, `0-9`, `.`, `_`, `-` | Stop |
| `name` or `category` contains a comma, TAB, double quote, or line break | Stop (Adform does not escape values) |

### 3. Guard the target

`+stop_if_not_taxonomy` reads `result_connection_settings.target`. If the value is not `taxonomy`, the workflow stops. This prevents a taxonomy file from being sent as an audience export. An activation configured for audience export would otherwise pass the wrong target.

### 4. Export

`queries/export_taxonomy.sql` selects the Adform column list. `+export_taxonomy` sends it with:

- `result_connection: ${result_connection_name}`
- `result_settings: ${result_connection_settings}`

Because the settings come from the activation, the Adform connection, DMP Account ID, and target are not written in the `.dig` file.

## Setup

1. **Create the Adform Authentication.** In Treasure Console, open Integrations Hub > Catalog, select Adform Export, select Create Authentication, and enter your Adform DMP Account ID. This Authentication is what the activation uses for export.
2. **Deploy.** `manifest.yml` is generated by `create_workflow` or `register_workflow` (it is not included in this folder). Run `tdx wf push <project>` from the project folder. This sample does not use `${secret:...}`, so `tdx wf secrets set` is not needed. The `.dig` file has no placeholders, and the work tables are created in the activation database, so no separate database is needed.
3. **Assign the workflow to the activation.** In Audience Studio, open the segment, select Activations, and open the activation.
   - On the Details tab, select **Enable Activation Actions**. Select the Adform Authentication from step 1. Set **Target** to `taxonomy`, and set the other Adform Configuration Parameters as needed.
   - On the Actions tab, select the Workflow project name and Workflow name. The executor needs View and Run permissions on the workflow.
4. **Add the String Builder columns in Output Mapping.** Open the activation's **Output Mapping** tab, and leave **Attribute Columns** empty, because this sample does not use them. Under **String Builder**, select **Add string** for each row in the table below. Set **Output Column Name** for the string. In its value row, set the value type dropdown and enter the value. Use **Add value** only if a string needs more than one value.

   | Output Column Name | Value type | Value to enter |
   |---|---|---|
   | `ref_id` | Segment Id | Set by the value type |
   | `name` | Segment Name | Set by the value type |
   | `category` | String | `Treasure AI/Segments` |
   | `ttl` | String | `21` |
   | `frequency` | String | `1` |
   | `fee` | String | `0` |
   | `status` | String | `Active` |
   | `data_type` | String | `1` |

   Every taxonomy value is entered here, not in the SQL. Change the values in this table to match your audiences.

   The screenshot below shows the String Builder UI.

   ![String Builder in the Output Mapping tab](images/output-mapping-string-builder.png)

   Column names must not contain spaces, and must not duplicate another attribute, behavior, or String Builder column. Activation Actions limits this.

## Constraints and Notes

- **A segment with no profiles produces no taxonomy row.** Validation stops the workflow, and the activation fails.
- **This sample exports only the taxonomy.** With Activation Actions enabled, profile data goes to an internal table and reaches Adform only if the workflow exports it. To send users as well, add a separate audience export task that reads `${activation_actions_table}`, following the Adform audience export requirements.
- **`ref_id` is the Adform Owner ID.** It must match the `owner_id` in audience exports. The String Builder Audience Id is described as the "parent segment number", so the choice between Segment Id and Audience Id needs confirmation.
- **Taxonomy files are uploaded on every activation run.** Adform keeps at most 900 files, and frequent uploads are the main cause of reaching that limit. Review how often the activation runs.
- **Buckets are disabled after two weeks without an upload.** Schedule uploads often enough to keep the bucket active.
- **File acceptance is not processing completion.** A successful workflow means S3 accepted the file. Confirm the audiences in Adform DMP.
- **Activation Actions limits.** Duplicate or space-containing output column names can make the workflow fail.
- **Taxonomy values are text in the activation output.** The SQL casts them. A value that cannot be cast, such as a non-numeric `ttl`, stops the workflow before export.
- **If `result_connection_settings` is not a map** (for example, if it arrives as a JSON string), the `.target` reference fails and the workflow stops. This is intended. Fix the reference after the first run.

### Alternative: pass segment parameters directly

Embedding `segment_id` and `segment_name` in SQL produces one row even when the segment has no profiles, and `DISTINCT` is not needed. However, a single quote (`'`) in `segment_name` breaks the SQL and fails the workflow.
