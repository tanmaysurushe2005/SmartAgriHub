-- =============================================================
-- SmartAgriHub — schema.sql
-- Farmer Soil Intelligence & Market Linkage System
-- DBMS Course Project | Phase 1 — Database Design & Schema
-- =============================================================
-- Run this file FIRST in MySQL Workbench to create the database
-- and all tables with proper constraints.
-- =============================================================

-- ─────────────────────────────────────────────────────────────
-- 1. CREATE DATABASE
-- ─────────────────────────────────────────────────────────────
CREATE DATABASE IF NOT EXISTS smartagrihub;
USE smartagrihub;

-- ─────────────────────────────────────────────────────────────
-- 2. DROP EXISTING TABLES (in reverse FK order for clean reruns)
-- ─────────────────────────────────────────────────────────────
DROP TABLE IF EXISTS OrderLog;
DROP TABLE IF EXISTS Orders;
DROP TABLE IF EXISTS Products;
DROP TABLE IF EXISTS Buyers;
DROP TABLE IF EXISTS SoilReports;
DROP TABLE IF EXISTS Crops;
DROP TABLE IF EXISTS LandDetails;
DROP TABLE IF EXISTS Farmers;

-- =============================================================
-- TABLE 1: Farmers                          [Owner: Member 1]
-- Stores registered farmer information.
-- =============================================================
CREATE TABLE Farmers (
    FarmerID      INT            AUTO_INCREMENT PRIMARY KEY,
    Name          VARCHAR(100)   NOT NULL,
    Location      VARCHAR(150)   NOT NULL,
    Contact       VARCHAR(15)    NOT NULL,
    Email         VARCHAR(100),
    AadhaarNo     VARCHAR(12)    UNIQUE,
    DateOfBirth   DATE,
    RegDate       DATE           NOT NULL DEFAULT (CURRENT_DATE),

    -- Constraints
    CONSTRAINT chk_farmer_contact CHECK (LENGTH(Contact) >= 10)
);

