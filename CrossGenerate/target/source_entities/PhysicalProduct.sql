DROP TABLE IF EXISTS SourceVault.PhysicalProduct;
GO

CREATE TABLE SourceVault.PhysicalProduct (
    ProductID INT NOT NULL,
    EANCode VARCHAR(13),
    Description VARCHAR(255),
    ItemPrice DECIMAL(8, 2),
    WidthInCm INT,
    LengthInCm INT,
    HeightInCm INT,
    WeightInKG DECIMAL(18, 2),
    CONSTRAINT pk_PhysicalProduct PRIMARY KEY (ProductID)
);
GO
