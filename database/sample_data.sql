-- =============================================================
-- SmartAgriHub — sample_data.sql
-- Phase 2 — Sample Data Insertion
-- =============================================================
-- Run this AFTER schema.sql. All foreign keys are validated.
-- Data uses realistic Indian agriculture context.
-- =============================================================

USE smartagrihub;

-- ─────────────────────────────────────────────────────────────
-- TABLE 1: Farmers (8 rows)                 [Owner: Member 1]
-- Indian farmers from various states
-- ─────────────────────────────────────────────────────────────
INSERT INTO Farmers (Name, Location, Contact, Email, AadhaarNo, DateOfBirth, RegDate) VALUES
('Rajesh Kumar',      'Lucknow, UP',         '9876543210', 'rajesh.kumar@gmail.com',    '234567890123', '1985-03-15', '2025-01-10'),
('Sunita Devi',       'Patna, Bihar',         '9123456780', 'sunita.devi@gmail.com',     '345678901234', '1990-07-22', '2025-01-15'),
('Vikram Singh',      'Jaipur, Rajasthan',    '9988776655', 'vikram.singh@yahoo.com',    '456789012345', '1978-11-03', '2025-02-01'),
('Anita Patel',       'Ahmedabad, Gujarat',   '9871234560', 'anita.patel@gmail.com',     '567890123456', '1992-05-18', '2025-02-10'),
('Mahesh Reddy',      'Hyderabad, Telangana', '9765432100', 'mahesh.reddy@outlook.com',  '678901234567', '1983-09-25', '2025-02-20'),
('Kavitha Nair',      'Thrissur, Kerala',     '9654321098', 'kavitha.nair@gmail.com',    '789012345678', '1995-01-30', '2025-03-01'),
('Ramesh Yadav',      'Bhopal, MP',           '9543210987', 'ramesh.yadav@gmail.com',    '890123456789', '1980-12-12', '2025-03-05'),
('Priya Sharma',      'Indore, MP',           '9432109876', 'priya.sharma@yahoo.com',    '901234567890', '1988-06-08', '2025-03-10');

-- FarmerIDs: 1=Rajesh, 2=Sunita, 3=Vikram, 4=Anita, 5=Mahesh,
--            6=Kavitha, 7=Ramesh, 8=Priya

-- ─────────────────────────────────────────────────────────────
-- TABLE 2: LandDetails (8 rows)             [Owner: Member 1]
-- Each land parcel belongs to a farmer (FK: FarmerID)
-- ─────────────────────────────────────────────────────────────
INSERT INTO LandDetails (FarmerID, AreaInAcres, Village, District, State, SoilType, IrrigationType) VALUES
(1, 5.50,  'Bakshi Ka Talab',  'Lucknow',      'Uttar Pradesh',  'Alluvial', 'Canal'),
(1, 3.00,  'Malihabad',        'Lucknow',      'Uttar Pradesh',  'Alluvial', 'Borewell'),
(2, 4.25,  'Danapur',          'Patna',         'Bihar',          'Alluvial', 'Rainfed'),
(3, 8.00,  'Sanganer',         'Jaipur',        'Rajasthan',      'Sandy',    'Drip'),
(4, 6.75,  'Sanand',           'Ahmedabad',     'Gujarat',        'Black',    'Sprinkler'),
(5, 10.00, 'Shamshabad',       'Ranga Reddy',   'Telangana',      'Red',      'Borewell'),
(6, 2.50,  'Pattikkad',        'Thrissur',      'Kerala',         'Laterite', 'Rainfed'),
(7, 7.00,  'Berasia',          'Bhopal',        'Madhya Pradesh', 'Black',    'Canal');

-- LandIDs: 1=Rajesh-Bakshi, 2=Rajesh-Malihabad, 3=Sunita-Danapur,
--          4=Vikram-Sanganer, 5=Anita-Sanand, 6=Mahesh-Shamshabad,
--          7=Kavitha-Pattikkad, 8=Ramesh-Berasia

-- ─────────────────────────────────────────────────────────────
-- TABLE 3: Crops (10 rows)                  [Owner: Member 2]
-- Master crop data with ideal NPK ranges (kg/ha) for soil
-- matching. BasePrice is MSP per quintal in ₹.
-- ─────────────────────────────────────────────────────────────
INSERT INTO Crops (Name, Season, MinNitrogen, MaxNitrogen, MinPhosphorus, MaxPhosphorus, MinPotassium, MaxPotassium, BasePrice) VALUES
('Wheat',       'Rabi',       120.00, 150.00,  60.00,  80.00,  40.00,  60.00,  2275.00),
('Rice',        'Kharif',     100.00, 140.00,  50.00,  70.00,  50.00,  70.00,  2183.00),
('Sugarcane',   'Kharif',     150.00, 200.00,  80.00, 100.00,  60.00,  80.00,  3150.00),
('Cotton',      'Kharif',      80.00, 120.00,  40.00,  60.00,  40.00,  60.00,  6620.00),
('Maize',       'Kharif',     100.00, 130.00,  50.00,  65.00,  40.00,  55.00,  2090.00),
('Soybean',     'Kharif',      20.00,  40.00,  60.00,  80.00,  40.00,  60.00,  4600.00),
('Groundnut',   'Kharif',      15.00,  30.00,  40.00,  60.00,  45.00,  70.00,  6377.00),
('Mustard',     'Rabi',        80.00, 100.00,  40.00,  60.00,  30.00,  50.00,  5650.00),
('Jowar',       'Kharif',      60.00,  90.00,  30.00,  50.00,  30.00,  50.00,  3180.00),
('Bajra',       'Kharif',      50.00,  80.00,  25.00,  40.00,  25.00,  45.00,  2500.00);

