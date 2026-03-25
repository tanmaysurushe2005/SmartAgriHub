# 🌾 SmartAgriHub — Farmer Soil Intelligence & Market Linkage System

> A full-stack web application that connects farmers with buyers through intelligent soil-based crop recommendations and a streamlined agricultural marketplace.

---

## 📋 Project Description

**SmartAgriHub** is a Database Management System (DBMS) course project that addresses a critical gap in India's agricultural ecosystem — the disconnect between soil health data, crop selection, and market access.

The platform enables farmers to register their land, submit soil test reports (NPK & pH values), and receive **data-driven crop recommendations** by matching soil nutrient levels against ideal growing conditions stored in the database. It also facilitates a **farmer-to-buyer marketplace**, where registered buyers (wholesalers, retailers, government agencies, exporters) can place orders for crops, with full transaction tracking and audit logging.

### Key Highlights

- **Soil-Based Crop Recommendation Engine** — A MySQL function (`RecommendCrop`) analyzes Nitrogen, Phosphorus, and Potassium (NPK) values from soil reports and matches them against optimal crop ranges to suggest the most profitable crop (by MSP — Minimum Support Price).
- **End-to-End Order Management** — A stored procedure (`GenerateOrder`) handles order placement within a database transaction, including input validation, stock verification, and automatic inventory updates.
- **Automated Audit Trail** — An `AFTER INSERT` trigger on the Orders table logs every transaction to an `OrderLog` audit table with timestamps.
- **Farmer Safety Trigger** — A `BEFORE DELETE` trigger prevents accidental deletion of farmers with active (pending/confirmed/shipped) orders.
- **Sales Analytics via Cursor** — A cursor-based stored procedure (`FarmerSalesReport`) iterates over all farmers, calculates their total sales, and assigns performance grades (Platinum/Gold/Silver/Bronze).
- **Responsive Dashboard** — A web dashboard displaying real-time statistics, recent farmers, recent orders, top crops by revenue, and average soil fertility by location.

---

## 🏗️ Tech Stack

| Layer        | Technology                        |
|--------------|-----------------------------------|
| **Backend**  | Python 3, Flask                   |
| **Database** | MySQL 8.0+                        |
| **Frontend** | HTML5, CSS3, Jinja2 Templates     |
| **Connector**| `mysql-connector-python`          |

---

## 📁 Project Structure

```
SmartAgriHub/
├── app.py                  # Flask application — all routes & business logic
├── db.py                   # MySQL connection helper (config & get_connection)
├── requirements.txt        # Python dependencies
├── README.md               # This file
│
├── database/
│   ├── schema.sql          # Phase 1 — Database schema (8 tables, FKs, constraints)
│   ├── sample_data.sql     # Phase 3 — Sample/seed data for all tables
│   ├── queries.sql         # Phase 2 — SQL queries (JOINs, subqueries, aggregates)
│   └── plsql.sql           # Phase 4 — Stored procedures, functions, triggers, cursors
│
├── templates/
│   ├── base.html           # Base layout template (navbar, flash messages, footer)
│   ├── index.html          # Dashboard — stats, recent data, charts
│   ├── farmers.html        # Farmer listing & registration form
│   ├── land.html           # Land details listing & add form
│   ├── soil.html           # Soil reports listing & add form
│   ├── recommend.html      # Crop recommendation engine UI
│   ├── buyers.html         # Buyer listing & registration form
│   ├── orders.html         # Order listing & order placement form
│   ├── reports.html        # Farmer sales report & profit calculator
│   └── admin.html          # Admin panel — table stats & order audit log
│
└── static/
    └── style.css           # Custom CSS stylesheet
```

---

## 🗄️ Database Design

### Entity-Relationship Overview

The database consists of **8 tables** with well-defined foreign key relationships:

```
Farmers ──┬── LandDetails ──── SoilReports
           │
           ├── Products (inventory listings)
           │
           └── Orders ──┬── Buyers
                        ├── Crops
                        └── OrderLog (audit trail via trigger)
```

### Tables

| # | Table          | Description                                      | Owner    |
|---|----------------|--------------------------------------------------|----------|
| 1 | `Farmers`      | Registered farmer profiles (Name, Aadhaar, etc.) | Member 1 |
| 2 | `LandDetails`  | Land parcels with soil type & irrigation info     | Member 1 |
| 3 | `Crops`        | Master crop list with ideal NPK ranges & MSP      | Member 2 |
| 4 | `SoilReports`  | Soil test results (NPK, pH, Organic Carbon)       | Member 2 |
| 5 | `Buyers`       | Buyer/trader profiles and company details          | Member 3 |
| 6 | `Products`     | Farmer crop listings (inventory/stock)             | Member 3 |
| 7 | `Orders`       | Purchase transactions between farmers & buyers     | Member 3 |
| 8 | `OrderLog`     | Audit trail auto-populated by trigger              | Member 4 |

### Key Constraints

- **CHECK constraints** on contact length, NPK positivity, pH range (0–14), price > 0
- **UNIQUE** constraint on `Farmers.AadhaarNo`
- **ENUM** types for `SoilType`, `IrrigationType`, `BuyerType`, `OrderStatus`
- **ON DELETE CASCADE** for land/soil chain; **ON DELETE RESTRICT** for orders (referential integrity)

