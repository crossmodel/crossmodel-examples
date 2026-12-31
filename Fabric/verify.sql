-- Functional test of the Fabric Warehouse example. Run it in the Warehouse after the pipeline has run.
-- It returns two result sets, each with one row per check (PASS or FAIL) and a summary row that is PASS only when every check passes:
--   1. DEPLOY CHECKS: the generated objects exist.
--   2. DATA CHECKS: the pipeline loaded every layer and the mapping logic gives the expected values.
-- They are two statements because the Warehouse can't combine system views (sys.*) and user tables in one query.
-- The expected values belong to the example seed files in Fabric/seeds: change them when you change the seeds.
-- It only reads, so it can be run as often as you like.

-- 1. Deployment: the schemas and the generated objects exist
WITH checks (seq, area, check_name, expected, actual) AS (
    SELECT 101, 'deploy', 'schemas staging, SourceVault, dwh (Fabric/setup.sql)', '3',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM sys.schemas WHERE name IN ('staging', 'SourceVault', 'dwh'))
    UNION ALL SELECT 102, 'deploy', 'staging tables (target/source/*.sql)', '19',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM sys.tables WHERE schema_id = SCHEMA_ID('staging'))
    UNION ALL SELECT 103, 'deploy', 'SourceVault tables (target/source/*.sql)', '19',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM sys.tables WHERE schema_id = SCHEMA_ID('SourceVault'))
    UNION ALL SELECT 104, 'deploy', 'SourceVault load procedures (target/source/*.sql)', '19',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM sys.procedures WHERE schema_id = SCHEMA_ID('SourceVault'))
    UNION ALL SELECT 105, 'deploy', 'dwh tables (target/dwh/tables.sql)', '5',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM sys.tables WHERE schema_id = SCHEMA_ID('dwh'))
    UNION ALL SELECT 106, 'deploy', 'dwh views, one per mapping (target/dwh/views.sql)', '9',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM sys.views WHERE schema_id = SCHEMA_ID('dwh'))
    UNION ALL SELECT 107, 'deploy', 'dwh load procedures (target/dwh/load_procedures.sql)', '5',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM sys.procedures WHERE schema_id = SCHEMA_ID('dwh'))
)
SELECT seq, area, check_name, expected, actual,
       CASE WHEN actual = expected THEN 'PASS' ELSE 'FAIL' END AS status
FROM checks
UNION ALL
SELECT 199, 'summary', 'DEPLOY CHECKS', CAST(COUNT(*) AS VARCHAR(50)) + ' checks',
       CAST(SUM(CASE WHEN actual = expected THEN 1 ELSE 0 END) AS VARCHAR(50)) + ' passed',
       CASE WHEN SUM(CASE WHEN actual = expected THEN 0 ELSE 1 END) = 0 THEN 'PASS' ELSE 'FAIL' END
FROM checks
ORDER BY seq;

