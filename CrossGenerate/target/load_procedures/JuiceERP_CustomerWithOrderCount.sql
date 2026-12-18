CREATE OR ALTER PROCEDURE dwh.load_CustomerWithOrderCount
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRANSACTION;

    TRUNCATE TABLE dwh.CustomerWithOrderCount;

    INSERT INTO dwh.CustomerWithOrderCount (
        Customer_ID,
        OrderCount
    )
    SELECT
        Customer_ID,
        OrderCount
    FROM dwh.src_CustomerWithOrderCount;

    COMMIT TRANSACTION;
END
GO
