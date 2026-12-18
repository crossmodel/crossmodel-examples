DROP TABLE IF EXISTS SourceVault.DigitalProduct;
GO

CREATE TABLE SourceVault.DigitalProduct (
    ProductID INT,
    EANCode VARCHAR(MAX),
    Description VARCHAR(MAX),
    ItemPrice DECIMAL(18, 2),
    ActivationURL VARCHAR(MAX),
    ExpirationPeriodInDays INT
);
GO
