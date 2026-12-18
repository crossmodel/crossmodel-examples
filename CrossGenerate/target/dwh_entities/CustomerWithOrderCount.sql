DROP TABLE IF EXISTS dwh.CustomerWithOrderCount;
GO

CREATE TABLE dwh.CustomerWithOrderCount (
    Customer_ID VARCHAR(255) NOT NULL,
    OrderCount INT,
    CONSTRAINT pk_CustomerWithOrderCount PRIMARY KEY (Customer_ID)
);
GO
