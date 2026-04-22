# SmartAgriHub

Farmer Soil Intelligence and Market Linkage System (DBMS + Flask + Machine Learning)

Project status: Implemented and runnable

## 1. Executive Summary

SmartAgriHub is a full-stack agriculture platform that combines:

- Soil-test-driven crop recommendation using SQL logic
- Buyer-farmer marketplace with order lifecycle management
- MySQL procedures, functions, triggers, cursor reports, and transaction control
- Machine learning crop recommendation using an ensemble classifier

The system solves two practical problems:

- Farmers choosing crops without data-backed soil suitability
- Fragmented market linkage between farmers and buyers

SmartAgriHub addresses this by integrating soil analytics, crop suitability, price-linked recommendation, and digital order tracking in one platform.

## 2. Problem Statement

Agriculture decisions are often made using tradition and local heuristics instead of quantitative soil and market data. This causes:

- Sub-optimal crop selection
- Yield and pricing inefficiencies
- Weak buyer-farmer transaction transparency

## 3. Objectives

- Build a normalized relational schema for farm, land, soil, crop, buyer, product, and order data
- Recommend crops from soil NPK values using SQL function logic
- Provide marketplace-style order placement with validation and stock updates
- Add auditability via triggers
- Add analytics via aggregate SQL, views, and cursor-based reports
- Integrate ML-based crop prediction for richer decision support

## 4. Work Completed Till Now

- Flask web app implemented with multiple functional modules
- MySQL database schema created with 8 tables and foreign key constraints
- Sample data insertion scripts prepared
- SQL queries implemented across SELECT, JOIN, GROUP BY, subquery, view, index, DCL, TCL
- PL/SQL-style MySQL routines implemented:
  - 3 stored procedures
  - 2 functions
  - 2 triggers
  - 1 cursor-based reporting procedure
- ML training pipeline implemented in Python
- ML inference integrated into web UI and API endpoint
- Admin dashboard includes table statistics and order audit log visibility

## 5. Technology Stack

- Backend: Flask (Python)
- Database: MySQL 8+
- Frontend: HTML, CSS, Jinja templates
- ML: scikit-learn, pandas, numpy
- Visualization: matplotlib, seaborn
- DB Connector: mysql-connector-python

Dependencies are listed in requirements.txt.

## 6. Project Structure

```text
SmartAgriHub/
|-- app.py
|-- db.py
|-- crop_predictor.py
|-- ml_model.py
|-- requirements.txt
|-- README.md
|-- database/
|   |-- schema.sql
|   |-- sample_data.sql
|   |-- queries.sql
|   `-- plsql.sql
|-- ml_data/
|   `-- Crop_recommendation.csv
|-- models/
|-- templates/
|   |-- admin.html
|   |-- base.html
|   |-- buyers.html
|   |-- farmers.html
|   |-- index.html
|   |-- land.html
|   |-- ml_recommend.html
|   |-- orders.html
|   |-- recommend.html
|   |-- reports.html
|   `-- soil.html
`-- static/
    `-- style.css
