-- ===============================================

-- Create Database abd Schemas

-- ==================================================
-- Script Purpose
--   This script creates a new databse named as 'DataWarehouse' after checking if it already exists.
--   If the Database exists, it is dropped and recreated. Additionally, the script sets up three schemas within the database: 'bronze','silver','gold'.


-- Warning:
--   Running this script will drop the entire 'DataWarehouse' database if it exists.
--   All data in the database will be permanently deleted. Proceed with caution and ensure proper backups before running the script.
Use master;
GO

-- Drop and recreate the 'DataWarehouse' database

IF EXISTS (SELECT 1 FROM sys.databases WHERE name='DataWarehouse')
BEGIN
  ALTER DATABASE DataWarehouse SET SINGLE USER WITH ROLLBACK IMMEDIATE;
  DROP DATABASE DataWarehouse;
END;
GO

-- Create the 'DataWarehouse' database
CREATE DATABASE DataWarehouse;
GO

USE DataWarehouse;
GO

-- Create Schemas
CREATE SCHEMA bronze;
Go
CREATE SCHEMA silver;
Go
CREATE SCHEMA gold;
Go



