---

## ⚙️ PL/SQL Constructs

| Type               | Name                        | Description                                                         |
|--------------------|-----------------------------|---------------------------------------------------------------------|
| Stored Procedure   | `CalculateProfit(farmerID)`  | Returns total revenue, order count & earning category for a farmer  |
| Stored Procedure   | `GenerateOrder(...)`         | Transactional order placement with validation & stock update         |
| Stored Procedure   | `FarmerSalesReport()`        | Cursor-based report with sales grades (Platinum/Gold/Silver/Bronze) |
| Function           | `RecommendCrop(landID)`      | NPK-matching crop recommendation returning best crop by MSP         |
| Function           | `GetTotalSales(farmerID)`    | Returns total sales sum across all orders for a farmer              |
| Trigger            | `trg_after_order_insert`     | Logs every new order into `OrderLog` audit table                    |
| Trigger            | `trg_before_farmer_delete`   | Blocks deletion of farmers with active orders                       |

---

## 🚀 Getting Started

### Prerequisites

- **Python 3.8+**
- **MySQL 8.0+** (running locally on port 3306)
- **pip** (Python package manager)

### 1. Clone the Repository

```bash
git clone https://github.com/your-username/SmartAgriHub.git
cd SmartAgriHub
```

### 2. Install Dependencies

```bash
pip install -r requirements.txt
```

### 3. Set Up the Database

Run the SQL files in order using MySQL Workbench or the MySQL CLI:

```sql
SOURCE database/schema.sql;       -- Creates database & 8 tables
SOURCE database/sample_data.sql;  -- Inserts seed data
SOURCE database/queries.sql;      -- (Optional) Verify with sample queries
SOURCE database/plsql.sql;        -- Creates procedures, functions & triggers
```

### 4. Configure Database Credentials

Edit `db.py` and update the connection details:

```python
DB_CONFIG = {
    'host':     'localhost',
    'user':     'root',           # Your MySQL username
    'password': 'your_password',  # Your MySQL password
    'database': 'smartagrihub',
    'port':     3306,
}
```

### 5. Run the Application

```bash
python app.py
```

Visit **http://localhost:5000** in your browser.

---

## 🖥️ Application Routes

| Route                        | Method | Description                                  |
|------------------------------|--------|----------------------------------------------|
| `/`                          | GET    | Dashboard with stats, recent data & charts   |
| `/farmers`                   | GET    | List all registered farmers                  |
| `/farmers/add`               | POST   | Register a new farmer                        |
| `/land`                      | GET    | List all land parcels                        |
| `/land/add`                  | POST   | Add a new land record                        |
| `/soil`                      | GET    | List all soil reports                        |
| `/soil/add`                  | POST   | Submit a new soil report                     |
| `/recommend`                 | GET    | Crop recommendation form                     |
| `/recommend/<land_id>`       | GET    | Get recommended crops for a land parcel      |
| `/buyers`                    | GET    | List all registered buyers                   |
| `/buyers/add`                | POST   | Register a new buyer                         |
| `/orders`                    | GET    | List all orders                              |
| `/orders/place`              | POST   | Place a new order (calls `GenerateOrder`)    |
| `/reports`                   | GET    | View farmer sales report                     |
| `/reports/profit/<farmer_id>`| GET    | Calculate profit for a specific farmer       |
| `/admin`                     | GET    | Admin panel — table stats & audit log        |

---

## 📊 SQL Features Demonstrated

- **DDL** — `CREATE DATABASE`, `CREATE TABLE`, `ALTER TABLE`, `DROP TABLE`
- **DML** — `INSERT`, `UPDATE`, `DELETE`, `SELECT`
- **DCL** — Database user roles and permissions (admin panel)
- **JOINs** — `INNER JOIN`, `LEFT JOIN` across multiple tables
- **Aggregations** — `COUNT`, `SUM`, `AVG`, `ROUND`, `COALESCE`
- **Subqueries** — `EXISTS`, nested `SELECT` for filtering
- **GROUP BY** — Crop performance, soil fertility by region
- **Stored Procedures** — Parameterized with transactions & error handling
- **Functions** — Deterministic functions with `READS SQL DATA`
- **Triggers** — `AFTER INSERT` (audit) and `BEFORE DELETE` (validation)
- **Cursors** — Row-by-row iteration for report generation
- **Transactions** — `START TRANSACTION`, `COMMIT`, `ROLLBACK`
- **Error Handling** — `SIGNAL SQLSTATE`, `DECLARE EXIT HANDLER`

---

## 👥 Team Members

| Member   | Responsibility                                         |
|----------|--------------------------------------------------------|
| Member 1 | Farmers & Land Details (Tables, Routes, Templates)     |
| Member 2 | Soil Reports & Crop Recommendation (Tables, Functions) |
| Member 3 | Buyers, Orders & Products (Tables, Procedures)         |
| Member 4 | Reports, Triggers, Cursors, Admin & Audit Trail        |

---

## 📄 License

This project was developed as part of the **DBMS Course Project — Semester IV**.

---