```

## 7. System Architecture

### 7.1 Functional Layers

- Presentation layer: HTML templates rendered by Flask
- Application layer: Flask routes in app.py
- Data layer: MySQL with constraints and procedural logic
- Intelligence layer:
  - SQL function RecommendCrop for deterministic recommendation
  - ML model for probabilistic prediction with confidence

### 7.2 High-Level Flow

1. User submits farmer/land/soil/buyer/order data via UI
2. Flask validates request and executes SQL routines
3. MySQL enforces constraints and triggers audit logic
4. Recommendation is generated using SQL function or ML model
5. Results displayed on web pages and/or JSON API

## 8. Database Design (Complete Table Details)

Database name: smartagrihub

### 8.1 Table: Farmers

Purpose: Farmer profile master

Columns:

- FarmerID: INT, PK, AUTO_INCREMENT
- Name: VARCHAR(100), NOT NULL
- Location: VARCHAR(150), NOT NULL
- Contact: VARCHAR(15), NOT NULL, CHECK length >= 10
- Email: VARCHAR(100), NULL
- AadhaarNo: VARCHAR(12), UNIQUE, NULL
- DateOfBirth: DATE, NULL
- RegDate: DATE, NOT NULL, default CURRENT_DATE

### 8.2 Table: LandDetails

Purpose: Land parcels owned by farmers

Columns:

- LandID: INT, PK, AUTO_INCREMENT
- FarmerID: INT, FK -> Farmers(FarmerID), NOT NULL
- AreaInAcres: DECIMAL(6,2), NOT NULL
- Village: VARCHAR(100), NOT NULL
- District: VARCHAR(100), NOT NULL
- State: VARCHAR(100), NOT NULL, default Karnataka
- SoilType: ENUM(Red, Black, Alluvial, Laterite, Sandy, Clay, Loamy), NOT NULL
- IrrigationType: ENUM(Rainfed, Canal, Borewell, Drip, Sprinkler), NOT NULL

FK action: ON DELETE CASCADE, ON UPDATE CASCADE

### 8.3 Table: Crops

Purpose: Crop master with ideal nutrient ranges and base price

Columns:

- CropID: INT, PK, AUTO_INCREMENT
- Name: VARCHAR(80), NOT NULL, UNIQUE
- Season: ENUM(Kharif, Rabi, Zaid, All Season), NOT NULL
- MinNitrogen: DECIMAL(5,2), NOT NULL
- MaxNitrogen: DECIMAL(5,2), NOT NULL
- MinPhosphorus: DECIMAL(5,2), NOT NULL
- MaxPhosphorus: DECIMAL(5,2), NOT NULL
- MinPotassium: DECIMAL(5,2), NOT NULL
- MaxPotassium: DECIMAL(5,2), NOT NULL
- BasePrice: DECIMAL(10,2), NOT NULL, CHECK > 0

Additional checks ensure each min <= corresponding max.

### 8.4 Table: SoilReports

Purpose: Soil test values per land parcel

Columns:

- ReportID: INT, PK, AUTO_INCREMENT
- LandID: INT, FK -> LandDetails(LandID), NOT NULL
- Nitrogen: DECIMAL(5,2), NOT NULL
- Phosphorus: DECIMAL(5,2), NOT NULL
- Potassium: DECIMAL(5,2), NOT NULL
- pH: DECIMAL(3,1), NOT NULL, CHECK between 0 and 14
- OrganicCarbon: DECIMAL(4,2), NULL
- TestDate: DATE, NOT NULL, default CURRENT_DATE

FK action: ON DELETE CASCADE, ON UPDATE CASCADE

### 8.5 Table: Buyers

Purpose: Buyer/trader registry

Columns:

- BuyerID: INT, PK, AUTO_INCREMENT
- Name: VARCHAR(100), NOT NULL
- Location: VARCHAR(150), NOT NULL
- Contact: VARCHAR(15), NOT NULL, CHECK length >= 10
- Email: VARCHAR(100), NULL
- CompanyName: VARCHAR(150), NULL
- BuyerType: ENUM(Wholesaler, Retailer, Government, Exporter), NOT NULL
- RegDate: DATE, NOT NULL, default CURRENT_DATE

### 8.6 Table: Products

Purpose: Farmer inventory/listing of crops available for sale

Columns:

- ProductID: INT, PK, AUTO_INCREMENT
- FarmerID: INT, FK -> Farmers(FarmerID), NOT NULL
- CropID: INT, FK -> Crops(CropID), NOT NULL
- LandID: INT, FK -> LandDetails(LandID), NOT NULL
- QuantityKg: DECIMAL(10,2), NOT NULL, CHECK > 0
- PricePerKg: DECIMAL(8,2), NOT NULL, CHECK > 0
- ListingDate: DATE, NOT NULL, default CURRENT_DATE
- Status: ENUM(Available, Sold, Expired), NOT NULL

FK actions: ON DELETE CASCADE, ON UPDATE CASCADE

### 8.7 Table: Orders

Purpose: Transactions between farmer and buyer

Columns:

- OrderID: INT, PK, AUTO_INCREMENT
- FarmerID: INT, FK -> Farmers(FarmerID), NOT NULL
- BuyerID: INT, FK -> Buyers(BuyerID), NOT NULL
- CropID: INT, FK -> Crops(CropID), NOT NULL
- Quantity: DECIMAL(10,2), NOT NULL, CHECK > 0
- Price: DECIMAL(12,2), NOT NULL, CHECK > 0
- OrderDate: DATE, NOT NULL, default CURRENT_DATE
- Status: ENUM(Pending, Confirmed, Shipped, Delivered, Cancelled), NOT NULL

FK actions: ON DELETE RESTRICT, ON UPDATE CASCADE

### 8.8 Table: OrderLog

Purpose: Trigger-driven order audit trail

Columns:

- LogID: INT, PK, AUTO_INCREMENT
- OrderID: INT, NOT NULL
- FarmerID: INT, NOT NULL
- BuyerID: INT, NOT NULL
- CropID: INT, NOT NULL
- Price: DECIMAL(12,2), NOT NULL
- LogTimestamp: DATETIME, default CURRENT_TIMESTAMP
- Action: VARCHAR(20), default INSERT

### 8.9 Relationship Summary

- Farmers 1:N LandDetails
- LandDetails 1:N SoilReports
- Farmers 1:N Products
- Crops 1:N Products
- LandDetails 1:N Products
- Farmers 1:N Orders
- Buyers 1:N Orders
- Crops 1:N Orders
- Orders 1:N OrderLog (through trigger logging)

## 9. SQL and Procedural Components

### 9.1 Stored Procedures

- CalculateProfit(IN p_FarmerID INT)
  - Computes delivered order count, total revenue, average order value, earning category

- GenerateOrder(IN p_FarmerID, IN p_BuyerID, IN p_CropID, IN p_Quantity, IN p_Price)
  - Validates entities and numeric inputs
  - Executes transaction
  - Inserts order
  - Updates product stock and sold status
  - Rolls back on SQL exception

- FarmerSalesReport()
  - Uses cursor over farmers
  - Builds temp report with sales grades (Platinum/Gold/Silver/Bronze/No Sales)
  - Returns detailed report + summary row

### 9.2 Functions

- RecommendCrop(p_LandID INT)
  - Reads latest soil report for land
  - Matches NPK ranges against Crops table
  - Returns highest BasePrice match or fallback message

- GetTotalSales(p_FarmerID INT)
  - Returns total sales amount for farmer

### 9.3 Triggers

- trg_after_order_insert
  - AFTER INSERT on Orders
  - Inserts record into OrderLog

- trg_before_farmer_delete
  - BEFORE DELETE on Farmers
  - Prevents delete if active orders exist

### 9.4 Queries and DBMS Coverage

Implemented in database/queries.sql:

- WHERE/ORDER BY/LIMIT
- INNER JOIN, LEFT JOIN, RIGHT JOIN
- Aggregate functions, GROUP BY, HAVING
- Nested and correlated subqueries
- UNION and UNION ALL
- Views (FarmerSalesView, TopCropsView, SoilCropMatchView)
- Indexes
- DCL operations (user creation, grants, revoke)
- TCL operations (transaction, commit, rollback, savepoint usage)

## 10. Flask Application Modules and Routes

### 10.1 Core Helper Functions

- run_query(...): SELECT helper
- run_insert(...): INSERT/UPDATE/DELETE helper

### 10.2 Route Inventory

- GET /
- GET /farmers
- POST /farmers/add
- GET /land
- POST /land/add
- GET /soil
- POST /soil/add
- GET /recommend
- GET /recommend/<land_id>
- GET /buyers
- POST /buyers/add
- GET /orders
- POST /orders/place
- GET /reports
- GET /reports/profit/<farmer_id>
- GET /admin
- GET /ml-recommend
- POST /ml-recommend/predict
- POST /api/ml-predict

## 11. Machine Learning Module

### 11.1 Training Pipeline

File: ml_model.py

Pipeline summary:

1. Load data (CSV)
2. Preprocess (missing values, duplicates, outlier capping)
3. Encode labels + scale features (StandardScaler)
4. Train ensemble voting classifier:
   - RandomForestClassifier
   - GradientBoostingClassifier
   - ExtraTreesClassifier
5. Evaluate (accuracy, CV, confidence distribution, reports, plots)
6. Save artifacts:
   - models/crop_model.pkl
   - models/label_encoder.pkl
   - models/feature_names.pkl
   - models/feature_scaler.pkl

### 11.2 Inference Module

File: crop_predictor.py

Features used:

- N
- P
- K
- temperature
- humidity
- ph
- rainfall

Output fields:

- primary_recommendation
- confidence
- top_3_recommendations
- characteristics

### 11.3 Reported Performance

Current code comments and logs indicate near state-of-the-art performance for this dataset, with test accuracy around 99%+ (project notes report approximately 99.77% for the current ensemble configuration).

Important note: final accuracy can vary slightly depending on dataset version and environment.

## 12. Sample Data Snapshot

From database/sample_data.sql seed script:

- Farmers: 8
- LandDetails: 8
- Crops: 10
- SoilReports: 8
- Buyers: 6
- Products: 8
- Orders: 12

OrderLog entries grow dynamically via trigger when new orders are inserted.

## 13. Setup and Execution

### 13.1 Prerequisites

- Python 3.8+
- MySQL 8+
- pip

### 13.2 Install Python dependencies

```bash
pip install -r requirements.txt
```

### 13.3 Database setup order

Run these in MySQL:

```sql
SOURCE database/schema.sql;
SOURCE database/sample_data.sql;
SOURCE database/queries.sql;
SOURCE database/plsql.sql;
```

### 13.4 Configure DB connection

Edit db.py DB_CONFIG values according to your local MySQL credentials.

### 13.5 Train ML model

```bash
python ml_model.py
```

### 13.6 Start web application

```bash
python app.py
```

Open: http://localhost:5000

## 14. API Contract (ML Endpoint)

Endpoint:

- POST /api/ml-predict

Input JSON:

```json
{
  "N": 80,
  "P": 50,
  "K": 35,
  "temperature": 25,
  "humidity": 85,
  "ph": 7.0,
  "rainfall": 200
}
```

Response JSON:

```json
{
  "success": true,
  "primary_crop": "rice",
  "confidence": 96.8,
  "top_3": [
    {"crop": "rice", "confidence": 96.8, "probability": 0.968},
    {"crop": "jute", "confidence": 2.4, "probability": 0.024},
    {"crop": "papaya", "confidence": 0.8, "probability": 0.008}
  ],
  "characteristics": {
    "min_water": "High",
    "soil": "Loamy, Clay",
    "season": "Kharif"
  }
}
```

## 15. Research Paper Ready Content

Use this section directly as source material for writing your paper.

### 15.1 Suggested Title

SmartAgriHub: A Database-Centric and Machine Learning Enabled Soil Intelligence and Market Linkage Platform for Precision Agriculture

### 15.2 Abstract (Ready Draft)

This work presents SmartAgriHub, an integrated agriculture information system that combines relational database engineering, procedural SQL logic, and machine learning to support soil-informed crop planning and digital farmer-buyer transactions. The platform models core agricultural entities including farmers, land parcels, soil reports, crops, buyers, products, and orders in a constrained MySQL schema with referential integrity and domain validation. A rule-based crop recommendation function maps soil NPK values to crop suitability ranges and prioritizes economically favorable choices using base pricing. Transactional order placement is handled through stored procedures with rollback-safe validation, while triggers maintain immutable order audit logs. A cursor-based reporting procedure provides sales-grade analytics. In parallel, a supervised ML module using an ensemble voting classifier predicts crops from nutrient and weather features, returning confidence-ranked recommendations. The system is implemented using Flask and MySQL, with modular Python ML pipelines for training and inference. Experimental outputs on a benchmark crop recommendation dataset indicate high predictive accuracy (reported around 99%+ in current configuration), demonstrating the viability of hybrid deterministic plus probabilistic decision support for small-scale digital agriculture platforms.

### 15.3 Keywords

Precision agriculture, crop recommendation, DBMS, soil analytics, machine learning, Flask, MySQL, triggers, stored procedures, transaction management

### 15.4 Problem and Motivation

- Lack of integrated data systems connecting soil health and crop-market decisions
- Need for explainable and actionable recommendations at farm level
- Need for transparent digital transaction records across stakeholders

### 15.5 Proposed Methodology

- Relational schema design with constraints and foreign keys
- Deterministic SQL recommendation via nutrient range matching
- Transaction-safe order management through procedural SQL
- Trigger-based audit logging
- Ensemble ML classification for confidence-aware recommendations
- Web application integration for operational usability

### 15.6 Novel Contributions

- Unified DBMS + ML stack in a single deployable student project
- Coexistence of deterministic recommendation and ML prediction
- End-to-end agriculture workflow from soil entry to order tracking
- Built-in reporting and auditability through SQL constructs

### 15.7 Experimental Setup (Fill With Your Final Run Values)

- Dataset: Crop_recommendation.csv
- Features: N, P, K, temperature, humidity, ph, rainfall
- Model: Weighted soft voting ensemble
- Split strategy: stratified train/test
- Validation: 5-fold cross-validation
- Metrics: accuracy, class-wise report, confidence distribution

### 15.8 Result Summary

- SQL recommendation outputs meaningful crop matches from soil reports
- Marketplace workflow inserts and tracks orders with proper status lifecycle
- Triggers successfully log all inserted orders in OrderLog
- Cursor report generates graded sales summaries
- ML module provides high-confidence ranked predictions in real time

### 15.9 Limitations

- Current seed crop master has 10 DB crops while ML model may support more classes
- Weather integration is currently static or user-input based in web forms
- No production-grade authentication and role authorization in Flask layer yet

### 15.10 Future Work

- Real-time weather API ingestion and district-level forecasting
- Price forecasting and demand prediction
- Multilingual UI and farmer accessibility enhancements
- Mobile-first deployment and offline data capture
- Role-based access control and secure API tokens

## 16. PPT Ready Outline

Use this directly to build your presentation.

1. Title Slide
2. Problem Statement and Motivation
3. Objectives and Scope
4. System Architecture
5. Database ER Overview
6. Complete Table Design Summary
7. SQL Features Demonstrated (JOIN, subquery, views, indexes, DCL/TCL)
8. Stored Procedures, Functions, Triggers, Cursor
9. Flask Modules and Route Flow
10. ML Model Pipeline and Features
11. Results and Outputs (DB + ML)
12. Screenshots of Key Pages (Dashboard, Recommend, Orders, Reports, Admin)
13. Challenges Faced and Solutions
14. Conclusion and Impact
15. Future Scope and Q/A

### 16.1 Speaker Notes Hints

- Emphasize why DB constraints are critical for correctness
- Show one end-to-end use case from soil report to order
- Explain deterministic SQL recommendation versus probabilistic ML recommendation

## 17. Viva Preparation (Quick Answers)

- Why use trigger for logging?
  - Ensures audit records are auto-created at DB level regardless of app source.

- Why use transaction in GenerateOrder?
  - Prevents partial updates; order insertion and stock update remain atomic.

- Why use both SQL recommendation and ML recommendation?
  - SQL is explainable and rule-based; ML handles complex nonlinear patterns and confidence ranking.

## 18. Troubleshooting

- MySQL connection denied:
  - Verify DB_CONFIG in db.py and MySQL user password

- Model not found:
  - Run python ml_model.py once to generate model files

- Port conflict:
  - Change Flask port in app.py

- Missing Python packages:
  - Re-run pip install -r requirements.txt

## 19. License and Academic Context

This project is developed as a Semester IV DBMS and Applied ML academic project. Reuse for learning and research with proper attribution.

## 20. References

- Flask Documentation: https://flask.palletsprojects.com/
- MySQL Documentation: https://dev.mysql.com/doc/
- scikit-learn Documentation: https://scikit-learn.org/stable/
- Crop Recommendation Dataset: https://www.kaggle.com/datasets/atharvaingle/crop-recommendation-dataset