-- 2. Data: the result of the pipeline run
WITH checks (seq, area, check_name, expected, actual) AS (

    -- Pipeline copy_* and load_* activities: seed file -> staging -> SourceVault, one row per seed line
    SELECT 201, 'source', 'SourceVault.JuiceERP_Customer rows', '3',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM SourceVault.JuiceERP_Customer)
    UNION ALL SELECT 202, 'source', 'SourceVault.JuiceERP_Product rows', '3',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM SourceVault.JuiceERP_Product)
    UNION ALL SELECT 203, 'source', 'SourceVault.JuiceERP_SalesOrder rows', '3',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM SourceVault.JuiceERP_SalesOrder)
    UNION ALL SELECT 204, 'source', 'SourceVault.JuiceERP_SalesOrderLine rows', '4',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM SourceVault.JuiceERP_SalesOrderLine)
    UNION ALL SELECT 205, 'source', 'SourceVault.PreciseFinance_DEBTOR rows', '4',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM SourceVault.PreciseFinance_DEBTOR)
    UNION ALL SELECT 206, 'source', 'SourceVault.OptimalERP_Customer rows', '2',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM SourceVault.OptimalERP_Customer)
    UNION ALL SELECT 207, 'source', 'SourceVault.OptimalERP_Product rows', '2',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM SourceVault.OptimalERP_Product)
    UNION ALL SELECT 208, 'source', 'SourceVault.OptimalERP_SalesOrder rows', '2',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM SourceVault.OptimalERP_SalesOrder)
    UNION ALL SELECT 209, 'source', 'SourceVault.OptimalERP_OrderLine rows', '3',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM SourceVault.OptimalERP_OrderLine)
    UNION ALL SELECT 210, 'source', 'SourceVault.OptimalERP_Warehouse rows', '2',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM SourceVault.OptimalERP_Warehouse)
    UNION ALL SELECT 211, 'source', 'text seed value typed as DATE (JuiceERP customer 1)', '1971-09-13',
           (SELECT CONVERT(VARCHAR(50), DateOfBirth, 23) FROM SourceVault.JuiceERP_Customer WHERE CustomerID = 1)
    UNION ALL SELECT 212, 'source', 'empty seed value loaded as NULL (OptimalERP customer 102 State)', 'NULL',
           (SELECT ISNULL(State, 'NULL') FROM SourceVault.OptimalERP_Customer WHERE id = 102)

    -- Pipeline dwh_load_* activities: every dwh table holds the rows of all its mapping views
    UNION ALL SELECT 301, 'dwh', 'dwh.Customer rows = JuiceERP (3) + OptimalERP (2)', '5',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM dwh.Customer)
    UNION ALL SELECT 302, 'dwh', 'dwh.Product rows = JuiceERP (3) + OptimalERP (2)', '5',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM dwh.Product)
    UNION ALL SELECT 303, 'dwh', 'dwh.SalesOrder rows = JuiceERP (3) + OptimalERP (2)', '5',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM dwh.SalesOrder)
    UNION ALL SELECT 304, 'dwh', 'dwh.SalesOrderLine rows = JuiceERP (4) + OptimalERP (3)', '7',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM dwh.SalesOrderLine)
    UNION ALL SELECT 305, 'dwh', 'dwh.Warehouse rows = OptimalERP (2)', '2',
           (SELECT CAST(COUNT(*) AS VARCHAR(50)) FROM dwh.Warehouse)
    UNION ALL SELECT 306, 'dwh', 'dwh.Customer rows = rows of its 2 views', 'equal',
           (SELECT CASE WHEN (SELECT COUNT(*) FROM dwh.Customer)
                           = (SELECT COUNT(*) FROM dwh.src_Customer_JuiceERP_PreciseFinance)
                           + (SELECT COUNT(*) FROM dwh.src_Customer_OptimalERP_PreciseFinance)
                        THEN 'equal' ELSE 'different' END)
    UNION ALL SELECT 307, 'dwh', 'dwh.SalesOrderLine rows = rows of its 2 views', 'equal',
           (SELECT CASE WHEN (SELECT COUNT(*) FROM dwh.SalesOrderLine)
                           = (SELECT COUNT(*) FROM dwh.src_SalesOrderLine_JuiceERP)
                           + (SELECT COUNT(*) FROM dwh.src_SalesOrderLine_OptimalERP)
                        THEN 'equal' ELSE 'different' END)

    -- Keys: the Warehouse does not enforce primary keys, so duplicates must be checked
    UNION ALL SELECT 401, 'keys', 'dwh.Customer duplicate ids', '0',
           (SELECT CAST(COUNT(*) - COUNT(DISTINCT id) AS VARCHAR(50)) FROM dwh.Customer)
    UNION ALL SELECT 402, 'keys', 'dwh.Product duplicate ids', '0',
           (SELECT CAST(COUNT(*) - COUNT(DISTINCT id) AS VARCHAR(50)) FROM dwh.Product)
    UNION ALL SELECT 403, 'keys', 'dwh.SalesOrder duplicate ids', '0',
           (SELECT CAST(COUNT(*) - COUNT(DISTINCT id) AS VARCHAR(50)) FROM dwh.SalesOrder)
    UNION ALL SELECT 404, 'keys', 'dwh.SalesOrderLine duplicate ids', '0',
           (SELECT CAST(COUNT(*) - COUNT(DISTINCT id) AS VARCHAR(50)) FROM dwh.SalesOrderLine)
    UNION ALL SELECT 405, 'keys', 'dwh.Warehouse duplicate ids', '0',
           (SELECT CAST(COUNT(*) - COUNT(DISTINCT id) AS VARCHAR(50)) FROM dwh.Warehouse)

    -- Mapping logic: one value per technique used in the mappings
    UNION ALL SELECT 501, 'mapping', 'Customer 1 Name from PreciseFinance (join JuiceERP + PreciseFinance)', 'Anderson Juice Bar',
           (SELECT Name FROM dwh.Customer WHERE id = 1)
    UNION ALL SELECT 502, 'mapping', 'Customer 1 ContactPerson (expression FirstName + '' '' + LastName)', 'Thomas Anderson',
           (SELECT ContactPerson FROM dwh.Customer WHERE id = 1)
    UNION ALL SELECT 503, 'mapping', 'Customer 1 Phone (constant expression)', 'N/A',
           (SELECT Phone FROM dwh.Customer WHERE id = 1)
    UNION ALL SELECT 504, 'mapping', 'Customer 1 City (no source: NULL)', 'NULL',
           (SELECT ISNULL(City, 'NULL') FROM dwh.Customer WHERE id = 1)
    UNION ALL SELECT 505, 'mapping', 'Customer 101 CreditLimit (join OptimalERP + PreciseFinance on name)', '2500.00',
           (SELECT CAST(CreditLimit AS VARCHAR(50)) FROM dwh.Customer WHERE id = 101)
    UNION ALL SELECT 506, 'mapping', 'Customer 102 CreditLimit (left join without a debtor)', 'NULL',
           (SELECT ISNULL(CAST(CreditLimit AS VARCHAR(50)), 'NULL') FROM dwh.Customer WHERE id = 102)
    UNION ALL SELECT 507, 'mapping', 'SalesOrder 1001 TotalAmount (SUM over order lines, GROUP BY)', '16.00',
           (SELECT CAST(TotalAmount AS VARCHAR(50)) FROM dwh.SalesOrder WHERE id = 1001)
    UNION ALL SELECT 508, 'mapping', 'SalesOrder 2001 TotalAmount (from OptimalERP)', '81.50',
           (SELECT CAST(TotalAmount AS VARCHAR(50)) FROM dwh.SalesOrder WHERE id = 2001)
    UNION ALL SELECT 509, 'mapping', 'SalesOrderLine 1001012 LineTotal (key and amount expressions)', '6.00',
           (SELECT CAST(LineTotal AS VARCHAR(50)) FROM dwh.SalesOrderLine WHERE id = 1001012)
    UNION ALL SELECT 510, 'mapping', 'Product 11 Category (constant for JuiceERP)', 'Unknown',
           (SELECT Category FROM dwh.Product WHERE id = 11)
    UNION ALL SELECT 511, 'mapping', 'Product 202 WarehouseId (from OptimalERP)', '2',
           (SELECT CAST(WarehouseId AS VARCHAR(50)) FROM dwh.Product WHERE id = 202)
)
SELECT seq, area, check_name, expected, actual,
       CASE WHEN actual = expected THEN 'PASS' ELSE 'FAIL' END AS status
FROM checks
UNION ALL
SELECT 999, 'summary', 'DATA CHECKS', CAST(COUNT(*) AS VARCHAR(50)) + ' checks',
       CAST(SUM(CASE WHEN actual = expected THEN 1 ELSE 0 END) AS VARCHAR(50)) + ' passed',
       CASE WHEN SUM(CASE WHEN actual = expected THEN 0 ELSE 1 END) = 0 THEN 'PASS' ELSE 'FAIL' END
FROM checks
ORDER BY seq;
