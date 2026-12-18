# CrossModel Microsoft Fabric Example

This branch shows how [CrossModel](https://www.crossmodel.io/) CrossGenerate templates turn the **BrightGreen** models into a working load on [Microsoft Fabric](https://www.microsoft.com/en-us/microsoft-fabric):

- **DDL** for the source tables (`SourceVault`) and the DWH tables (`dwh`)
- **Views** with the ETL logic of each DWH mapping
- **Load procedures** that reload each DWH table from its view
- A **Fabric Data pipeline** that loads seed files into staging and SourceVault, then runs the load procedures
- **Seed file** templates (CSV headers) for each source entity

This README is the technical reference for the branch. For step-by-step instructions (generate, deploy, run, verify), see the how-to: **[Generating a Microsoft Fabric pipeline](docs/generating-a-microsoft-fabric-pipeline.md)**.

## Target platform

All generated objects target **one Fabric SQL database**: the pipeline's SQL sink is `FabricSqlDatabase`, and the views read `SourceVault.*` with two-part names. A **Fabric Warehouse is not supported** as-is:

- Warehouse only accepts `PRIMARY KEY NONCLUSTERED ... NOT ENFORCED`.
- Warehouse needs a different pipeline connection type (`DataWarehouse`).
- `SourceVault` and `dwh` would have to be in the same Warehouse, or the views would need three-part names.

## Architecture

```text
Lakehouse                 Fabric SQL database
Files/seeds/              staging              SourceVault            dwh
seed_<entity>.csv  --1-->  <entity>     --2-->  <Entity>      --3-->   src_<Target> (view)
                          (all text,            (typed, PK)            load_<Target> (proc)
                           auto-created)                               <Target>     (table)
```

| Step | Pipeline activity | What it does |
| --- | --- | --- |
| 1 | `staging_<entity>` (Copy) | Drops `staging.<entity>` and lets Fabric create it again from the seed CSV. The data stays as text, so this step never fails on datatypes. |
| 2 | `load_<entity>` (Copy) | Truncates `SourceVault.<Entity>` and fills it with a `CAST` query generated in the pipeline: the model datatypes are applied here. There is no separate view for this step. |
| 3 | `dwh_load_<target>` (Stored procedure) | Runs `dwh.load_<Target>`. In one transaction, it truncates the DWH table and inserts from `dwh.src_<Target>`, the view that implements the mapping. It waits until `load_<entity>` has succeeded for every source entity of the mapping. |

Every layer does a **full reload**, so the pipeline and every generated script can be re-run.

The pipeline only contains the source entities that the mappings of the generated data model use (Customer and SalesOrder for `ExampleDwh`). Tables and seed headers are generated for all source entities.

## Repository structure

```text
BrightGreen/                         CrossModel workspace
  Sources/JuiceERP/                    source model: Customer, Product, SalesOrder, ...
  Sources/PreciseFinance/              source model: Debtor, Invoice, InvoiceLine
  ExampleDwh/                          DWH model: entities + mappings
    entities/                            CustomerWithOrderCount, OrderWithCustomerData
    mappings/                            JuiceERP_CustomerWithOrderCount, OrderWithCustomerDataMapping

CrossGenerate/
  template/                          Nunjucks templates (input of CrossGenerate)
  target/                            Generated output (committed: the hand-off to Fabric)
    source_entities/                   SourceVault DDL
    dwh_entities/                      dwh DDL
    entity_mappings/                   dwh.src_<Target> views
    load_procedures/                   dwh.load_<Target> procedures
    seeds/                             empty seed files (CSV header only)
    pipeline.json                      Fabric Data pipeline definition

Fabric/
  setup.sql                          creates the staging, SourceVault and dwh schemas (re-runnable)
  seeds/                             example seed data for Customer and SalesOrder

docs/
  generating-a-microsoft-fabric-pipeline.md   how-to (KB article)
```

## Templates

The **Type** and **Object** columns are the values to pick in the CrossGenerate panel. The **Output filename** column is what to type in its **Output Filename** field.

| Template | Type → Object | Output filename | Output directory | Produces |
| --- | --- | --- | --- | --- |
| `source_entity_model.sql` | Logical Entity → All Entities of **JuiceERP**, then of **PreciseFinance** | `{{ entity.name }}.sql` | `CrossGenerate/target/source_entities` | `DROP`/`CREATE TABLE SourceVault.<Entity>` |
| `dwh_entity_model.sql` | Logical Entity → All Entities of **ExampleDwh** | `{{ entity.name }}.sql` | `CrossGenerate/target/dwh_entities` | `DROP`/`CREATE TABLE dwh.<Entity>` |
| `entity_mapping.sql` | Mapping → All Mappings | `{{ mapping.id }}.sql` | `CrossGenerate/target/entity_mappings` | `CREATE OR ALTER VIEW dwh.src_<Target>` |
| `load_procedure.sql` | Mapping → All Mappings | `{{ mapping.id }}.sql` | `CrossGenerate/target/load_procedures` | `CREATE OR ALTER PROCEDURE dwh.load_<Target>` |
| `empty_seed.csv` | Logical Entity → All Entities of **JuiceERP**, then of **PreciseFinance** | `seed_{{ entity.id \| lower }}.csv` | `CrossGenerate/target/seeds` | CSV header row |
| `pipeline.json` | Data Model → **ExampleDwh** | `pipeline.json` | `CrossGenerate/target` | Fabric Data pipeline |
| `sql_types.njk` | *(not generated from)* | | | Shared `sqlType` macro, imported by both table templates |

> Run the table and seed templates per data model. If **All Entities** spans every data model, the DWH entities also get a `SourceVault` table, which is wrong.

### Template conventions

- **Datatypes** (`sql_types.njk`): Integer → `INT`, Date → `DATE`, DateTime → `DATETIME2`, Time → `TIME`, Boolean → `BIT`, Guid → `UNIQUEIDENTIFIER`.
  - Decimal → `DECIMAL(precision, scale)`, `DECIMAL(18, 2)` when they are not modelled.
  - Text → `VARCHAR(length)`. Without a length it is `VARCHAR(MAX)`, except in a primary key: an index cannot contain `VARCHAR(MAX)`, so key columns get `VARCHAR(255)`.
  - Primary key columns are always `NOT NULL`.
  - The pipeline (`pipeline.json`) uses the same lengths: a Text attribute without a length gets no length in the copy mappings, and the copy activities have `allowDataTruncation` off, so a value that does not fit fails the run instead of being cut silently.
- **Subtypes** (`DigitalProduct`, `PhysicalProduct`) repeat the attributes of `Product` with the same length, precision and its primary identifier: the templates read an entity's own attributes and identifiers, not inherited ones.
- **Expressions** in a mapping are written in SQL. `{{ }}` around attribute references is removed. Without an expression, the first source attribute is used.
- **Aggregation**: CrossModel mappings have no group-by field. `entity_mapping.sql` treats a target attribute as an aggregate when its expression contains `COUNT(`, `COUNT_BIG(`, `SUM(`, `AVG(`, `MIN(`, `MAX(` or `STRING_AGG(`. When there is one, all other columns go into the `GROUP BY`.
- **Joins**: the source with `join: from` becomes the `FROM` clause. The other sources become `LEFT JOIN`, `INNER JOIN`, and so on, with their conditions as `ON ... AND ...`.
- **Naming**: the view is `dwh.src_<target entity id>`, the procedure `dwh.load_<target entity id>`, and the pipeline activities are lowercase entity ids.
- **Seeds**: `seed_<entity id lowercase>.csv`, the file name the pipeline reads from `Files/seeds/` in the Lakehouse.

### Pipeline connection settings

`CrossGenerate/template/pipeline.json` starts with a `CONNECTION SETTINGS` block. All workspace-specific values are kept there: the workspace GUID, Lakehouse GUID, SQL database GUID, connection id, pipeline GUID, and the schema names (`staging`, `SourceVault`, `dwh`). The committed values belong to the CrossModel demo workspace. Replace them before you generate for your own workspace.

## Known limitations

- **Full reload only.** There is no incremental load and no history.
- **Aggregate detection is text-based** (see above). An expression such as `MAX(...)` is always treated as an aggregate.
- **Changing a table drops its data.** The table scripts drop and recreate the table. This is safe because every layer is fully reloaded, but run the pipeline again afterwards.
- **The stored procedure activity is untested in Fabric.** It uses the same `connectionSettings` block as the SQL datasets. If Fabric does not show the connection on the activity after **Edit JSON**, see the troubleshooting section of the how-to.

## Requirements

- CrossModel with CrossGenerate and the Nunjucks engine (`{% import %}` relative to the template directory)
- A Microsoft Fabric workspace with a Lakehouse, a Fabric SQL database and a Data pipeline

See [Examples](https://help.crossmodel.io/examples/) for the other ready-made workspaces.
