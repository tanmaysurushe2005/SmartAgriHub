-- =============================================================
-- SmartAgriHub — plsql.sql
-- Phase 4 — PL/SQL Implementation (MySQL Syntax)
-- Owner: Member 4 (all members must understand for viva)
-- =============================================================
-- MySQL uses DELIMITER to define multi-statement routines.
-- Run this file AFTER schema.sql and sample_data.sql.
-- =============================================================

USE smartagrihub;

-- ─────────────────────────────────────────────────────────────
-- Drop existing routines for clean reruns
-- ─────────────────────────────────────────────────────────────
DROP PROCEDURE IF EXISTS CalculateProfit;
DROP PROCEDURE IF EXISTS GenerateOrder;
DROP PROCEDURE IF EXISTS FarmerSalesReport;
DROP FUNCTION  IF EXISTS RecommendCrop;
DROP FUNCTION  IF EXISTS GetTotalSales;
DROP TRIGGER   IF EXISTS trg_after_order_insert;
DROP TRIGGER   IF EXISTS trg_before_farmer_delete;


-- =============================================================
-- STORED PROCEDURE 1: CalculateProfit(farmerID)
-- =============================================================
-- Purpose: Returns the total earnings (profit) for a given
--          farmer by summing all their delivered order prices.
-- Usage:   CALL CalculateProfit(1);
-- Output:  Result set with FarmerName, TotalOrders,
--          TotalRevenue, AvgOrderValue
-- =============================================================
DELIMITER //

CREATE PROCEDURE CalculateProfit(IN p_FarmerID INT)
BEGIN
    DECLARE v_FarmerName VARCHAR(100);
    DECLARE v_TotalOrders INT DEFAULT 0;
    DECLARE v_TotalRevenue DECIMAL(12,2) DEFAULT 0.00;
    DECLARE v_AvgOrderValue DECIMAL(12,2) DEFAULT 0.00;

    -- Check if farmer exists
    SELECT Name INTO v_FarmerName
    FROM Farmers
    WHERE FarmerID = p_FarmerID;

    IF v_FarmerName IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: Farmer not found with given ID.';
    END IF;

    -- Calculate totals from delivered orders
    SELECT COUNT(OrderID),
           COALESCE(SUM(Price), 0),
           COALESCE(ROUND(AVG(Price), 2), 0)
    INTO v_TotalOrders, v_TotalRevenue, v_AvgOrderValue
    FROM Orders
    WHERE FarmerID = p_FarmerID
      AND Status = 'Delivered';

    -- Return result
    SELECT v_FarmerName     AS FarmerName,
           v_TotalOrders    AS TotalDeliveredOrders,
           v_TotalRevenue   AS TotalRevenue,
           v_AvgOrderValue  AS AvgOrderValue,
           CASE
               WHEN v_TotalRevenue > 100000 THEN 'High Earner'
               WHEN v_TotalRevenue > 50000  THEN 'Medium Earner'
               WHEN v_TotalRevenue > 0      THEN 'Low Earner'
               ELSE 'No Delivered Orders'
           END AS EarningCategory;
END //

DELIMITER ;


-- =============================================================
-- STORED PROCEDURE 2: GenerateOrder(...)
-- =============================================================
-- Purpose: Places a new order, validates inputs, and updates
--          product stock — all inside a transaction.
-- Usage:   CALL GenerateOrder(1, 1, 1, 300.00, 7200.00);
-- Params:  farmerID, buyerID, cropID, quantity(kg), totalPrice
-- =============================================================
DELIMITER //

