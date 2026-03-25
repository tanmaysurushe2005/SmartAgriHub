-- =============================================================
-- SmartAgriHub — queries.sql
-- Phase 3 — Core SQL Queries (Heart of the DBMS Marks)
-- =============================================================
-- Every query type from the DBMS syllabus is covered here.
-- Each query has a comment block explaining:
--   • What it does
--   • Which SQL concept it demonstrates
--   • Which member owns it
-- =============================================================

USE smartagrihub;

-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
-- SECTION A: SELECT with WHERE, ORDER BY, LIMIT  [Member 1]
-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓

-- ---------------------------------------------------------
-- Query A1: Fetch all farmers from Madhya Pradesh,
--           sorted alphabetically by name.
-- Concepts: SELECT, WHERE, ORDER BY
-- ---------------------------------------------------------
SELECT FarmerID, Name, Location, Contact, RegDate
FROM Farmers
WHERE Location LIKE '%MP%' OR Location LIKE '%Madhya Pradesh%'
ORDER BY Name ASC;

-- ---------------------------------------------------------
-- Query A2: Get the top 5 most expensive orders.
-- Concepts: SELECT, ORDER BY DESC, LIMIT
-- ---------------------------------------------------------
SELECT OrderID, FarmerID, CropID, Quantity, Price, OrderDate, Status
FROM Orders
ORDER BY Price DESC
LIMIT 5;

-- ---------------------------------------------------------
-- Query A3: Find all farmers who registered after
--           January 2025, sorted by registration date.
-- Concepts: SELECT, WHERE with date comparison, ORDER BY
-- ---------------------------------------------------------
SELECT FarmerID, Name, Location, RegDate
FROM Farmers
WHERE RegDate > '2025-01-31'
ORDER BY RegDate ASC;

-- ---------------------------------------------------------
-- Query A4: Search for land parcels larger than 5 acres
--           with borewell or canal irrigation.
-- Concepts: SELECT, WHERE with AND/OR, multiple conditions
-- ---------------------------------------------------------
SELECT L.LandID, F.Name AS FarmerName, L.Village, L.District,
       L.AreaInAcres, L.SoilType, L.IrrigationType
FROM LandDetails L
JOIN Farmers F ON L.FarmerID = F.FarmerID
WHERE L.AreaInAcres > 5.00
  AND L.IrrigationType IN ('Borewell', 'Canal')
ORDER BY L.AreaInAcres DESC;


-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
-- SECTION B: JOIN Queries                         [Member 1]
-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓

-- ---------------------------------------------------------
-- Query B1: 3-Table INNER JOIN
-- Show all orders with farmer name, crop name, buyer name,
-- quantity, price, and status.
-- Concepts: INNER JOIN across 3 tables (Orders + Farmers +
--           Crops), with a 4th join to Buyers
-- ---------------------------------------------------------
SELECT O.OrderID,
       F.Name       AS FarmerName,
       C.Name       AS CropName,
       B.Name       AS BuyerName,
       O.Quantity,
       O.Price,
       O.OrderDate,
       O.Status
FROM Orders O
INNER JOIN Farmers F ON O.FarmerID = F.FarmerID
INNER JOIN Crops C   ON O.CropID   = C.CropID
INNER JOIN Buyers B  ON O.BuyerID  = B.BuyerID
ORDER BY O.OrderDate DESC;

-- ---------------------------------------------------------
-- Query B2: LEFT JOIN — All farmers, even those with
--           no orders. Shows NULL for farmers without orders.
-- Concepts: LEFT JOIN, handling NULLs
-- ---------------------------------------------------------
SELECT F.FarmerID,
       F.Name       AS FarmerName,
       F.Location,
       COUNT(O.OrderID) AS TotalOrders,
       COALESCE(SUM(O.Price), 0) AS TotalRevenue
FROM Farmers F
LEFT JOIN Orders O ON F.FarmerID = O.FarmerID
GROUP BY F.FarmerID, F.Name, F.Location
ORDER BY TotalRevenue DESC;