-- CropIDs: 1=Wheat, 2=Rice, 3=Sugarcane, 4=Cotton, 5=Maize,
--          6=Soybean, 7=Groundnut, 8=Mustard, 9=Jowar, 10=Bajra

-- ─────────────────────────────────────────────────────────────
-- TABLE 4: SoilReports (8 rows)             [Owner: Member 2]
-- Soil test results per land parcel (FK: LandID)
-- NPK values chosen so that crop recommendation queries
-- return meaningful matches.
-- ─────────────────────────────────────────────────────────────
INSERT INTO SoilReports (LandID, Nitrogen, Phosphorus, Potassium, pH, OrganicCarbon, TestDate) VALUES
(1, 135.00,  65.00,  50.00, 7.2, 0.65, '2025-01-20'),   -- Matches Wheat, Rice
(2, 110.00,  55.00,  55.00, 6.8, 0.58, '2025-01-25'),   -- Matches Rice, Maize
(3, 125.00,  70.00,  48.00, 7.0, 0.72, '2025-02-05'),   -- Matches Wheat
(4,  85.00,  45.00,  42.00, 7.5, 0.40, '2025-02-15'),   -- Matches Cotton, Mustard
(5, 160.00,  90.00,  70.00, 6.5, 0.80, '2025-02-25'),   -- Matches Sugarcane
(6,  25.00,  55.00,  50.00, 5.8, 1.20, '2025-03-01'),   -- Matches Soybean, Groundnut
(7,  70.00,  35.00,  35.00, 6.2, 0.55, '2025-03-05'),   -- Matches Jowar, Bajra
(8, 155.00,  85.00,  65.00, 6.9, 0.75, '2025-03-10');   -- Matches Sugarcane, Wheat

-- ─────────────────────────────────────────────────────────────
-- TABLE 5: Buyers (6 rows)                  [Owner: Member 3]
-- Crop buyers / traders from across India
-- ─────────────────────────────────────────────────────────────
INSERT INTO Buyers (Name, Location, Contact, Email, CompanyName, BuyerType, RegDate) VALUES
('Amit Agarwal',      'Delhi',         '9111222333', 'amit.a@agrimart.in',       'AgriMart Trading Co.',     'Wholesaler',  '2025-01-05'),
('FCI Regional Office','Chandigarh',   '9222333444', 'fci.chandigarh@gov.in',    'Food Corporation of India','Government',  '2025-01-10'),
('Lakshmi Traders',   'Chennai',       '9333444555', 'lakshmi@traders.com',       'Lakshmi Agro Traders',     'Wholesaler',  '2025-01-20'),
('Green Export Ltd',  'Mumbai',        '9444555666', 'info@greenexport.com',      'Green Export Pvt Ltd',     'Exporter',    '2025-02-01'),
('Ramdev Kirana',     'Varanasi',      '9555666777', 'ramdev.kirana@gmail.com',   NULL,                       'Retailer',    '2025-02-15'),
('Nandi Agro Mills',  'Bangalore',     '9666777888', 'purchase@nandiagro.in',     'Nandi Agro Mills Pvt Ltd', 'Wholesaler',  '2025-03-01');

-- BuyerIDs: 1=Amit/AgriMart, 2=FCI, 3=Lakshmi, 4=GreenExport,
--           5=Ramdev, 6=Nandi

-- ─────────────────────────────────────────────────────────────
-- TABLE 6: Products (8 rows)                [Owner: Member 3]
-- Farmer crop listings — what each farmer is selling
-- (FK: FarmerID, CropID, LandID)
-- ─────────────────────────────────────────────────────────────
INSERT INTO Products (FarmerID, CropID, LandID, QuantityKg, PricePerKg, ListingDate, Status) VALUES
(1, 1, 1, 2500.00, 24.00, '2025-02-01', 'Available'),    -- Rajesh sells Wheat from Bakshi
(1, 2, 2, 1800.00, 23.00, '2025-02-05', 'Available'),    -- Rajesh sells Rice from Malihabad
(2, 2, 3, 3000.00, 22.50, '2025-02-10', 'Available'),    -- Sunita sells Rice from Danapur
(3, 4, 4, 1200.00, 68.00, '2025-02-20', 'Available'),    -- Vikram sells Cotton from Sanganer
(4, 3, 5, 5000.00, 35.00, '2025-03-01', 'Available'),    -- Anita sells Sugarcane from Sanand
(5, 3, 6, 4500.00, 34.00, '2025-03-05', 'Available'),    -- Mahesh sells Sugarcane from Shamshabad
(6, 7, 7, 800.00,  70.00, '2025-03-08', 'Sold'),         -- Kavitha sells Groundnut from Pattikkad
(7, 1, 8, 3200.00, 25.00, '2025-03-12', 'Available');    -- Ramesh sells Wheat from Berasia