CREATE PROCEDURE GenerateOrder(
    IN p_FarmerID  INT,
    IN p_BuyerID   INT,
    IN p_CropID    INT,
    IN p_Quantity  DECIMAL(10,2),
    IN p_Price     DECIMAL(12,2)
)
BEGIN
    DECLARE v_AvailableQty DECIMAL(10,2) DEFAULT 0;
    DECLARE v_ProductID INT DEFAULT NULL;
    DECLARE v_NewOrderID INT;

    -- Error handler: rollback on any SQL exception
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: Order failed. Transaction rolled back.';
    END;

    -- ── Validation ──────────────────────────────────────────

    -- Check farmer exists
    IF NOT EXISTS (SELECT 1 FROM Farmers WHERE FarmerID = p_FarmerID) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: Farmer does not exist.';
    END IF;

    -- Check buyer exists
    IF NOT EXISTS (SELECT 1 FROM Buyers WHERE BuyerID = p_BuyerID) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: Buyer does not exist.';
    END IF;

    -- Check crop exists
    IF NOT EXISTS (SELECT 1 FROM Crops WHERE CropID = p_CropID) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: Crop does not exist.';
    END IF;

    -- Check quantity is positive
    IF p_Quantity <= 0 OR p_Price <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: Quantity and Price must be positive.';
    END IF;

    -- ── Transaction ─────────────────────────────────────────
    START TRANSACTION;

    -- Check if farmer has this product listed with enough stock
    SELECT ProductID, QuantityKg
    INTO v_ProductID, v_AvailableQty
    FROM Products
    WHERE FarmerID = p_FarmerID
      AND CropID   = p_CropID
      AND Status   = 'Available'
    LIMIT 1;

    -- If product listing exists, validate stock
    IF v_ProductID IS NOT NULL AND v_AvailableQty < p_Quantity THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: Insufficient stock for this product.';
    END IF;

    -- Insert the order
    INSERT INTO Orders (FarmerID, BuyerID, CropID, Quantity, Price, OrderDate, Status)
    VALUES (p_FarmerID, p_BuyerID, p_CropID, p_Quantity, p_Price, CURDATE(), 'Confirmed');

    SET v_NewOrderID = LAST_INSERT_ID();

    -- Update product stock if listing exists
    IF v_ProductID IS NOT NULL THEN
        UPDATE Products
        SET QuantityKg = QuantityKg - p_Quantity
        WHERE ProductID = v_ProductID;

        -- Mark as Sold if stock is depleted
        UPDATE Products
        SET Status = 'Sold'
        WHERE ProductID = v_ProductID
          AND QuantityKg <= 0;
    END IF;

    COMMIT;

    -- Return the new order details
    SELECT v_NewOrderID AS NewOrderID,
           p_FarmerID   AS FarmerID,
           p_BuyerID    AS BuyerID,
           p_CropID     AS CropID,
           p_Quantity    AS Quantity,
           p_Price       AS Price,
           'Confirmed'   AS Status,
           'Order placed successfully!' AS Message;
END //

DELIMITER ;


-- =============================================================
-- FUNCTION 1: RecommendCrop(landID)
-- =============================================================
-- Purpose: Given a LandID, reads the latest soil report NPK
--          values and returns the best matching crop name.
--          "Best" = crop whose ideal NPK range contains the
--          soil values, with the highest base price (MSP).
-- Usage:   SELECT RecommendCrop(1);
-- Returns: Crop name (VARCHAR) or 'No match found'
-- =============================================================
DELIMITER //

CREATE FUNCTION RecommendCrop(p_LandID INT)
RETURNS VARCHAR(80)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_Nitrogen   DECIMAL(5,2);
    DECLARE v_Phosphorus DECIMAL(5,2);
    DECLARE v_Potassium  DECIMAL(5,2);
    DECLARE v_CropName   VARCHAR(80) DEFAULT 'No match found';

    -- Get the latest soil report for this land
    SELECT Nitrogen, Phosphorus, Potassium
    INTO v_Nitrogen, v_Phosphorus, v_Potassium
    FROM SoilReports
    WHERE LandID = p_LandID
    ORDER BY TestDate DESC
    LIMIT 1;

    -- If no soil report exists, return message
    IF v_Nitrogen IS NULL THEN
        RETURN 'No soil report available';
    END IF;

    -- Find the best matching crop (highest MSP among matches)
    SELECT Name INTO v_CropName
    FROM Crops
    WHERE v_Nitrogen   BETWEEN MinNitrogen   AND MaxNitrogen
      AND v_Phosphorus BETWEEN MinPhosphorus AND MaxPhosphorus
      AND v_Potassium  BETWEEN MinPotassium  AND MaxPotassium
    ORDER BY BasePrice DESC
    LIMIT 1;

    RETURN v_CropName;
END //

DELIMITER ;


-- =============================================================
-- FUNCTION 2: GetTotalSales(farmerID)
-- =============================================================
-- Purpose: Returns the total sum of all order prices for a
--          given farmer (all statuses, not just delivered).
-- Usage:   SELECT GetTotalSales(1);
-- Returns: Total sales amount (DECIMAL) or 0 if no orders
-- =============================================================
DELIMITER //