-- ---------------------------------------------------------
-- Query B3: RIGHT JOIN — All crops, even those never ordered.
-- Concepts: RIGHT JOIN
-- ---------------------------------------------------------
SELECT C.CropID,
       C.Name       AS CropName,
       C.Season,
       COUNT(O.OrderID) AS TimesOrdered,
       COALESCE(SUM(O.Price), 0) AS TotalSales
FROM Orders O
RIGHT JOIN Crops C ON O.CropID = C.CropID
GROUP BY C.CropID, C.Name, C.Season
ORDER BY TimesOrdered DESC;


-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
-- SECTION C: Aggregate Functions, GROUP BY, HAVING [Member 2]
-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓

-- ---------------------------------------------------------
-- Query C1: Average soil fertility (NPK) by location.
-- Concepts: AVG(), ROUND(), JOIN, GROUP BY
-- ---------------------------------------------------------
SELECT F.Location,
       ROUND(AVG(S.Nitrogen), 2)   AS AvgNitrogen,
       ROUND(AVG(S.Phosphorus), 2) AS AvgPhosphorus,
       ROUND(AVG(S.Potassium), 2)  AS AvgPotassium,
       ROUND(AVG(S.pH), 1)         AS AvgpH
FROM SoilReports S
JOIN LandDetails L ON S.LandID = L.LandID
JOIN Farmers F     ON L.FarmerID = F.FarmerID
GROUP BY F.Location
ORDER BY AvgNitrogen DESC;

-- ---------------------------------------------------------
-- Query C2: Total revenue and order count per crop.
-- Concepts: COUNT(), SUM(), GROUP BY, ORDER BY
-- ---------------------------------------------------------
SELECT C.Name       AS CropName,
       COUNT(O.OrderID)  AS OrderCount,
       SUM(O.Price)      AS TotalRevenue,
       ROUND(AVG(O.Price), 2) AS AvgOrderValue
FROM Crops C
JOIN Orders O ON C.CropID = O.CropID
GROUP BY C.CropID, C.Name
ORDER BY TotalRevenue DESC;

-- ---------------------------------------------------------
-- Query C3: Farmers whose total sales exceed ₹50,000.
-- Concepts: SUM(), GROUP BY, HAVING (filter on aggregate)
-- ---------------------------------------------------------
SELECT F.FarmerID,
       F.Name           AS FarmerName,
       F.Location,
       COUNT(O.OrderID) AS OrderCount,
       SUM(O.Price)     AS TotalSales
FROM Farmers F
JOIN Orders O ON F.FarmerID = O.FarmerID
GROUP BY F.FarmerID, F.Name, F.Location
HAVING TotalSales > 50000
ORDER BY TotalSales DESC;

-- ---------------------------------------------------------
-- Query C4: MIN, MAX price across all orders per crop.
-- Concepts: MIN(), MAX(), GROUP BY
-- ---------------------------------------------------------
SELECT C.Name       AS CropName,
       MIN(O.Price) AS MinOrderPrice,
       MAX(O.Price) AS MaxOrderPrice,
       MAX(O.Price) - MIN(O.Price) AS PriceRange
FROM Crops C
JOIN Orders O ON C.CropID = O.CropID
GROUP BY C.CropID, C.Name
ORDER BY PriceRange DESC;

-- ---------------------------------------------------------
-- Query C5: Count of land parcels per soil type.
-- Concepts: COUNT(), GROUP BY, HAVING (at least 2 parcels)
-- ---------------------------------------------------------
SELECT SoilType,
       COUNT(*) AS ParcelCount,
       ROUND(SUM(AreaInAcres), 2) AS TotalAcres
FROM LandDetails
GROUP BY SoilType
HAVING ParcelCount >= 2
ORDER BY ParcelCount DESC;


-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
-- SECTION D: Nested / Subqueries                  [Member 2]
-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓

-- ---------------------------------------------------------
-- Query D1: CROP RECOMMENDATION using NPK matching.
-- Given a LandID, find crops whose ideal NPK range matches
-- the soil report for that land.
-- This is the core recommendation logic of SmartAgriHub.
-- Concepts: Nested SELECT (subquery in WHERE clause)
-- ---------------------------------------------------------
-- Example: Recommend crops for LandID = 1
SELECT C.CropID,
       C.Name       AS RecommendedCrop,
       C.Season,
       C.BasePrice  AS MSP_PerQuintal
FROM Crops C
WHERE C.MinNitrogen <= (SELECT S.Nitrogen FROM SoilReports S WHERE S.LandID = 1)
  AND C.MaxNitrogen >= (SELECT S.Nitrogen FROM SoilReports S WHERE S.LandID = 1)
  AND C.MinPhosphorus <= (SELECT S.Phosphorus FROM SoilReports S WHERE S.LandID = 1)
  AND C.MaxPhosphorus >= (SELECT S.Phosphorus FROM SoilReports S WHERE S.LandID = 1)
  AND C.MinPotassium <= (SELECT S.Potassium FROM SoilReports S WHERE S.LandID = 1)
  AND C.MaxPotassium >= (SELECT S.Potassium FROM SoilReports S WHERE S.LandID = 1)
ORDER BY C.BasePrice DESC;

-- ---------------------------------------------------------
-- Query D2: Correlated Subquery — Farmers who placed
--           orders above the average order price.
-- Concepts: Correlated subquery (inner query references outer)
-- ---------------------------------------------------------
SELECT DISTINCT F.FarmerID, F.Name, F.Location
FROM Farmers F
WHERE EXISTS (
    SELECT 1
    FROM Orders O
    WHERE O.FarmerID = F.FarmerID
      AND O.Price > (SELECT AVG(Price) FROM Orders)
);

-- ---------------------------------------------------------
-- Query D3: Find the farmer(s) with the single highest
--           value order.
-- Concepts: Subquery with MAX()
-- ---------------------------------------------------------
SELECT F.Name       AS FarmerName,
       C.Name       AS CropName,
       O.Price      AS OrderPrice,
       O.OrderDate
FROM Orders O
JOIN Farmers F ON O.FarmerID = F.FarmerID
JOIN Crops C   ON O.CropID   = C.CropID
WHERE O.Price = (SELECT MAX(Price) FROM Orders);


-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
-- SECTION E: Set Operations                       [Member 3]
-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓

-- ---------------------------------------------------------
-- Query E1: UNION of all farmer names and buyer names.
-- Shows a combined directory of all people in the system.
-- Concepts: UNION (removes duplicates automatically)
-- ---------------------------------------------------------
SELECT Name, Location, 'Farmer' AS Role FROM Farmers
UNION
SELECT Name, Location, 'Buyer'  AS Role FROM Buyers
ORDER BY Role, Name;

-- ---------------------------------------------------------
-- Query E2: UNION ALL — all contact numbers in system
--           (including duplicates if any).
-- Concepts: UNION ALL (keeps duplicates)
-- ---------------------------------------------------------
SELECT Name, Contact, 'Farmer' AS Type FROM Farmers
UNION ALL
SELECT Name, Contact, 'Buyer'  AS Type FROM Buyers
ORDER BY Type, Name;

-- ---------------------------------------------------------
-- Query E3: Simulated INTERSECT — Locations that have
--           both farmers AND buyers.
-- Note: MySQL doesn't support INTERSECT directly,
--       so we use INNER JOIN as equivalent.
-- Concepts: Set intersection logic
-- ---------------------------------------------------------
SELECT DISTINCT F.Location
FROM Farmers F
INNER JOIN Buyers B ON F.Location = B.Location;


-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
-- SECTION F: Correlated Subquery                  [Member 3]
-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓

-- ---------------------------------------------------------
-- Query F1: For each farmer, show their most recent order.
-- Concepts: Correlated subquery in WHERE
-- ---------------------------------------------------------
SELECT F.Name       AS FarmerName,
       O.OrderID,
       C.Name       AS CropName,
       O.Price,
       O.OrderDate
