DROP TABLE IF EXISTS SourceVault.DigitalProduct;
GO

CREATE TABLE SourceVault.DigitalProduct (
    ProductID INT NOT NULL,
    EANCode VARCHAR(13),
    Description VARCHAR(255),
    ItemPrice DECIMAL(8, 2),
    ActivationURL VARCHAR(MAX),
    ExpirationPeriodInDays INT,
    CONSTRAINT pk_DigitalProduct PRIMARY KEY (ProductID)
);
GO
