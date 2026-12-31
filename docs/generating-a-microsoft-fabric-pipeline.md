# Generating a Microsoft Fabric Warehouse load

This how-to shows how CrossModel takes a data warehouse from logical model to loaded tables in a Microsoft Fabric Warehouse. You model the sources, the DWH and the mappings in CrossModel. CrossGenerate turns them into the warehouse DDL, a view per mapping, load procedures and a Fabric Data pipeline. You deploy the generated code, run the pipeline and check the result.

The example uses the BrightGreen workspace: three source systems (JuiceERP, OptimalERP and PreciseFinance) feed five DWH tables (Customer, Product, SalesOrder, SalesOrderLine and Warehouse) through nine mappings. All files are in the `examples/code-generation/fabric` branch of the [examples repository](https://github.com/crossmodel/crossmodel-examples). Its README has the full reference: every setting, generated file and check.

## What you will build

```text
Lakehouse            Fabric Warehouse
seed files  ──copy──▶ staging ──load──▶ SourceVault ──views + load──▶ dwh
                     (text)            (typed)                       (DWH tables)
```

- **Copy data** activities copy the seed files from the Lakehouse into `staging`.
- **Stored procedures** apply the model datatypes (`staging` → `SourceVault`) and run the mapping logic (`SourceVault` → `dwh`). Each one runs in a single transaction.
- The **Data pipeline** runs them in the right order. A DWH table is loaded only after all its sources have loaded.

Everything except the seed data and the one-line schema setup is generated from the model.

## Before you start

- A CrossModel workspace with the example cloned: **Help → Welcome → Tutorials & Examples → examples**, then pick the Fabric example and click **Clone**.
- A Microsoft Fabric workspace (a free trial works) where you can create items.

## 1. Create the Fabric items

In your Fabric workspace, create a **Lakehouse**, a **Warehouse** and an empty **Data pipeline**.

Open each item and note its ID from the browser URL. For the Warehouse, also copy its **SQL connection string** from the item's `...` menu.

## 2. Enter your workspace settings

In CrossModel, open `CrossGenerate/template/pipeline.json`. At the top, replace the five `<placeholders>` in the `CONNECTION SETTINGS` block with your IDs and the SQL connection string.

## 3. Generate the code

Open the CrossGenerate panel (`Ctrl+Shift+P` → *CrossGenerate*). Select **Nunjucks**, and for each row pick the model object, the template and the output location. Click **Preview**, then **Generate**.

| Model object | Template | Generates |
| --- | --- | --- |
| Data Model **JuiceERP**, **OptimalERP**, **PreciseFinance** (one row each) | `source_layer.sql` | staging and SourceVault tables, with their load procedures |
| Data Model **Example DWH** | `dwh_tables.sql` | the DWH tables |
| Data Model **Example DWH** | `dwh_views.sql` | one view per mapping: the ETL logic |
| Data Model **Example DWH** | `dwh_load_procedures.sql` | one load procedure per DWH table |
| Data Model **Example DWH** | `pipeline.json` | the Fabric Data pipeline |

The README lists the exact output file names and directories. Commit the generated files: they are the hand-off to Fabric.

## 4. Deploy to the Warehouse

In the Warehouse, open **New SQL query** and run, in this order:

1. `Fabric/setup.sql`
2. `CrossGenerate/target/source/JuiceERP.sql`, `OptimalERP.sql` and `PreciseFinance.sql`
3. `CrossGenerate/target/dwh/tables.sql`, then `views.sql`, then `load_procedures.sql`

Every script can be run again.

## 5. Upload the seed data and load the pipeline

1. In the Lakehouse, create the folder `Files/seeds` and upload the ten files from `Fabric/seeds`.
2. Open the Data pipeline, click **Edit JSON** (`{}`), paste the content of `CrossGenerate/target/pipeline.json`, click **OK**, then **Save**.

## 6. Run and verify

1. **Run** the pipeline. All 25 activities should succeed.
2. Run `Fabric/verify.sql` in the Warehouse. It returns two result sets, deploy checks and data checks. Every check should show **PASS**, and the summary rows **DEPLOY CHECKS** and **DATA CHECKS** sum them up. The checks cover the deployed objects, the row counts of every layer, duplicate keys, and one value for each mapping technique: joins across systems, expressions, constants, and an aggregate with `GROUP BY`.
3. Run the pipeline and `verify.sql` once more: a full reload can be repeated without duplicates.

```sql
SELECT id, Name, ContactPerson, CreditLimit FROM dwh.Customer ORDER BY id;
-- 1    Anderson Juice Bar   Thomas Anderson   1000.00   from JuiceERP + PreciseFinance
-- 101  Green Grocers BV     Eva de Vries      2500.00   from OptimalERP + PreciseFinance
-- ...
```

## 7. Make a change

Change a mapping in CrossModel, generate again, check the diff, redeploy the changed files and run the pipeline. A new mapping automatically gets its view, its place in the load procedure of its target table, and the pipeline activities it depends on.

## Troubleshooting

The README of the example has a troubleshooting table. The most common issues:

- **The query editor gives a syntax error near `GO`:** run the scripts from VS Code (MSSQL extension) or SSMS, connected to the Warehouse's SQL connection string.
- **The pipeline shows no connection after Edit JSON:** a placeholder was not replaced, or the connection blocks need to match your Fabric version. The README explains how to copy them from an activity you create in the editor.
- **A load fails with a conversion error:** a seed value doesn't match the model datatype. Use `yyyy-MM-dd` for dates and `.` as the decimal separator. The previous data is kept.