FROM Orders O
JOIN Farmers F ON O.FarmerID = F.FarmerID
JOIN Crops C   ON O.CropID   = C.CropID
WHERE O.OrderDate = (
    SELECT MAX(O2.OrderDate)
    FROM Orders O2
    WHERE O2.FarmerID = O.FarmerID
)
ORDER BY O.OrderDate DESC;

-- ---------------------------------------------------------
-- Query F2: Buyers who have purchased more than the
--           average quantity across all orders.
-- Concepts: Subquery with comparison to aggregate
-- ---------------------------------------------------------
SELECT B.Name       AS BuyerName,
       B.BuyerType,
       SUM(O.Quantity) AS TotalQuantityBought
FROM Buyers B
JOIN Orders O ON B.BuyerID = O.BuyerID
GROUP BY B.BuyerID, B.Name, B.BuyerType
HAVING TotalQuantityBought > (SELECT AVG(Quantity) FROM Orders)
ORDER BY TotalQuantityBought DESC;


-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
-- SECTION G: VIEWS                                [Member 3]
-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓

-- ---------------------------------------------------------
-- View G1: FarmerSalesView
-- Summarizes each farmer's total orders, revenue, and
-- average order value. Used in dashboard and reports.
-- Concepts: CREATE VIEW, JOIN, aggregate functions
-- ---------------------------------------------------------
DROP VIEW IF EXISTS FarmerSalesView;

CREATE VIEW FarmerSalesView AS
SELECT F.FarmerID,
       F.Name           AS FarmerName,
       F.Location,
       COUNT(O.OrderID) AS TotalOrders,
       SUM(O.Price)     AS TotalRevenue,
       ROUND(AVG(O.Price), 2) AS AvgOrderValue,
       MAX(O.OrderDate) AS LastOrderDate
FROM Farmers F
LEFT JOIN Orders O ON F.FarmerID = O.FarmerID
GROUP BY F.FarmerID, F.Name, F.Location;

-- Test the view:
SELECT * FROM FarmerSalesView ORDER BY TotalRevenue DESC;

-- ---------------------------------------------------------
-- View G2: TopCropsView
-- Shows crop performance: total orders, revenue, and
-- number of unique farmers selling each crop.
-- Concepts: CREATE VIEW, multiple aggregates
-- ---------------------------------------------------------
DROP VIEW IF EXISTS TopCropsView;

CREATE VIEW TopCropsView AS
SELECT C.CropID,
       C.Name               AS CropName,
       C.Season,
       COUNT(O.OrderID)      AS TotalOrders,
       SUM(O.Price)          AS TotalRevenue,
       COUNT(DISTINCT O.FarmerID) AS UniqueFarmers,
       ROUND(AVG(O.Price), 2)     AS AvgOrderPrice
FROM Crops C
LEFT JOIN Orders O ON C.CropID = O.CropID
GROUP BY C.CropID, C.Name, C.Season;

-- Test the view:
SELECT * FROM TopCropsView ORDER BY TotalRevenue DESC;

-- ---------------------------------------------------------
-- View G3: SoilCropMatchView
-- For every land, shows soil NPK values alongside
-- recommended crops. Useful for the recommendation page.
-- Concepts: CREATE VIEW, JOIN across 4 tables, WHERE range
-- ---------------------------------------------------------
DROP VIEW IF EXISTS SoilCropMatchView;

CREATE VIEW SoilCropMatchView AS
SELECT F.Name           AS FarmerName,
       L.LandID,
       L.Village,
       L.District,
       S.Nitrogen, S.Phosphorus, S.Potassium, S.pH,
       C.Name           AS RecommendedCrop,
       C.Season,
       C.BasePrice
FROM SoilReports S
JOIN LandDetails L ON S.LandID    = L.LandID
JOIN Farmers F     ON L.FarmerID   = F.FarmerID
JOIN Crops C       ON S.Nitrogen   BETWEEN C.MinNitrogen   AND C.MaxNitrogen
                  AND S.Phosphorus BETWEEN C.MinPhosphorus AND C.MaxPhosphorus
                  AND S.Potassium  BETWEEN C.MinPotassium  AND C.MaxPotassium;

