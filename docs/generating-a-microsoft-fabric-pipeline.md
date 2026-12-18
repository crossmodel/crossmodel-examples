# Generating a Microsoft Fabric pipeline

This how-to takes the BrightGreen example from model to loaded data warehouse on Microsoft Fabric. You generate the code in CrossModel, deploy it to a Fabric SQL database, and run a Fabric Data pipeline that loads the source tables and then the DWH tables.

**You will end up with:**

- `SourceVault.Customer` and `SourceVault.SalesOrder` loaded from seed files
- `dwh.CustomerWithOrderCount`: every customer with the number of orders they placed
- `dwh.OrderWithCustomerData`: every order with the full name of its customer

For template details and the architecture, see the [README](../README.md).

## Before you start

- A CrossModel workspace with the `wip/code-generation/fabric` branch of the examples repository cloned.
- A Microsoft Fabric workspace (a [free trial](https://www.microsoft.com/en-us/microsoft-fabric/getting-started) works) containing:
  - a **Lakehouse**, for the seed files
  - a **SQL database**. Not a Warehouse: see *Target platform* in the README.
  - an empty **Data pipeline**

## Part 1: Prepare the pipeline settings

1. In Fabric, open each item and copy its GUID from the browser URL:
   - workspace: `/groups/<workspaceId>/`
   - Lakehouse: `/lakehouses/<lakehouseGuid>`
   - SQL database: `/sqldatabases/<sqlDatasetGuid>`
   - Data pipeline: `/pipelines/<pipelineGuid>`
2. Find the **connection id** of the SQL database:
   1. In the empty pipeline, add a temporary **Copy data** activity.
   2. Set its destination to the SQL database.
   3. Open **Edit JSON** (`{}`) and copy `externalReferences.connection`.
   4. Delete the temporary activity.
3. In CrossModel, open `CrossGenerate/template/pipeline.json`. Paste the values into the `CONNECTION SETTINGS` block: `workspaceId`, `lakehouseGuid`, `sqlDatasetGuid`, `sqlExternalConnectionId` and `pipelineGuid`.

## Part 2: Generate the code in CrossModel

Open the CrossGenerate panel: **View** menu, the icon in the right bar, or `Ctrl+Shift+P` → *CrossGenerate*. For every row in the table below:

1. Set **Model Object** (Type, data model, Object).
2. Set **Template Engine** to **Nunjucks**.
3. Set **Template** to the file shown. Leave *Use inline template* unchecked.
4. Fill in **Output Filename** and **Output Directory**.
5. Click **Preview** and check the result, then click **Generate**.

| # | Type | Data model / Object | Template (`CrossGenerate/template/`) | Output Filename | Output Directory |
| --- | --- | --- | --- | --- | --- |
| 1 | Logical Entity | JuiceERP / All Entities | `source_entity_model.sql` | `{{ entity.name }}.sql` | `CrossGenerate/target/source_entities` |
| 2 | Logical Entity | PreciseFinance / All Entities | `source_entity_model.sql` | `{{ entity.name }}.sql` | `CrossGenerate/target/source_entities` |
| 3 | Logical Entity | ExampleDwh / All Entities | `dwh_entity_model.sql` | `{{ entity.name }}.sql` | `CrossGenerate/target/dwh_entities` |
| 4 | Mapping | All Mappings | `entity_mapping.sql` | `{{ mapping.id }}.sql` | `CrossGenerate/target/entity_mappings` |
| 5 | Mapping | All Mappings | `load_procedure.sql` | `{{ mapping.id }}.sql` | `CrossGenerate/target/load_procedures` |
| 6 | Logical Entity | JuiceERP / All Entities | `empty_seed.csv` | `seed_{{ entity.id \| lower }}.csv` | `CrossGenerate/target/seeds` |
| 7 | Logical Entity | PreciseFinance / All Entities | `empty_seed.csv` | `seed_{{ entity.id \| lower }}.csv` | `CrossGenerate/target/seeds` |
| 8 | Data Model | ExampleDwh | `pipeline.json` | `pipeline.json` | `CrossGenerate/target` |

> Always pick the data model for rows 1–3, 6 and 7. If **All Entities** covers all data models, the DWH entities end up in `SourceVault` as well.

### Check the generated code

The committed `CrossGenerate/target/` folder is the expected output. After generating, run `git status` and `git diff CrossGenerate/target`:

- If you changed nothing but the connection settings, only `pipeline.json` differs, and only in the GUIDs. Whitespace-only differences elsewhere are fine.
- Check these in the Preview or the diff:
  - **Row 1:** `SalesOrderLine.sql` has `PRIMARY KEY (SalesOrderID, ProductID)`.
  - **Rows 1–3:** no file contains `DECIMAL(, )`. Decimals without precision become `DECIMAL(18, 2)`.
  - **Row 3:** `CustomerWithOrderCount.sql` has `Customer_ID VARCHAR(255) NOT NULL`. `OrderWithCustomerData.sql` has `CustomerName VARCHAR(250)`.
  - **Row 4:** `JuiceERP_CustomerWithOrderCount.sql` ends with `GROUP BY Customer.CustomerID`. `OrderWithCustomerDataMapping.sql` has no `GROUP BY`.
  - **Row 5:** each procedure does `TRUNCATE TABLE` and then `INSERT` inside a transaction.
  - **Row 8:** `pipeline.json` contains six activities: `staging_salesorder`, `load_salesorder`, `staging_customer`, `load_customer`, `dwh_load_orderwithcustomerdata` and `dwh_load_customerwithordercount`. The two `load_*` sinks have a `TRUNCATE TABLE` pre-copy script.
- There must be no `source_entities/CustomerWithOrderCount.sql` or `source_entities/OrderWithCustomerData.sql`.

### Test a template change

To check that the templates follow the model, change the model and look at the Preview. Undo the change afterwards.

- **Aggregation:** in mapping `OrderWithCustomerDataMapping`, give `CustomerName` the expression `MAX(CONCAT_WS(' ', Customer.FirstName, Customer.LastName))`. The row 4 Preview now ends with `GROUP BY SalesOrder.SalesOrderID, SalesOrder.OrderDate`.
- **Datatypes:** give `SalesOrderLine.ItemPrice` a precision of 10 and a scale of 4. The row 1 Preview shows `ItemPrice DECIMAL(10, 4)`.
- **Pipeline:** add a mapping to ExampleDwh that uses `JuiceERP.Product`. The row 8 Preview gets `staging_product`, `load_product` and a new `dwh_load_*` activity that depends on `load_product`.

Commit and push the generated files. They are the hand-off to the Fabric side.

## Part 3: Deploy to the Fabric SQL database

Open the SQL database in Fabric (**New query**) and run, in this order:

1. `Fabric/setup.sql`: creates the `staging`, `SourceVault` and `dwh` schemas.
2. All files in `CrossGenerate/target/source_entities/`.
3. All files in `CrossGenerate/target/dwh_entities/`.
4. All files in `CrossGenerate/target/entity_mappings/`. The views need the `SourceVault` tables.
5. All files in `CrossGenerate/target/load_procedures/`. The procedures need the views and the `dwh` tables.

Every script can be run again. The table scripts drop and recreate their table, so after changing a table, run the pipeline again.

## Part 4: Load the pipeline and the seed data

1. Open the Data pipeline, click **Edit JSON** (`{}`), replace the content with `CrossGenerate/target/pipeline.json`, and click **OK**. The canvas shows two copy chains that both lead into the two stored procedure activities.
2. In the Lakehouse, create the folder `Files/seeds` and upload `Fabric/seeds/seed_customer.csv` and `Fabric/seeds/seed_salesorder.csv`. Use the empty files in `CrossGenerate/target/seeds/` as a starting point for other entities.

## Part 5: Run and verify

1. **Run** the pipeline. All six activities should succeed.
2. Check the result in the SQL database:

```sql
SELECT * FROM dwh.CustomerWithOrderCount ORDER BY Customer_ID;
-- Customer_ID | OrderCount
-- 1           | 2
-- 2           | 1
-- 3           | 0        <- customer without orders, thanks to the LEFT JOIN

SELECT * FROM dwh.OrderWithCustomerData ORDER BY SalesOrderID;
-- SalesOrderID | Orderdate  | CustomerName
-- 1001         | 2026-01-15 | Thomas Anderson
-- 1002         | 2026-02-03 | Thomas Anderson
-- 1003         | 2026-02-20 | Adam Smith
```

3. **Run the pipeline a second time.** It must succeed again with the same row counts. This proves that the truncate and full reload work and that no primary key violation occurs.

## Troubleshooting

| Symptom | Cause and fix |
| --- | --- |
| `staging_*` fails: file not found | The seed file name must be `seed_<entity id in lowercase>.csv`, in `Files/seeds` of the Lakehouse set in `lakehouseGuid`. |
| `load_*` fails: conversion failed | A seed value doesn't match the model datatype. Use `yyyy-MM-dd` for dates and `.` as the decimal separator. |
| `load_*` fails: invalid object name `SourceVault.<Entity>` | The table DDL was not deployed (Part 3, step 2). |
| `dwh_load_*` shows no connection after **Edit JSON** | Add a **Stored procedure** activity in the pipeline editor, select the SQL database, and open **Edit JSON**. Copy that activity's connection block into the `dwh_load_*` activity of `CrossGenerate/template/pipeline.json` (in the template, it comes from the `sqlConnection` macro), then generate again. |
| `dwh_load_*` fails: could not find stored procedure | Part 3, step 5 was skipped, or it ran before the views existed. |
| A view fails: column is invalid in the select list | An aggregate function in an expression was not detected. Add it to `aggregateFunctions` in `entity_mapping.sql`. |
| A new mapping is missing from the pipeline | The pipeline is generated per data model. Generate row 8 again for the data model that contains the mapping. |
