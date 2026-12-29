DROP TABLE IF EXISTS SourceVault.SalesOrder;
GO

CREATE TABLE SourceVault.SalesOrder (
    SalesOrderID INT NOT NULL,
    OrderDate DATE,
    CustomerID INT,
    OrderStatus VARCHAR(MAX),
    CONSTRAINT pk_SalesOrder PRIMARY KEY (SalesOrderID)
);
GO