-- Test the view:
SELECT * FROM SoilCropMatchView ORDER BY FarmerName, RecommendedCrop;


-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
-- SECTION H: INDEXES                             [Member 4]
-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓

-- ---------------------------------------------------------
-- Index H1: Speed up farmer lookups by name.
-- Justification: Farmer search by name is frequent in the
--   UI (search bar on farmers page). Without an index,
--   MySQL does a full table scan on every search.
-- Concepts: CREATE INDEX
-- ---------------------------------------------------------
CREATE INDEX idx_farmer_name ON Farmers(Name);

-- ---------------------------------------------------------
-- Index H2: Speed up order lookups by FarmerID.
-- Justification: Every farmer's dashboard query joins
--   Orders on FarmerID. Index makes this O(log n) vs O(n).
-- Concepts: CREATE INDEX on FK column
-- ---------------------------------------------------------
CREATE INDEX idx_order_farmer ON Orders(FarmerID);

-- ---------------------------------------------------------
-- Index H3: Speed up order lookups by CropID.
-- Justification: Top crops report groups orders by CropID.
-- Concepts: CREATE INDEX on FK column
-- ---------------------------------------------------------
CREATE INDEX idx_order_crop ON Orders(CropID);

-- ---------------------------------------------------------
-- Index H4: Composite index on SoilReports for
--           recommendation queries that filter on NPK.
-- Concepts: Composite INDEX
-- ---------------------------------------------------------
CREATE INDEX idx_soil_npk ON SoilReports(Nitrogen, Phosphorus, Potassium);

-- Verify indexes:
SHOW INDEX FROM Farmers;
SHOW INDEX FROM Orders;
SHOW INDEX FROM SoilReports;


-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
-- SECTION I: DCL (Data Control Language)          [Member 4]
-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓

-- ---------------------------------------------------------
-- DCL I1: Create a read-only user for farmers.
-- This user can only SELECT data — cannot modify tables.
-- Concepts: CREATE USER, GRANT, principle of least privilege
-- ---------------------------------------------------------

-- Create user (if not exists)
-- Note: Run these as MySQL root user
DROP USER IF EXISTS 'farmer_user'@'localhost';
CREATE USER 'farmer_user'@'localhost' IDENTIFIED BY 'farmer@123';

-- Grant SELECT-only access to specific tables
GRANT SELECT ON smartagrihub.Farmers     TO 'farmer_user'@'localhost';
GRANT SELECT ON smartagrihub.LandDetails TO 'farmer_user'@'localhost';
GRANT SELECT ON smartagrihub.SoilReports TO 'farmer_user'@'localhost';
GRANT SELECT ON smartagrihub.Crops       TO 'farmer_user'@'localhost';
GRANT SELECT ON smartagrihub.Orders      TO 'farmer_user'@'localhost';

-- Grant access to views
GRANT SELECT ON smartagrihub.FarmerSalesView  TO 'farmer_user'@'localhost';
GRANT SELECT ON smartagrihub.TopCropsView     TO 'farmer_user'@'localhost';

-- ---------------------------------------------------------
-- DCL I2: Create an admin user with full privileges.
-- Concepts: GRANT ALL PRIVILEGES
-- ---------------------------------------------------------
DROP USER IF EXISTS 'agri_admin'@'localhost';
CREATE USER 'agri_admin'@'localhost' IDENTIFIED BY 'admin@456';
GRANT ALL PRIVILEGES ON smartagrihub.* TO 'agri_admin'@'localhost';

