-- One-time setup of the Fabric SQL database: creates the schemas used by the generated code.
-- Safe to re-run: a schema is only created when it does not exist yet.

IF SCHEMA_ID(N'staging') IS NULL EXEC(N'CREATE SCHEMA staging');
GO

IF SCHEMA_ID(N'SourceVault') IS NULL EXEC(N'CREATE SCHEMA SourceVault');
GO

IF SCHEMA_ID(N'dwh') IS NULL EXEC(N'CREATE SCHEMA dwh');
GO
