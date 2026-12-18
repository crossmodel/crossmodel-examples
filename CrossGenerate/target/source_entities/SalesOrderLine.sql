DROP TABLE IF EXISTS SourceVault.SalesOrderLine;
GO

CREATE TABLE SourceVault.SalesOrderLine (
    SalesOrderID INT NOT NULL,
    ProductID INT NOT NULL,
    ItemPrice DECIMAL(18, 2),
    Quantity INT,
    LineAmt DECIMAL(18, 2),
    CONSTRAINT pk_SalesOrderLine PRIMARY KEY (SalesOrderID, ProductID)
);
GO
