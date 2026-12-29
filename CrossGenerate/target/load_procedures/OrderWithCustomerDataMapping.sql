CREATE OR ALTER PROCEDURE dwh.load_OrderWithCustomerData
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRANSACTION;

    TRUNCATE TABLE dwh.OrderWithCustomerData;

    INSERT INTO dwh.OrderWithCustomerData (
        SalesOrderID,
        Orderdate,
        CustomerName
    )
    SELECT
        SalesOrderID,
        Orderdate,
        CustomerName
    FROM dwh.src_OrderWithCustomerData;

    COMMIT TRANSACTION;
END
GO
