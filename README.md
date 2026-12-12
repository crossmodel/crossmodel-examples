# BrightGreen Example

BrightGreen is a sample CrossModel workspace that demonstrates data modeling across multiple source systems and a data warehouse layer.

## This branch: `examples/data-modeling/relational`

The finished workspace of the CrossModel knowledge base's relational modeling tutorial. In
CrossModel, clone it from the welcome page under **Tutorials & Examples**:
`examples` -> `data-modeling` -> `relational`.

It adds one data model to `BrightGreen`, **Example DWH Database** (`Example_DWH_Database/`), of type
`relational`: the physical tables and view that implement part of the Example DWH logical model.

- **Tables:** `customer`, `sales_order`, each with columns, a primary key and an index; `customer` has a
  check constraint, `sales_order` a foreign key to `customer`
- **View:** `customer_order_totals`, orders and amount per customer
- **Diagram:** `Example_DWH_Database.diagram.rcm`
- **Lineage:** each table `realizes` its Example DWH entity, most columns their attribute, and the foreign key
  the `CustomerSalesOrder` relationship, through the data model's dependency on `example-dwh`

Relational files end in `.rcm`, against `.cm` for the logical tier and `.ccm` for the conceptual one.
Requires CrossModel v1.28.0 or later.

## Models

| Data Model | Location | Description |
|:-----------|:---------|:------------|
| **JuiceERP** | `Sources/JuiceERP/` | ERP source system with customers, products, sales orders and order lines |
| **PreciseFinance** | `Sources/PreciseFinance/` | Finance source system with debtors, invoices and invoice lines |
| **Example DWH** | `ExampleDwh/` | Data warehouse that consolidates data from JuiceERP and PreciseFinance via mappings |

### JuiceERP (`Sources/JuiceERP/`)

- **Entities:** `Customer`, `Product`, `DigitalProduct`, `PhysicalProduct`, `SalesOrder`, `SalesOrderLine`
- **Relationships:** `Customer_SalesOrder`, `SalesOrder_SalesOrderLine`, `Product_SalesOrderLine`
- **Diagrams:** `JuiceERP.diagram.cm`, `main.diagram.cm`

### PreciseFinance (`Sources/PreciseFinance/`)

- **Entities:** `Debtor`, `Invoice`, `InvoiceLine`
- **Relationships:** `FK_INVOICE_INVOICE_D_DEBTOR`, `FK_INVOICEL_INVOICELI_INVOICE`
- **Diagrams:** `PreciseFinance.diagram.cm`

### Example DWH (`ExampleDwh/`)

Depends on `JuiceERP` and `PreciseFinance`.

- **Entities:** `CustomerWithOrderCount`, `OrderWithCustomerData`
- **Mappings:** `JuiceERP_CustomerWithOrderCount`, `OrderWithCustomerDataMapping`
- **Diagrams:** `ExampleDwh.diagram.cm`

## Supporting Files

- `Wms-files/` contains a WMS schema (`wms-schema.sql`) and accompanying documentation (`wms-doc.pdf`) used for reverse-engineering exercises.

## Where to go from here

`BrightGreen` is the base every other branch builds on. The branches that add material
to it are described in the CrossModel knowledge base:

- **[Tutorials](https://www.crossmodel.io/knowledgebase/tutorials/)** — step-by-step, starting from a `tutorials/…` branch
- **[Examples](https://www.crossmodel.io/knowledgebase/examples/)** — finished workspaces on the `examples/…` branches

In CrossModel you can clone any of them from the welcome page under
**Tutorials & Examples**, without needing the repository URL.