-- =============================================================
-- TABLE 2: LandDetails                      [Owner: Member 1]
-- Each farmer can own multiple land parcels.
-- =============================================================
CREATE TABLE LandDetails (
    LandID         INT            AUTO_INCREMENT PRIMARY KEY,
    FarmerID       INT            NOT NULL,
    AreaInAcres    DECIMAL(6,2)   NOT NULL,
    Village        VARCHAR(100)   NOT NULL,
    District       VARCHAR(100)   NOT NULL,
    State          VARCHAR(100)   NOT NULL DEFAULT 'Karnataka',
    SoilType       ENUM('Red', 'Black', 'Alluvial', 'Laterite', 'Sandy', 'Clay', 'Loamy') 
                                  NOT NULL DEFAULT 'Alluvial',
    IrrigationType ENUM('Rainfed', 'Canal', 'Borewell', 'Drip', 'Sprinkler') 
                                  NOT NULL DEFAULT 'Rainfed',

    -- Foreign Keys
    CONSTRAINT fk_land_farmer 
        FOREIGN KEY (FarmerID) REFERENCES Farmers(FarmerID)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- =============================================================
-- TABLE 3: Crops                            [Owner: Member 2]
-- Master list of crops with ideal NPK ranges for matching
-- against soil reports (used by RecommendCrop function).
-- =============================================================
CREATE TABLE Crops (
    CropID          INT            AUTO_INCREMENT PRIMARY KEY,
    Name            VARCHAR(80)    NOT NULL UNIQUE,
    Season          ENUM('Kharif', 'Rabi', 'Zaid', 'All Season') 
                                   NOT NULL,
    MinNitrogen     DECIMAL(5,2)   NOT NULL,
    MaxNitrogen     DECIMAL(5,2)   NOT NULL,
    MinPhosphorus   DECIMAL(5,2)   NOT NULL,
    MaxPhosphorus   DECIMAL(5,2)   NOT NULL,
    MinPotassium    DECIMAL(5,2)   NOT NULL,
    MaxPotassium    DECIMAL(5,2)   NOT NULL,
    BasePrice       DECIMAL(10,2)  NOT NULL COMMENT 'MSP per quintal in ₹',

    -- Constraints
    CONSTRAINT chk_crop_nitrogen   CHECK (MinNitrogen   <= MaxNitrogen),
    CONSTRAINT chk_crop_phosphorus CHECK (MinPhosphorus <= MaxPhosphorus),
    CONSTRAINT chk_crop_potassium  CHECK (MinPotassium  <= MaxPotassium),
    CONSTRAINT chk_crop_price      CHECK (BasePrice > 0)
);

-- =============================================================
-- TABLE 4: SoilReports                      [Owner: Member 2]
-- Soil test results for a specific land parcel.
-- NPK values are compared against Crops table for recommendations.
-- =============================================================
CREATE TABLE SoilReports (
    ReportID       INT            AUTO_INCREMENT PRIMARY KEY,
    LandID         INT            NOT NULL,
    Nitrogen       DECIMAL(5,2)   NOT NULL COMMENT 'kg/ha',
    Phosphorus     DECIMAL(5,2)   NOT NULL COMMENT 'kg/ha',
    Potassium      DECIMAL(5,2)   NOT NULL COMMENT 'kg/ha',
    pH             DECIMAL(3,1)   NOT NULL COMMENT 'Soil pH (0-14)',
    OrganicCarbon  DECIMAL(4,2)   COMMENT 'Percentage',
    TestDate       DATE           NOT NULL DEFAULT (CURRENT_DATE),

    -- Foreign Keys
    CONSTRAINT fk_soil_land
        FOREIGN KEY (LandID) REFERENCES LandDetails(LandID)
        ON DELETE CASCADE ON UPDATE CASCADE,

    -- Constraints
    CONSTRAINT chk_soil_ph CHECK (pH BETWEEN 0 AND 14),
    CONSTRAINT chk_soil_npk CHECK (Nitrogen >= 0 AND Phosphorus >= 0 AND Potassium >= 0)
);

-- =============================================================
-- TABLE 5: Buyers                           [Owner: Member 3]
-- Registered buyers/traders who purchase crops from farmers.
-- =============================================================
CREATE TABLE Buyers (
    BuyerID       INT            AUTO_INCREMENT PRIMARY KEY,
    Name          VARCHAR(100)   NOT NULL,
    Location      VARCHAR(150)   NOT NULL,
    Contact       VARCHAR(15)    NOT NULL,
    Email         VARCHAR(100),
    CompanyName   VARCHAR(150),
    BuyerType     ENUM('Wholesaler', 'Retailer', 'Government', 'Exporter') 
                                 NOT NULL DEFAULT 'Wholesaler',
    RegDate       DATE           NOT NULL DEFAULT (CURRENT_DATE),

    -- Constraints
    CONSTRAINT chk_buyer_contact CHECK (LENGTH(Contact) >= 10)
);

-- =============================================================
-- TABLE 6: Products                         [Owner: Member 3]
-- Links what crop a farmer is selling from which land.
-- Acts as the inventory/listing that buyers can order from.
-- =============================================================
CREATE TABLE Products (
    ProductID      INT            AUTO_INCREMENT PRIMARY KEY,
    FarmerID       INT            NOT NULL,
    CropID         INT            NOT NULL,
    LandID         INT            NOT NULL,
    QuantityKg     DECIMAL(10,2)  NOT NULL COMMENT 'Available quantity in kg',
    PricePerKg     DECIMAL(8,2)   NOT NULL,
    ListingDate    DATE           NOT NULL DEFAULT (CURRENT_DATE),
    Status         ENUM('Available', 'Sold', 'Expired') 
                                  NOT NULL DEFAULT 'Available',

    -- Foreign Keys
    CONSTRAINT fk_product_farmer
        FOREIGN KEY (FarmerID) REFERENCES Farmers(FarmerID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_product_crop
        FOREIGN KEY (CropID) REFERENCES Crops(CropID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_product_land
        FOREIGN KEY (LandID) REFERENCES LandDetails(LandID)
        ON DELETE CASCADE ON UPDATE CASCADE,

    -- Constraints
    CONSTRAINT chk_product_qty   CHECK (QuantityKg > 0),
    CONSTRAINT chk_product_price CHECK (PricePerKg > 0)
);

-- =============================================================
-- TABLE 7: Orders                           [Owner: Member 3]
-- Records crop purchase transactions between farmers and buyers.
-- Referenced by PL/SQL: GenerateOrder procedure, triggers.
-- =============================================================
CREATE TABLE Orders (
    OrderID        INT            AUTO_INCREMENT PRIMARY KEY,
    FarmerID       INT            NOT NULL,
    BuyerID        INT            NOT NULL,
    CropID         INT            NOT NULL,
    Quantity       DECIMAL(10,2)  NOT NULL COMMENT 'Quantity in kg',
    Price          DECIMAL(12,2)  NOT NULL COMMENT 'Total price in ₹',
    OrderDate      DATE           NOT NULL DEFAULT (CURRENT_DATE),
    Status         ENUM('Pending', 'Confirmed', 'Shipped', 'Delivered', 'Cancelled') 
                                  NOT NULL DEFAULT 'Pending',

    -- Foreign Keys
    CONSTRAINT fk_order_farmer
        FOREIGN KEY (FarmerID) REFERENCES Farmers(FarmerID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_order_buyer
        FOREIGN KEY (BuyerID) REFERENCES Buyers(BuyerID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_order_crop
        FOREIGN KEY (CropID) REFERENCES Crops(CropID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    -- Constraints
    CONSTRAINT chk_order_qty   CHECK (Quantity > 0),
    CONSTRAINT chk_order_price CHECK (Price > 0)
);

-- =============================================================
-- TABLE 8: OrderLog                         [Owner: Member 4]
-- Audit table populated by AFTER INSERT trigger on Orders.
-- Tracks every new order for auditing purposes.
-- =============================================================
CREATE TABLE OrderLog (
    LogID          INT            AUTO_INCREMENT PRIMARY KEY,
    OrderID        INT            NOT NULL,
    FarmerID       INT            NOT NULL,
    BuyerID        INT            NOT NULL,
    CropID         INT            NOT NULL,
    Price          DECIMAL(12,2)  NOT NULL,
    LogTimestamp   DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Action         VARCHAR(20)    NOT NULL DEFAULT 'INSERT'
);

-- =============================================================
-- VERIFICATION: Show all created tables
-- =============================================================
SHOW TABLES;

-- =============================================================
-- End of schema.sql
-- Total tables: 8
--   Core (6):  Farmers, LandDetails, Crops, SoilReports, Buyers, Orders
--   Support:   Products (inventory listing), OrderLog (audit trail)
--
-- FK Relationships:
--   LandDetails.FarmerID    → Farmers.FarmerID
--   SoilReports.LandID      → LandDetails.LandID
--   Products.FarmerID       → Farmers.FarmerID
--   Products.CropID         → Crops.CropID
--   Products.LandID         → LandDetails.LandID
--   Orders.FarmerID         → Farmers.FarmerID
--   Orders.BuyerID          → Buyers.BuyerID
--   Orders.CropID           → Crops.CropID
-- =============================================================