-- ─────────────────────────────────────────────────────────────
-- TABLE 7: Orders (12 rows)                 [Owner: Member 3]
-- Purchase transactions (FK: FarmerID, BuyerID, CropID)
-- ─────────────────────────────────────────────────────────────
INSERT INTO Orders (FarmerID, BuyerID, CropID, Quantity, Price, OrderDate, Status) VALUES
(1, 1, 1, 500.00,  12000.00,  '2025-02-10', 'Delivered'),    -- Rajesh → AgriMart, Wheat
(1, 2, 1, 1000.00, 24000.00,  '2025-02-15', 'Delivered'),    -- Rajesh → FCI, Wheat
(2, 2, 2, 800.00,  18000.00,  '2025-02-18', 'Delivered'),    -- Sunita → FCI, Rice
(2, 3, 2, 600.00,  13500.00,  '2025-02-22', 'Shipped'),      -- Sunita → Lakshmi, Rice
(3, 4, 4, 400.00,  27200.00,  '2025-03-01', 'Confirmed'),    -- Vikram → GreenExport, Cotton
(4, 1, 3, 2000.00, 70000.00,  '2025-03-05', 'Delivered'),    -- Anita → AgriMart, Sugarcane
(4, 6, 3, 1500.00, 52500.00,  '2025-03-08', 'Shipped'),      -- Anita → Nandi, Sugarcane
(5, 3, 3, 1000.00, 34000.00,  '2025-03-10', 'Confirmed'),    -- Mahesh → Lakshmi, Sugarcane
(6, 5, 7, 800.00,  56000.00,  '2025-03-12', 'Delivered'),    -- Kavitha → Ramdev, Groundnut
(7, 2, 1, 1500.00, 37500.00,  '2025-03-15', 'Delivered'),    -- Ramesh → FCI, Wheat
(1, 5, 2, 300.00,  6900.00,   '2025-03-18', 'Pending'),      -- Rajesh → Ramdev, Rice
(5, 6, 3, 2000.00, 68000.00,  '2025-03-20', 'Pending');      -- Mahesh → Nandi, Sugarcane

-- ─────────────────────────────────────────────────────────────
-- VERIFICATION QUERIES
-- Run these to confirm data integrity after insertion.
-- ─────────────────────────────────────────────────────────────

-- Row counts per table
SELECT 'Farmers'     AS TableName, COUNT(*) AS RowCount FROM Farmers
UNION ALL
SELECT 'LandDetails',             COUNT(*)               FROM LandDetails
UNION ALL
SELECT 'Crops',                   COUNT(*)               FROM Crops
UNION ALL
SELECT 'SoilReports',             COUNT(*)               FROM SoilReports
UNION ALL
SELECT 'Buyers',                  COUNT(*)               FROM Buyers
UNION ALL
SELECT 'Products',                COUNT(*)               FROM Products
UNION ALL
SELECT 'Orders',                  COUNT(*)               FROM Orders;

-- Check for orphan FKs (should return 0 rows each)
SELECT 'Orphan LandDetails'  AS Issue, L.LandID
  FROM LandDetails L LEFT JOIN Farmers F ON L.FarmerID = F.FarmerID
  WHERE F.FarmerID IS NULL;

SELECT 'Orphan SoilReports'  AS Issue, S.ReportID
  FROM SoilReports S LEFT JOIN LandDetails L ON S.LandID = L.LandID
  WHERE L.LandID IS NULL;

SELECT 'Orphan Orders (Farmer)' AS Issue, O.OrderID
  FROM Orders O LEFT JOIN Farmers F ON O.FarmerID = F.FarmerID
  WHERE F.FarmerID IS NULL;

SELECT 'Orphan Orders (Buyer)' AS Issue, O.OrderID
  FROM Orders O LEFT JOIN Buyers B ON O.BuyerID = B.BuyerID
  WHERE B.BuyerID IS NULL;

SELECT 'Orphan Orders (Crop)' AS Issue, O.OrderID
  FROM Orders O LEFT JOIN Crops C ON O.CropID = C.CropID
  WHERE C.CropID IS NULL;

-- =============================================================
-- End of sample_data.sql
-- Total rows inserted:
--   Farmers:      8
--   LandDetails:  8
--   Crops:       10
--   SoilReports:  8
--   Buyers:       6
--   Products:     8
--   Orders:      12
-- =============================================================