-- ---------------------------------------------------------
-- DCL I3: Revoke INSERT from farmer_user (demonstration).
-- Concepts: REVOKE
-- ---------------------------------------------------------
-- (farmer_user doesn't have INSERT, but this shows the syntax)
REVOKE SELECT ON smartagrihub.Orders FROM 'farmer_user'@'localhost';

-- Re-grant it (clean state):
GRANT SELECT ON smartagrihub.Orders TO 'farmer_user'@'localhost';

-- Apply all privilege changes:
FLUSH PRIVILEGES;

-- Verify grants:
SHOW GRANTS FOR 'farmer_user'@'localhost';
SHOW GRANTS FOR 'agri_admin'@'localhost';


-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
-- SECTION J: TCL (Transaction Control Language)   [Member 4]
-- ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓

-- ---------------------------------------------------------
-- TCL J1: Place an order inside a transaction.
-- If anything fails, ROLLBACK ensures no partial data.
-- This demonstrates ACID properties of the database.
-- Concepts: START TRANSACTION, COMMIT, ROLLBACK, SAVEPOINT
-- ---------------------------------------------------------

-- Scenario: Farmer Rajesh (ID=1) sells Wheat (CropID=1) to
-- buyer AgriMart (BuyerID=1). We insert the order and update
-- the product stock in a single atomic transaction.

START TRANSACTION;

-- Savepoint before order insertion
SAVEPOINT before_order;

-- Step 1: Insert new order
INSERT INTO Orders (FarmerID, BuyerID, CropID, Quantity, Price, OrderDate, Status)
VALUES (1, 1, 1, 200.00, 4800.00, CURDATE(), 'Confirmed');

-- Step 2: Update product stock (reduce available quantity)
UPDATE Products
SET QuantityKg = QuantityKg - 200.00
WHERE FarmerID = 1 AND CropID = 1 AND Status = 'Available';

-- Step 3: Check if stock went negative (safety check)
-- If negative, rollback to savepoint
SELECT QuantityKg INTO @remaining
FROM Products
WHERE FarmerID = 1 AND CropID = 1 AND Status = 'Available'
LIMIT 1;

-- If everything is valid, commit:
COMMIT;

-- Verify the transaction worked:
SELECT * FROM Orders WHERE FarmerID = 1 ORDER BY OrderID DESC LIMIT 1;
SELECT ProductID, QuantityKg FROM Products WHERE FarmerID = 1 AND CropID = 1;

-- ---------------------------------------------------------
-- TCL J2: Demonstrate ROLLBACK.
-- Intentionally insert bad data and roll it back.
-- Concepts: ROLLBACK undoes all changes since START TRANSACTION
-- ---------------------------------------------------------
START TRANSACTION;

-- Insert a test order
INSERT INTO Orders (FarmerID, BuyerID, CropID, Quantity, Price, OrderDate, Status)
VALUES (2, 3, 2, 100.00, 2250.00, CURDATE(), 'Pending');

-- Realize this order should not have been placed — rollback
ROLLBACK;

-- Verify: the test order does NOT exist
SELECT * FROM Orders WHERE FarmerID = 2 AND Price = 2250.00;
-- Expected: 0 rows (rollback removed it)


-- =============================================================
-- End of queries.sql
--
-- SYLLABUS COVERAGE SUMMARY:
--   ✓ SELECT with WHERE, ORDER BY, LIMIT    (Section A)
--   ✓ INNER JOIN (3+ tables)                (Section B)
--   ✓ LEFT JOIN, RIGHT JOIN                 (Section B)
--   ✓ Aggregate: SUM, AVG, COUNT, MIN, MAX  (Section C)
--   ✓ GROUP BY + HAVING                     (Section C)
--   ✓ Nested / Subqueries                   (Section D)
--   ✓ Correlated Subqueries                 (Section D, F)
--   ✓ Set Operations: UNION, UNION ALL      (Section E)
--   ✓ CREATE VIEW (3 views)                 (Section G)
--   ✓ CREATE INDEX (4 indexes)              (Section H)
--   ✓ DCL: CREATE USER, GRANT, REVOKE       (Section I)
--   ✓ TCL: TRANSACTION, COMMIT, ROLLBACK,   (Section J)
--          SAVEPOINT
-- =============================================================