CREATE FUNCTION GetTotalSales(p_FarmerID INT)
RETURNS DECIMAL(12,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_Total DECIMAL(12,2) DEFAULT 0.00;

    SELECT COALESCE(SUM(Price), 0)
    INTO v_Total
    FROM Orders
    WHERE FarmerID = p_FarmerID;

    RETURN v_Total;
END //

DELIMITER ;


-- =============================================================
-- TRIGGER 1: AFTER INSERT on Orders → Log to OrderLog
-- =============================================================
-- Purpose: Every time a new order is placed, automatically
--          insert a record into the OrderLog audit table.
--          This demonstrates automatic data auditing.
-- Fires:   After every INSERT on the Orders table
-- =============================================================
DELIMITER //

CREATE TRIGGER trg_after_order_insert
AFTER INSERT ON Orders
FOR EACH ROW
BEGIN
    INSERT INTO OrderLog (OrderID, FarmerID, BuyerID, CropID, Price, LogTimestamp, Action)
    VALUES (NEW.OrderID, NEW.FarmerID, NEW.BuyerID, NEW.CropID,
            NEW.Price, NOW(), 'INSERT');
END //

DELIMITER ;


-- =============================================================
-- TRIGGER 2: BEFORE DELETE on Farmers → Prevent if active orders
-- =============================================================
-- Purpose: Prevent deletion of a farmer who has pending,
--          confirmed, or shipped orders. Only farmers with
--          no active orders (or only delivered/cancelled) can
--          be deleted. This enforces business-rule integrity.
-- Fires:   Before every DELETE on the Farmers table
-- =============================================================
DELIMITER //

CREATE TRIGGER trg_before_farmer_delete
BEFORE DELETE ON Farmers
FOR EACH ROW
BEGIN
    DECLARE v_ActiveOrders INT DEFAULT 0;

    -- Count orders that are not yet completed or cancelled
    SELECT COUNT(*)
    INTO v_ActiveOrders
    FROM Orders
    WHERE FarmerID = OLD.FarmerID
      AND Status IN ('Pending', 'Confirmed', 'Shipped');

    IF v_ActiveOrders > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot delete farmer: active orders exist. Complete or cancel all orders first.';
    END IF;
END //

DELIMITER ;


-- =============================================================
-- CURSOR: Loop through all farmers, print name + total sales
-- =============================================================
-- Purpose: Demonstrates a cursor that iterates over all
--          farmers, calculates their total sales, and outputs
--          a formatted report. This is wrapped in a stored
--          procedure so it can be CALLed from Flask.
-- Usage:   CALL FarmerSalesReport();
-- =============================================================
DELIMITER //

CREATE PROCEDURE FarmerSalesReport()
BEGIN
    -- Variables for cursor data
    DECLARE v_FarmerID    INT;
    DECLARE v_FarmerName  VARCHAR(100);
    DECLARE v_Location    VARCHAR(150);
    DECLARE v_TotalSales  DECIMAL(12,2);
    DECLARE v_OrderCount  INT;
    DECLARE v_Done        INT DEFAULT 0;

    -- Grand totals
    DECLARE v_GrandTotal  DECIMAL(12,2) DEFAULT 0.00;
    DECLARE v_FarmerCount INT DEFAULT 0;

    -- Declare cursor: selects all farmers with their sales
    DECLARE farmer_cursor CURSOR FOR
        SELECT F.FarmerID,
               F.Name,
               F.Location,
               COALESCE(SUM(O.Price), 0) AS TotalSales,
               COUNT(O.OrderID) AS OrderCount
        FROM Farmers F
        LEFT JOIN Orders O ON F.FarmerID = O.FarmerID
        GROUP BY F.FarmerID, F.Name, F.Location
        ORDER BY TotalSales DESC;

    -- Handler for when cursor reaches end of result set
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_Done = 1;

    -- Temporary table to store report results
    -- (so Flask can SELECT from it)
    DROP TEMPORARY TABLE IF EXISTS TempFarmerReport;
    CREATE TEMPORARY TABLE TempFarmerReport (
        SrNo        INT,
        FarmerID    INT,
        FarmerName  VARCHAR(100),
        Location    VARCHAR(150),
        OrderCount  INT,
        TotalSales  DECIMAL(12,2),
        SalesGrade  VARCHAR(20)
    );

    -- Open cursor and iterate
    OPEN farmer_cursor;

    read_loop: LOOP
        FETCH farmer_cursor INTO v_FarmerID, v_FarmerName,
                                  v_Location, v_TotalSales, v_OrderCount;

        IF v_Done = 1 THEN
            LEAVE read_loop;
        END IF;

        SET v_FarmerCount = v_FarmerCount + 1;
        SET v_GrandTotal  = v_GrandTotal + v_TotalSales;

        -- Insert into temp report table with grade
        INSERT INTO TempFarmerReport VALUES (
            v_FarmerCount,
            v_FarmerID,
            v_FarmerName,
            v_Location,
            v_OrderCount,
            v_TotalSales,
            CASE
                WHEN v_TotalSales > 100000 THEN 'Platinum'
                WHEN v_TotalSales > 50000  THEN 'Gold'
                WHEN v_TotalSales > 10000  THEN 'Silver'
                WHEN v_TotalSales > 0      THEN 'Bronze'
                ELSE 'No Sales'
            END
        );
    END LOOP;

    -- Close cursor
    CLOSE farmer_cursor;

    -- Return the full report
    SELECT * FROM TempFarmerReport;

    -- Return summary row
    SELECT v_FarmerCount AS TotalFarmers,
           v_GrandTotal  AS GrandTotalSales,
           ROUND(v_GrandTotal / NULLIF(v_FarmerCount, 0), 2) AS AvgSalesPerFarmer;

    -- Clean up
    DROP TEMPORARY TABLE IF EXISTS TempFarmerReport;
END //

DELIMITER ;


-- =============================================================
-- TESTING ALL PL/SQL CONSTRUCTS
-- Run each of these to verify everything works.
-- =============================================================

-- ── Test Stored Procedure: CalculateProfit ───────────────────
-- Farmer 1 (Rajesh) has multiple delivered orders
CALL CalculateProfit(1);
-- Expected: Shows Rajesh's delivered order totals + earning category

-- Farmer 6 (Kavitha) has 1 delivered order
CALL CalculateProfit(6);

-- ── Test Stored Procedure: GenerateOrder ─────────────────────
-- Place a new order: Rajesh (1) sells Wheat (1) to Nandi (6)
CALL GenerateOrder(1, 6, 1, 100.00, 2400.00);
-- Expected: New order created, product stock updated

-- ── Test Function: RecommendCrop ─────────────────────────────
-- Land 1 has N=135, P=65, K=50 → should match Wheat
SELECT RecommendCrop(1) AS RecommendedCrop;

-- Land 5 has N=160, P=90, K=70 → should match Sugarcane
SELECT RecommendCrop(5) AS RecommendedCrop;

-- Land 6 has N=25, P=55, K=50 → should match Soybean or Groundnut
SELECT RecommendCrop(6) AS RecommendedCrop;

-- Test all lands at once
SELECT L.LandID, F.Name AS Farmer, L.Village,
       RecommendCrop(L.LandID) AS RecommendedCrop
FROM LandDetails L
JOIN Farmers F ON L.FarmerID = F.FarmerID;

-- ── Test Function: GetTotalSales ─────────────────────────────
SELECT F.Name, GetTotalSales(F.FarmerID) AS TotalSales
FROM Farmers F
ORDER BY TotalSales DESC;

-- ── Test Trigger: AFTER INSERT on Orders ─────────────────────
-- The OrderLog table should have entries from the GenerateOrder
-- call above. Check it:
SELECT * FROM OrderLog ORDER BY LogTimestamp DESC;

-- ── Test Trigger: BEFORE DELETE on Farmers ───────────────────
-- Try to delete Farmer 1 (Rajesh) who has active orders.
-- This should FAIL with our custom error message.
-- Uncomment to test:
-- DELETE FROM Farmers WHERE FarmerID = 1;
-- Expected Error: "Cannot delete farmer: active orders exist."

-- ── Test Cursor: FarmerSalesReport ───────────────────────────
CALL FarmerSalesReport();
-- Expected: Full table of all farmers with sales grades
--           + summary row with grand totals


-- =============================================================
-- End of plsql.sql
--
-- CONSTRUCTS CREATED:
--   ✓ Stored Procedure:  CalculateProfit(farmerID)
--   ✓ Stored Procedure:  GenerateOrder(farmerID, buyerID,
--                         cropID, quantity, price)
--   ✓ Stored Procedure:  FarmerSalesReport() [cursor-based]
--   ✓ Function:          RecommendCrop(landID)
--   ✓ Function:          GetTotalSales(farmerID)
--   ✓ Trigger:           trg_after_order_insert (AFTER INSERT)
--   ✓ Trigger:           trg_before_farmer_delete (BEFORE DELETE)
--   ✓ Cursor:            Inside FarmerSalesReport procedure
-- =============================================================
