DROP TABLE IF EXISTS dwh.OrderWithCustomerData;
GO

CREATE TABLE dwh.OrderWithCustomerData (
    SalesOrderID INT NOT NULL,
    Orderdate DATE,
    CustomerName VARCHAR(250),
    CONSTRAINT pk_OrderWithCustomerData PRIMARY KEY (SalesOrderID)
);
GO
