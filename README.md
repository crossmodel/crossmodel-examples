# CrossModel Microsoft Fabric Warehouse Example

This branch shows how [CrossModel](https://www.crossmodel.io/) takes a data warehouse from logical model to loaded tables in a [Microsoft Fabric](https://www.microsoft.com/en-us/microsoft-fabric) **Warehouse**. All code is generated from the models with CrossGenerate templates, so you change the model, generate again and deploy. You never write the warehouse code by hand.

It uses the **BrightGreen** workspace: three source systems (JuiceERP, OptimalERP and PreciseFinance) feed a data warehouse with customers, products, sales orders, order lines and warehouses, through nine mappings.

From the models, CrossGenerate produces:

| What | Generated from | Fabric object |
| --- | --- | --- |
| **DDL** for the staging and source tables | the source models | `staging.<Source>_<Entity>`, `SourceVault.<Source>_<Entity>` |
| **DDL** for the DWH tables | the DWH model | `dwh.<Entity>` |
| A **view** with the ETL logic of every mapping | the mappings | `dwh.src_<Mapping>` |
| **Load procedures** that reload every table | entities and mappings | `SourceVault.load_<Source>_<Entity>`, `dwh.load_<Entity>` |
| A **Data pipeline** that copies the seed files into the Warehouse and runs the loads in the right order | the mappings of the DWH model | one Copy data and one Stored procedure activity per source entity, one Stored procedure activity per DWH table |
| **Seed file** headers for every source entity | the source models | CSV files for the Lakehouse |

The step-by-step guide below takes you through the whole way of working: model, generate, deploy, load and verify.

## Contents

- [Design decisions](#design-decisions)
- [Architecture](#architecture)
- [The model](#the-model)
- [Step by step](#step-by-step)
- [Repository structure](#repository-structure)
- [Template reference](#template-reference)
- [Troubleshooting](#troubleshooting)
- [Known limitations](#known-limitations)

## Design decisions

**Target: Fabric Warehouse.** Of the Fabric storage options, the Warehouse is the best fit for a T-SQL data warehouse with structured data. It supports schemas, views, stored procedures and transactions, and the pipeline can run its stored procedures. The templates take its T-SQL rules into account:

- Primary keys are `NONCLUSTERED ... NOT ENFORCED`, added with `ALTER TABLE` after the table is created. The Warehouse doesn't check them, so `Fabric/verify.sql` checks for duplicate keys after every load.
- Datatypes are limited to the ones the Warehouse supports: `VARCHAR` (UTF-8) instead of `NVARCHAR`, and `DATETIME2(6)` and `TIME(6)` with precision 6 at most.

**Loading: stored procedures, orchestrated by a pipeline.** The ETL logic lives in the Warehouse as views and stored procedures. The pipeline copies the files and decides the order. This has several benefits:

- The logic is plain T-SQL, generated from the model. You can read it, review it in Git and test it with `EXEC dwh.load_<Entity>` without the pipeline.
- Each load runs in one transaction (delete, then insert), so a failed load leaves the previous data in place.
- The pipeline only orchestrates: a Copy data activity per seed file, then the load procedures. It is generated from the mappings, so the dependencies are always correct. A DWH table is loaded only after every source it reads has loaded.

## Architecture

```text
Lakehouse                Fabric Warehouse
Files/seeds/             staging                    SourceVault                    dwh
seed_<source>_<entity>   <Source>_<Entity>          <Source>_<Entity>              src_<Mapping>  (view per mapping)
     .csv        --1-->  (all VARCHAR)      --2-->  (model datatypes, PK)  --3-->  <Entity>       (table)
```

| Step | Pipeline activity | What it does |
| --- | --- | --- |
| 1 | `copy_<source>_<entity>` (Copy data) | Empties `staging.<Source>_<Entity>` and copies the seed file into it. All staging columns are `VARCHAR(8000)`, so this step never fails on datatypes. |
| 2 | `load_<source>_<entity>` (Stored procedure) | Runs `SourceVault.load_<Source>_<Entity>`. In one transaction, it deletes the SourceVault table and inserts the staging rows, cast to the model datatypes. Empty values become `NULL`. A value that doesn't fit the datatype fails the load. |
| 3 | `dwh_load_<entity>` (Stored procedure) | Runs `dwh.load_<Entity>`. In one transaction, it deletes the DWH table and inserts the rows of the view of every mapping that targets it. It waits until step 2 has succeeded for every source of those mappings. |

Every layer does a **full reload**, so the pipeline and every generated script can be run again.

Table names in staging and SourceVault start with the source model id (`JuiceERP_Customer`, `OptimalERP_Customer`), because several source systems have an entity with the same name.

## The model

```text
BrightGreen/
  Sources/JuiceERP/        Customer, Product (+ DigitalProduct, PhysicalProduct), SalesOrder, SalesOrderLine
  Sources/OptimalERP/      Customer, Product, SalesOrder, OrderLine, Warehouse, Invoice, Shipment, Supplier, PurchaseOrder(Line)
  Sources/PreciseFinance/  DEBTOR, INVOICE, INVOICELINE
  ExampleDwh/              Customer, Product, SalesOrder, SalesOrderLine, Warehouse + 9 mappings
```

The nine mappings show the usual DWH techniques. Each technique is checked by `Fabric/verify.sql`:

| Mapping | Target | Sources | Shows |
| --- | --- | --- | --- |
| `Customer_JuiceERP_PreciseFinance` | Customer | JuiceERP.Customer, PreciseFinance.DEBTOR | Left join across two systems, an expression (`FirstName + ' ' + LastName`), a constant (`'N/A'`), unmapped columns (`NULL`) |
| `Customer_OptimalERP_PreciseFinance` | Customer | OptimalERP.Customer, PreciseFinance.DEBTOR | A second mapping into the same table; a join on name |
| `Product_JuiceERP` | Product | JuiceERP.Product | Constants for columns the source doesn't have |
| `Product_OptimalERP` | Product | OptimalERP.Product | A direct 1:1 mapping |
| `SalesOrder_JuiceERP_PreciseFinance` | SalesOrder | JuiceERP.SalesOrder, JuiceERP.SalesOrderLine | An aggregate (`SUM` over the order lines) with a generated `GROUP BY` |
| `SalesOrder_OptimalERP_PreciseFinance` | SalesOrder | OptimalERP.SalesOrder | A direct mapping |
| `SalesOrderLine_JuiceERP` | SalesOrderLine | JuiceERP.SalesOrderLine | A derived key and a calculated amount |
| `SalesOrderLine_OptimalERP` | SalesOrderLine | OptimalERP.OrderLine | A direct mapping |
| `Warehouse_OptimalERP` | Warehouse | OptimalERP.Warehouse | A direct mapping |

> **Differences from the `BrightGreen` branch.** The DWH entities don't use the `dwh-definitions` entity types (Formal/Historized entity), because historization is not part of this example. `SalesOrderLine_JuiceERP` builds its key as `SalesOrderID * 1000 + ProductID`, because `SalesOrderID` alone is not unique per order line. `SalesOrder_JuiceERP_PreciseFinance` calculates `TotalAmount` from the order lines instead of using the constant `0.00`.

## Step by step

### What you need

- A CrossModel workspace ([app.crossmodel.cloud](https://app.crossmodel.cloud)) with this example cloned (**Help → Welcome → Tutorials & Examples → examples**).
- A Microsoft Fabric workspace (a [free trial](https://www.microsoft.com/en-us/microsoft-fabric/getting-started) works) where you can create items.

### Step 1: Create the Fabric items

In your Fabric workspace, create:

1. A **Lakehouse**, for the seed files (for example `BrightGreen_seeds`).
2. A **Warehouse**, for the data warehouse (for example `BrightGreen_dwh`).
3. An empty **Data pipeline** (for example `BrightGreen_load`).

### Step 2: Collect the IDs of your workspace

The pipeline needs to know where the Lakehouse and the Warehouse are. Open each item and copy the ID from the browser URL:

| Setting | Where to find it |
| --- | --- |
| `workspaceId` | `.../groups/<workspaceId>/...` |
| `lakehouseId` | the Lakehouse URL: `.../lakehouses/<lakehouseId>` |
| `warehouseId` | the Warehouse URL: `.../datawarehouses/<warehouseId>` |
| `warehouseEndpoint` | Warehouse → **Settings** → **SQL endpoint**, or **Copy SQL connection string** in the item's `...` menu. It looks like `xxxxxxxx.datawarehouse.fabric.microsoft.com`. |
| `pipelineId` | the pipeline URL: `.../pipelines/<pipelineId>` |

### Step 3: Explore the model in CrossModel

Open the diagrams in `BrightGreen/Sources/*/diagrams` and `BrightGreen/ExampleDwh/diagrams`, and open a few mappings in `BrightGreen/ExampleDwh/mappings`. For example, `Customer_JuiceERP_PreciseFinance` combines a JuiceERP customer with its PreciseFinance debtor. Everything that follows is generated from these models.

### Step 4: Enter your workspace settings

Open `CrossGenerate/template/pipeline.json`. At the top, the `CONNECTION SETTINGS` block holds all workspace-specific values. Replace the five `<placeholders>` with the values from step 2. The other settings (schema names, seed folder, pipeline name) can stay as they are.

### Step 5: Generate the code

Open the CrossGenerate panel: **View** menu, the icon in the right bar, or `Ctrl+Shift+P` → *CrossGenerate*. For every row of the table:

1. Set **Model Object**: the Type, the data model and, for a Logical Entity, the Object.
2. Set **Template Engine** to **Nunjucks**.
3. Set **Template** to the file in `CrossGenerate/template/`. Leave *Use inline template* unchecked.
4. Fill in **Output Filename** and **Output Directory**.
5. Click **Preview** to check the result, then **Generate**.

| # | Type | Data model / Object | Template | Output Filename | Output Directory |
| --- | --- | --- | --- | --- | --- |
| 1 | Data Model | JuiceERP | `source_layer.sql` | `{{ datamodel.id }}.sql` | `CrossGenerate/target/source` |
| 2 | Data Model | OptimalERP | `source_layer.sql` | `{{ datamodel.id }}.sql` | `CrossGenerate/target/source` |
| 3 | Data Model | PreciseFinance | `source_layer.sql` | `{{ datamodel.id }}.sql` | `CrossGenerate/target/source` |
| 4 | Data Model | Example DWH | `dwh_tables.sql` | `tables.sql` | `CrossGenerate/target/dwh` |
| 5 | Data Model | Example DWH | `dwh_views.sql` | `views.sql` | `CrossGenerate/target/dwh` |
| 6 | Data Model | Example DWH | `dwh_load_procedures.sql` | `load_procedures.sql` | `CrossGenerate/target/dwh` |
| 7 | Logical Entity | JuiceERP / All Entities | `empty_seed.csv` | `seed_juiceerp_{{ entity.id \| lower }}.csv` | `CrossGenerate/target/seeds` |
| 8 | Logical Entity | OptimalERP / All Entities | `empty_seed.csv` | `seed_optimalerp_{{ entity.id \| lower }}.csv` | `CrossGenerate/target/seeds` |
| 9 | Logical Entity | PreciseFinance / All Entities | `empty_seed.csv` | `seed_precisefinance_{{ entity.id \| lower }}.csv` | `CrossGenerate/target/seeds` |
| 10 | Data Model | Example DWH | `pipeline.json` | `pipeline.json` | `CrossGenerate/target` |

Rows 7–9 are only needed when you want to make seed files for other entities. The example seed data is already in `Fabric/seeds`.

### Step 6: Check the generated code

The committed `CrossGenerate/target/` folder is the expected output. Run `git diff CrossGenerate/target`:

- If you changed only the connection settings, only `pipeline.json` differs, and only in your IDs. Whitespace differences, or objects listed in a different order, are fine.
- To check by hand:
  - `source/JuiceERP.sql`: `SourceVault.JuiceERP_SalesOrderLine` gets `PRIMARY KEY NONCLUSTERED (SalesOrderID, ProductID) NOT ENFORCED`.
  - `source/OptimalERP.sql`: the key column is called `id`. The model writes it as `^id` because `id` is a reserved word in CrossModel.
  - `dwh/views.sql`: nine views. `dwh.src_SalesOrder_JuiceERP_PreciseFinance` ends with `GROUP BY` and three columns. `dwh.src_Customer_JuiceERP_PreciseFinance` has `CAST(NULL AS VARCHAR(200)) AS Address`.
  - `dwh/load_procedures.sql`: five procedures. `dwh.load_Customer` inserts from two views.
  - `pipeline.json`: 25 activities: 10 `copy_*`, 10 `load_*` and 5 `dwh_load_*`.

Commit and push the generated files. They are the hand-off from CrossModel to Fabric.

### Step 7: Deploy to the Warehouse

Open the Warehouse in Fabric, click **New SQL query**, and run each file below in order. Paste the content and click **Run**.

| # | File | Creates |
| --- | --- | --- |
| 1 | `Fabric/setup.sql` | the schemas `staging`, `SourceVault` and `dwh` |
| 2 | `CrossGenerate/target/source/JuiceERP.sql` | staging and SourceVault tables, SourceVault load procedures |
| 3 | `CrossGenerate/target/source/OptimalERP.sql` | ditto |
| 4 | `CrossGenerate/target/source/PreciseFinance.sql` | ditto |
| 5 | `CrossGenerate/target/dwh/tables.sql` | the DWH tables |
| 6 | `CrossGenerate/target/dwh/views.sql` | one view per mapping (needs the SourceVault tables) |
| 7 | `CrossGenerate/target/dwh/load_procedures.sql` | the DWH load procedures (need the views) |

Every script can be run again. The table scripts drop and recreate their tables, so run the pipeline again after a redeploy.

### Step 8: Upload the seed files

In the Lakehouse, create the folder `Files/seeds` and upload all ten files from `Fabric/seeds/`. The file names must stay as they are: the pipeline reads `seed_<source>_<entity>.csv`.

### Step 9: Load the pipeline

Open the Data pipeline, click **Edit JSON** (`{}`), replace the whole content with `CrossGenerate/target/pipeline.json`, and click **OK**. The canvas shows ten copy → load chains that lead into the five `dwh_load_*` activities. Click **Save**.

### Step 10: Run and verify

1. **Run** the pipeline. All 25 activities should succeed.
2. In the Warehouse, run `Fabric/verify.sql`. It checks the deployed objects, the row counts of every layer, duplicate keys, and one value for each mapping technique. It returns two result sets: the deploy checks and the data checks. Every row must show `PASS`, including the summary rows `DEPLOY CHECKS` and `DATA CHECKS`. They are two statements because the Warehouse can't combine system views (`sys.*`) and user tables in one query.
3. Look at the result yourself:

   ```sql
   SELECT id, Name, ContactPerson, CreditLimit FROM dwh.Customer ORDER BY id;
   -- 1    Anderson Juice Bar   Thomas Anderson   1000.00   JuiceERP customer + PreciseFinance debtor
   -- 2    Smith Catering       Adam Smith         500.00
   -- 3    Hopper Health Foods  Grace Hopper       750.00
   -- 101  Green Grocers BV     Eva de Vries      2500.00   OptimalERP customer + PreciseFinance debtor
   -- 102  Fresh Market Ltd     John Miller          NULL   OptimalERP customer without a debtor

   SELECT id, OrderDate, TotalAmount, CustomerId FROM dwh.SalesOrder ORDER BY id;
   -- 1001  2026-01-15  16.00    1     JuiceERP: sum of the order lines
   -- 1002  2026-02-03   4.25    1
   -- 1003  2026-02-20  25.00    2
   -- 2001  2026-03-01  81.50  101     OptimalERP
   -- 2002  2026-03-05  60.00  102
   ```

4. **Run the pipeline a second time**, and `Fabric/verify.sql` again. All checks must still pass. This shows that the full reload can be repeated without duplicates.

### Step 11: Change the model and generate again

This is the day-to-day way of working with CrossModel and Fabric:

1. Change the model in CrossModel. For example, map `Customer.City` in `Customer_JuiceERP_PreciseFinance` to an expression, or add a mapping that loads a new DWH entity from `OptimalERP.Shipment`.
2. Generate the affected rows of step 5 again and check the result with `git diff`.
3. Redeploy the changed files (step 7). If the pipeline changed, load it again (step 9).
4. Run the pipeline and check the result.

A new mapping automatically gets its view, is added to the load procedure of its target, and gets the copy, load and dwh_load activities and dependencies it needs in the pipeline.

## Repository structure

```text
BrightGreen/                            CrossModel workspace (see "The model")

CrossGenerate/
  template/                             Nunjucks templates: the input of CrossGenerate
    macros.njk                            shared macros: datatypes, names, CREATE TABLE
    source_layer.sql                      staging + SourceVault tables and load procedures (per source model)
    dwh_tables.sql                        dwh tables
    dwh_views.sql                         one view per mapping
    dwh_load_procedures.sql               one load procedure per dwh table
    empty_seed.csv                        seed file header (per entity)
    pipeline.json                         Fabric Data pipeline
  target/                               generated output, committed: the hand-off to Fabric
    source/<SourceModel>.sql
    dwh/tables.sql, views.sql, load_procedures.sql
    seeds/seed_<source>_<entity>.csv      header only
    pipeline.json

Fabric/
  setup.sql                             creates the staging, SourceVault and dwh schemas (re-runnable)
  verify.sql                            functional test: PASS/FAIL per check after a pipeline run
  seeds/                                example data for the ten source entities that the mappings use

docs/
  generating-a-microsoft-fabric-pipeline.md   Knowledge Base article (how-to)
```

## Template reference

### Datatypes

Defined in `sqlType` in `macros.njk`:

| CrossModel | Fabric Warehouse |
| --- | --- |
| Integer | `INT` |
| Decimal | `DECIMAL(precision, scale)`, `DECIMAL(18, 2)` when they are not modelled |
| Text | `VARCHAR(length)`, `VARCHAR(8000)` without a length |
| Date | `DATE` |
| DateTime | `DATETIME2(6)` |
| Time | `TIME(6)` |
| Boolean | `BIT` |
| Guid | `UNIQUEIDENTIFIER` |
| Binary | `VARBINARY(length)`, `VARBINARY(8000)` without a length |

Mandatory attributes and primary key columns are `NOT NULL`.

### Conventions

- **Names.** Staging and SourceVault tables are named `<data model id>_<entity id>`. DWH tables keep the entity id. The view of a mapping is `dwh.src_<mapping id>` and the load procedure of a table is `dwh.load_<entity id>`. Pipeline activities use the same names in lowercase. `^id` in the model becomes the column `id`.
- **Mapping expressions** are written in T-SQL. The `{{ }}` around attribute references is removed. Without an expression, the first source attribute is used. A target attribute without expression and sources becomes a typed `NULL`.
- **Joins.** The source with `join: from` becomes the `FROM` clause. The other sources become `LEFT JOIN`, `INNER JOIN` and so on, with their conditions as `ON ... AND ...`.
- **Aggregation.** CrossModel mappings have no group-by field. `dwh_views.sql` treats a column as an aggregate when its expression contains `COUNT(`, `COUNT_BIG(`, `SUM(`, `AVG(`, `MIN(`, `MAX(` or `STRING_AGG(`. When a mapping has one, every other column that reads a source attribute goes into the `GROUP BY`.
- **Several mappings per table.** `dwh.load_<Entity>` inserts the rows of the views of all mappings that target the entity, in one transaction.
- **Reload.** The procedures use `DELETE` and `INSERT` in a transaction instead of `TRUNCATE`, so a failed load rolls back completely.
- **Pipeline.** Only the source entities that the mappings use get copy and load activities. Tables and seed headers are generated for all source entities.

### Pipeline connection settings

All workspace-specific values are in the `CONNECTION SETTINGS` block at the top of `CrossGenerate/template/pipeline.json`. The committed values are placeholders, so the committed `target/pipeline.json` can't be imported as it is: enter your own values first (steps 2 and 4).

## Troubleshooting

| Symptom | Cause and fix |
| --- | --- |
| The query editor gives a syntax error near `GO` | The scripts separate batches with `GO`. If your editor doesn't support it, connect to the Warehouse's SQL connection string with VS Code (MSSQL extension) or SSMS and run the scripts there. |
| **Edit JSON** rejects the pipeline, or an activity shows no connection | A placeholder was not replaced (step 4), or your Fabric version stores connections differently. Add one Copy data activity (Lakehouse → Warehouse) and one Stored procedure activity (Warehouse) in the editor, open **Edit JSON**, and copy their connection blocks into the macros `lakehouseConnection` and `warehouseConnection` of `CrossGenerate/template/pipeline.json`. Then generate row 10 again. |
| `copy_*` fails: file not found | The seed file must be called `seed_<source>_<entity>.csv` and be in `Files/seeds` of the Lakehouse set in `lakehouseId`. |
| `copy_*` fails on staging | Enable staging in the activity settings (**Settings → Enable staging → Workspace**). The template sets `"enableStaging": true`. |
| `load_*` fails: conversion failed | A seed value doesn't match the model datatype. Use `yyyy-MM-dd` for dates and `.` as the decimal separator. The previous data stays in place. |
| `load_*` or `dwh_load_*` fails: invalid object name | A script of step 7 was skipped or ran out of order. |
| `dwh_load_*` fails: cannot insert NULL | A mandatory DWH column got no value, for example a JuiceERP customer without a debtor (`Customer.Name` comes from PreciseFinance). Add the missing source row or change the mapping. |
| A view fails: column is invalid in the select list | An aggregate function in an expression was not detected. Add it to `aggregateFunctions` in `dwh_views.sql`. |
| `verify.sql` reports duplicate ids | Two mappings load rows with the same key into one table. The Warehouse doesn't enforce primary keys, so this isn't stopped at load time. See *Known limitations*. |
| A new mapping is missing from the pipeline | Generate rows 5, 6 and 10 again for the data model that contains the mapping. |

## Known limitations

- **Full reload only.** There is no incremental load and no history.
- **Source keys are DWH keys.** The DWH tables use the key of the source system, and JuiceERP and OptimalERP both load Customer, Product, SalesOrder and SalesOrderLine. The example seed data uses separate key ranges per system. A production DWH would add surrogate keys or a source system column to the model.
- **Primary keys are not enforced** by the Warehouse. `Fabric/verify.sql` checks them after a load.
- **Aggregate detection is text-based** (see *Conventions*).
- **Changing a table drops its data.** The table scripts drop and recreate the table. Every layer is fully reloaded, so run the pipeline again afterwards.

See [Examples](https://help.crossmodel.io/examples/) for the other ready-made workspaces.
