# =============================================================
# SmartAgriHub — app.py
# Phase 5 — Flask Backend (Connecting DB to Web)
# =============================================================
# Each route does exactly ONE SQL operation and renders a
# template. No SQL in HTML files — all queries live here.
#
# Run:  python app.py
# Visit: http://localhost:5000
# =============================================================

from flask import Flask, render_template, request, redirect, url_for, flash, jsonify
from db import get_connection
from crop_predictor import CropPredictor
import json
import os

app = Flask(__name__)
app.secret_key = 'smartagrihub_secret_key_2025'


# =============================================================
# HELPER: Run a query and return results as list of dicts
# =============================================================
def run_query(sql, params=None, fetchone=False):
    """Execute a SELECT query and return dict results."""
    conn = get_connection()
    cursor = conn.cursor(dictionary=True)
    cursor.execute(sql, params or ())
    result = cursor.fetchone() if fetchone else cursor.fetchall()
    cursor.close()
    conn.close()
    return result

def run_insert(sql, params=None):
    """Execute an INSERT/UPDATE/DELETE and return affected rows."""
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute(sql, params or ())
    conn.commit()
    affected = cursor.rowcount
    cursor.close()
    conn.close()
    return affected


# =============================================================
# ROUTE: Dashboard (Home Page)
# =============================================================
@app.route('/')
def index():
    # Stat cards — counts from each table
    stats = {
        'farmers': run_query("SELECT COUNT(*) AS c FROM Farmers", fetchone=True)['c'],
        'orders':  run_query("SELECT COUNT(*) AS c FROM Orders",  fetchone=True)['c'],
        'crops':   run_query("SELECT COUNT(*) AS c FROM Crops",   fetchone=True)['c'],
        'soil':    run_query("SELECT COUNT(*) AS c FROM SoilReports", fetchone=True)['c'],
    }

    # Recent 5 farmers
    recent_farmers = run_query("""
        SELECT FarmerID, Name, Location, Contact
        FROM Farmers ORDER BY RegDate DESC LIMIT 5
    """)

    # Recent 5 orders with farmer & crop names (JOIN)
    recent_orders = run_query("""
        SELECT O.OrderID, F.Name AS FarmerName, C.Name AS CropName, O.Price
        FROM Orders O
        INNER JOIN Farmers F ON O.FarmerID = F.FarmerID
        INNER JOIN Crops C   ON O.CropID   = C.CropID
        ORDER BY O.OrderDate DESC LIMIT 5
    """)

    # Top 5 crops by order count (GROUP BY + aggregate)
    top_crops = run_query("""
        SELECT C.Name AS CropName,
               COUNT(O.OrderID) AS OrderCount,
               SUM(O.Price) AS TotalRevenue
        FROM Crops C
        JOIN Orders O ON C.CropID = O.CropID
        GROUP BY C.CropID, C.Name
        ORDER BY OrderCount DESC
        LIMIT 5
    """)

    # Average soil fertility by location
    soil_avg = run_query("""
        SELECT F.Location,
               ROUND(AVG(S.Nitrogen), 2)   AS AvgN,
               ROUND(AVG(S.Phosphorus), 2) AS AvgP,
               ROUND(AVG(S.Potassium), 2)  AS AvgK
        FROM SoilReports S
        JOIN LandDetails L ON S.LandID   = L.LandID
        JOIN Farmers F     ON L.FarmerID = F.FarmerID
        GROUP BY F.Location
        ORDER BY AvgN DESC
    """)

    return render_template('index.html',
        stats=stats,
        recent_farmers=recent_farmers,
        recent_orders=recent_orders,
        top_crops=top_crops,
        soil_avg=soil_avg
    )


# =============================================================
# ROUTE: Farmers                              [Owner: Member 1]
# GET  /farmers      → List all farmers
# POST /farmers/add  → Insert new farmer
# =============================================================
@app.route('/farmers')
def farmers():
    all_farmers = run_query("""
        SELECT FarmerID, Name, Location, Contact, Email, AadhaarNo, RegDate
        FROM Farmers ORDER BY FarmerID
    """)
    return render_template('farmers.html', farmers=all_farmers)


@app.route('/farmers/add', methods=['POST'])
def add_farmer():
    name     = request.form.get('name', '').strip()
    location = request.form.get('location', '').strip()
    contact  = request.form.get('contact', '').strip()
    email    = request.form.get('email', '').strip() or None
    aadhaar  = request.form.get('aadhaar', '').strip() or None

    if not name or not location or not contact:
        flash('Name, Location, and Contact are required.', 'error')
        return redirect(url_for('farmers'))

    try:
        run_insert("""
            INSERT INTO Farmers (Name, Location, Contact, Email, AadhaarNo)
            VALUES (%s, %s, %s, %s, %s)
        """, (name, location, contact, email, aadhaar))
        flash(f'Farmer "{name}" added successfully!', 'success')
    except Exception as e:
        flash(f'Error adding farmer: {e}', 'error')

    return redirect(url_for('farmers'))


# =============================================================
# ROUTE: Land Details                         [Owner: Member 1]
# GET  /land      → List all land parcels with farmer names
# POST /land/add  → Insert new land record
# =============================================================
@app.route('/land')
def land():
    all_land = run_query("""
        SELECT L.LandID, F.Name AS FarmerName, L.AreaInAcres,
               L.Village, L.District, L.State,
               L.SoilType, L.IrrigationType
        FROM LandDetails L
        JOIN Farmers F ON L.FarmerID = F.FarmerID
        ORDER BY L.LandID
    """)
    # Farmers list for the "Add Land" dropdown
    farmer_list = run_query("SELECT FarmerID, Name FROM Farmers ORDER BY Name")
    return render_template('land.html', lands=all_land, farmers=farmer_list)


@app.route('/land/add', methods=['POST'])
def add_land():
    farmer_id  = request.form.get('farmer_id')
    area       = request.form.get('area')
    village    = request.form.get('village', '').strip()
    district   = request.form.get('district', '').strip()
    state      = request.form.get('state', 'Karnataka').strip()
    soil_type  = request.form.get('soil_type', 'Alluvial')
    irrigation = request.form.get('irrigation', 'Rainfed')

    if not farmer_id or not area or not village or not district:
        flash('All fields are required.', 'error')
        return redirect(url_for('land'))

    try:
        run_insert("""
            INSERT INTO LandDetails (FarmerID, AreaInAcres, Village, District, State, SoilType, IrrigationType)
            VALUES (%s, %s, %s, %s, %s, %s, %s)
        """, (farmer_id, area, village, district, state, soil_type, irrigation))
        flash('Land record added successfully!', 'success')
    except Exception as e:
        flash(f'Error adding land: {e}', 'error')

    return redirect(url_for('land'))


# =============================================================
# ROUTE: Soil Reports                        [Owner: Member 2]
# GET  /soil      → List all soil reports with land & farmer info
# POST /soil/add  → Insert new soil report
# =============================================================
@app.route('/soil')
def soil():
    all_reports = run_query("""
        SELECT S.ReportID, F.Name AS FarmerName,
               L.LandID, L.Village, L.District,
               S.Nitrogen, S.Phosphorus, S.Potassium,
               S.pH, S.OrganicCarbon, S.TestDate
        FROM SoilReports S
        JOIN LandDetails L ON S.LandID   = L.LandID
        JOIN Farmers F     ON L.FarmerID = F.FarmerID
        ORDER BY S.TestDate DESC
    """)
    # Land list for dropdown
    land_list = run_query("""
        SELECT L.LandID, F.Name AS FarmerName, L.Village
        FROM LandDetails L
        JOIN Farmers F ON L.FarmerID = F.FarmerID
        ORDER BY F.Name
    """)
    return render_template('soil.html', reports=all_reports, lands=land_list)


@app.route('/soil/add', methods=['POST'])
def add_soil():
    land_id   = request.form.get('land_id')
    nitrogen  = request.form.get('nitrogen')
    phosphorus = request.form.get('phosphorus')
    potassium = request.form.get('potassium')
    ph        = request.form.get('ph')
    oc        = request.form.get('organic_carbon') or None

    if not all([land_id, nitrogen, phosphorus, potassium, ph]):
        flash('All NPK and pH fields are required.', 'error')
        return redirect(url_for('soil'))

    try:
        run_insert("""
            INSERT INTO SoilReports (LandID, Nitrogen, Phosphorus, Potassium, pH, OrganicCarbon)
            VALUES (%s, %s, %s, %s, %s, %s)
        """, (land_id, nitrogen, phosphorus, potassium, ph, oc))
        flash('Soil report added successfully!', 'success')
    except Exception as e:
        flash(f'Error adding soil report: {e}', 'error')

    return redirect(url_for('soil'))


# =============================================================
# ROUTE: Crop Recommendation                 [Owner: Member 2]
# GET /recommend           → Show form + all land list
# GET /recommend/<land_id> → Call RecommendCrop() function
# =============================================================
@app.route('/recommend')
def recommend():
    # All lands with soil reports for the dropdown
    land_list = run_query("""
        SELECT L.LandID, F.Name AS FarmerName, L.Village, L.District
        FROM LandDetails L
        JOIN Farmers F ON L.FarmerID = F.FarmerID
        WHERE EXISTS (SELECT 1 FROM SoilReports S WHERE S.LandID = L.LandID)
        ORDER BY F.Name
    """)
    return render_template('recommend.html', lands=land_list,
                           result=None, selected_land=None)


@app.route('/recommend/<int:land_id>')
def recommend_for_land(land_id):
    # Land info
    land_info = run_query("""
        SELECT L.LandID, F.Name AS FarmerName, L.Village, L.District,
               S.Nitrogen, S.Phosphorus, S.Potassium, S.pH
        FROM LandDetails L
        JOIN Farmers F     ON L.FarmerID = F.FarmerID
        JOIN SoilReports S ON S.LandID   = L.LandID
        WHERE L.LandID = %s
        ORDER BY S.TestDate DESC LIMIT 1
    """, (land_id,), fetchone=True)

    # Call the RecommendCrop MySQL function
    recommended = run_query(
        "SELECT RecommendCrop(%s) AS CropName", (land_id,), fetchone=True
    )

    # Also get all matching crops (not just the top one)
    all_matches = run_query("""
        SELECT C.Name AS CropName, C.Season, C.BasePrice
        FROM Crops C, SoilReports S
        WHERE S.LandID = %s
          AND S.Nitrogen   BETWEEN C.MinNitrogen   AND C.MaxNitrogen
          AND S.Phosphorus BETWEEN C.MinPhosphorus AND C.MaxPhosphorus
          AND S.Potassium  BETWEEN C.MinPotassium  AND C.MaxPotassium
        ORDER BY C.BasePrice DESC
    """, (land_id,))

    # Dropdown list
    land_list = run_query("""
        SELECT L.LandID, F.Name AS FarmerName, L.Village, L.District
        FROM LandDetails L
        JOIN Farmers F ON L.FarmerID = F.FarmerID
        WHERE EXISTS (SELECT 1 FROM SoilReports S WHERE S.LandID = L.LandID)
        ORDER BY F.Name
    """)

    return render_template('recommend.html',
        lands=land_list,
        selected_land=land_info,
        result=recommended,
        all_matches=all_matches
    )


# =============================================================
# ROUTE: Buyers                              [Owner: Member 3]
# GET  /buyers      → List all buyers
# POST /buyers/add  → Insert new buyer
# =============================================================
@app.route('/buyers')
def buyers():
    all_buyers = run_query("""
        SELECT BuyerID, Name, Location, Contact, Email,
               CompanyName, BuyerType, RegDate
        FROM Buyers ORDER BY BuyerID
    """)
    return render_template('buyers.html', buyers=all_buyers)


@app.route('/buyers/add', methods=['POST'])
def add_buyer():
    name      = request.form.get('name', '').strip()
    location  = request.form.get('location', '').strip()
    contact   = request.form.get('contact', '').strip()
    email     = request.form.get('email', '').strip() or None
    company   = request.form.get('company', '').strip() or None
    btype     = request.form.get('buyer_type', 'Wholesaler')

    if not name or not location or not contact:
        flash('Name, Location, and Contact are required.', 'error')
        return redirect(url_for('buyers'))

    try:
        run_insert("""
            INSERT INTO Buyers (Name, Location, Contact, Email, CompanyName, BuyerType)
            VALUES (%s, %s, %s, %s, %s, %s)
        """, (name, location, contact, email, company, btype))
        flash(f'Buyer "{name}" added successfully!', 'success')
    except Exception as e:
        flash(f'Error adding buyer: {e}', 'error')

    return redirect(url_for('buyers'))


# =============================================================
# ROUTE: Orders                              [Owner: Member 3]
# GET  /orders          → List all orders with JOINs
# POST /orders/place    → Call GenerateOrder stored procedure
# =============================================================
@app.route('/orders')
def orders():
    # All orders with farmer, buyer, crop names (multi-table JOIN)
    all_orders = run_query("""
        SELECT O.OrderID, F.Name AS FarmerName, B.Name AS BuyerName,
               C.Name AS CropName, O.Quantity, O.Price,
               O.OrderDate, O.Status
        FROM Orders O
        INNER JOIN Farmers F ON O.FarmerID = F.FarmerID
        INNER JOIN Buyers B  ON O.BuyerID  = B.BuyerID
        INNER JOIN Crops C   ON O.CropID   = C.CropID
        ORDER BY O.OrderDate DESC
    """)

    # Dropdowns for the "Place Order" form
    farmer_list = run_query("SELECT FarmerID, Name FROM Farmers ORDER BY Name")
    buyer_list  = run_query("SELECT BuyerID, Name FROM Buyers ORDER BY Name")
    crop_list   = run_query("SELECT CropID, Name, BasePrice FROM Crops ORDER BY Name")

    return render_template('orders.html',
        orders=all_orders,
        farmers=farmer_list,
        buyers=buyer_list,
        crops=crop_list
    )


@app.route('/orders/place', methods=['POST'])
def place_order():
    farmer_id = request.form.get('farmer_id')
    buyer_id  = request.form.get('buyer_id')
    crop_id   = request.form.get('crop_id')
    quantity  = request.form.get('quantity')
    price     = request.form.get('price')

    if not all([farmer_id, buyer_id, crop_id, quantity, price]):
        flash('All fields are required to place an order.', 'error')
        return redirect(url_for('orders'))

    try:
        # Call the GenerateOrder stored procedure
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.callproc('GenerateOrder', (
            int(farmer_id), int(buyer_id), int(crop_id),
            float(quantity), float(price)
        ))
        # Fetch the result from the procedure
        for result in cursor.stored_results():
            row = result.fetchone()
            if row and 'Message' in row:
                flash(row['Message'], 'success')
                break
        else:
            flash('Order placed successfully!', 'success')
        cursor.close()
        conn.close()
    except Exception as e:
        flash(f'Error placing order: {e}', 'error')

    return redirect(url_for('orders'))


# =============================================================
# ROUTE: Reports (Profit Reports)            [Owner: Member 4]
# GET /reports → Call FarmerSalesReport cursor procedure
# =============================================================
@app.route('/reports')
def reports():
    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)

        # Call the cursor-based stored procedure
        cursor.callproc('FarmerSalesReport')

        report_data = []
        summary = None

        # The procedure returns 2 result sets:
        #   1. Full farmer report table
        #   2. Summary row (totals)
        for i, result in enumerate(cursor.stored_results()):
            rows = result.fetchall()
            if i == 0:
                report_data = rows     # Farmer-wise report
            elif i == 1 and rows:
                summary = rows[0]       # Summary totals

        cursor.close()
        conn.close()
    except Exception as e:
        flash(f'Error generating report: {e}', 'error')
        report_data = []
        summary = None

    # Also get individual farmer profit via CalculateProfit
    # (shown as a separate section)
    farmer_list = run_query("SELECT FarmerID, Name FROM Farmers ORDER BY Name")

    return render_template('reports.html',
        report=report_data,
        summary=summary,
        farmers=farmer_list
    )


@app.route('/reports/profit/<int:farmer_id>')
def farmer_profit(farmer_id):
    """Call CalculateProfit procedure for a specific farmer."""
    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.callproc('CalculateProfit', (farmer_id,))

        profit_data = None
        for result in cursor.stored_results():
            profit_data = result.fetchone()
            break

        cursor.close()
        conn.close()
    except Exception as e:
        flash(f'Error calculating profit: {e}', 'error')
        profit_data = None

    # Re-fetch report data for the full page
    report_data = []
    summary = None
    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.callproc('FarmerSalesReport')
        for i, result in enumerate(cursor.stored_results()):
            rows = result.fetchall()
            if i == 0:
                report_data = rows
            elif i == 1 and rows:
                summary = rows[0]
        cursor.close()
        conn.close()
    except:
        pass

    farmer_list = run_query("SELECT FarmerID, Name FROM Farmers ORDER BY Name")

    return render_template('reports.html',
        report=report_data,
        summary=summary,
        farmers=farmer_list,
        profit=profit_data
    )


# =============================================================
# ROUTE: Admin / Roles                       [Owner: Member 4]
# GET /admin → Show database users and grants (DCL demo)
# =============================================================
@app.route('/admin')
def admin():
    # Show database tables and their row counts
    table_counts = run_query("""
        SELECT TABLE_NAME AS TableName,
               TABLE_ROWS AS RowCount
        FROM INFORMATION_SCHEMA.TABLES
        WHERE TABLE_SCHEMA = 'smartagrihub'
        ORDER BY TABLE_NAME
    """)

    # Show recent order log entries (trigger audit trail)
    order_log = run_query("""
        SELECT LogID, OrderID, FarmerID, BuyerID,
               Price, LogTimestamp, Action
        FROM OrderLog
        ORDER BY LogTimestamp DESC
        LIMIT 10
    """)

    return render_template('admin.html',
        tables=table_counts,
        order_log=order_log
    )


# =============================================================
# ROUTE: ML-Based Crop Recommendation       [NEW - ML Integration]
# GET  /ml-recommend           → Show ML prediction form
# POST /ml-recommend/predict   → Make prediction via ML model
# =============================================================
@app.route('/ml-recommend')
def ml_recommend():
    """Display ML-based crop recommendation form."""
    # Fetch all lands for reference
    land_list = run_query("""
        SELECT L.LandID, F.Name AS FarmerName, L.Village, L.District,
               L.SoilType, L.IrrigationType,
               S.Nitrogen, S.Phosphorus, S.Potassium, S.pH
        FROM LandDetails L
        JOIN Farmers F ON L.FarmerID = F.FarmerID
        LEFT JOIN (
            SELECT LandID, Nitrogen, Phosphorus, Potassium, pH
            FROM SoilReports
            WHERE (LandID, TestDate) IN (
                SELECT LandID, MAX(TestDate)
                FROM SoilReports
                GROUP BY LandID
            )
        ) S ON L.LandID = S.LandID
        ORDER BY F.Name
    """)
    
    return render_template('ml_recommend.html', lands=land_list, prediction=None)


@app.route('/ml-recommend/predict', methods=['POST'])
def ml_predict():
    """Make ML-based crop prediction."""
    try:
        # Get input data
        input_type = request.form.get('input_type', 'manual')
        
        if input_type == 'land':
            # Get from land ID
            land_id = request.form.get('land_id')
            land_data = run_query("""
                SELECT L.LandID, F.Name AS FarmerName, L.Village, L.District,
                       L.SoilType, L.IrrigationType,
                       S.Nitrogen, S.Phosphorus, S.Potassium, S.pH
                FROM LandDetails L
                JOIN Farmers F ON L.FarmerID = F.FarmerID
                LEFT JOIN SoilReports S ON L.LandID = S.LandID
                WHERE L.LandID = %s
                ORDER BY S.TestDate DESC LIMIT 1
            """, (land_id,), fetchone=True)
            
            if not land_data:
                flash('Land or soil data not found.', 'error')
                return redirect(url_for('ml_recommend'))
            
            N = land_data.get('Nitrogen', 50)
            P = land_data.get('Phosphorus', 40)
            K = land_data.get('Potassium', 40)
        else:
            # Manual input
            N = float(request.form.get('nitrogen', 50))
            P = float(request.form.get('phosphorus', 40))
            K = float(request.form.get('potassium', 40))
        
        temperature = float(request.form.get('temperature', 25))
        humidity = float(request.form.get('humidity', 70))
        ph = float(request.form.get('ph', 7.0))
        rainfall = float(request.form.get('rainfall', 100))
        
        # Load ML model and predict
        if not os.path.exists('models/crop_model.pkl'):
            flash('⚠️ ML model not found. Please run: python ml_model.py', 'error')
            return redirect(url_for('ml_recommend'))
        
        predictor = CropPredictor()
        prediction = predictor.predict(
            N=N, P=P, K=K,
            temperature=temperature,
            humidity=humidity,
            ph=ph,
            rainfall=rainfall
        )
        
        # Format prediction for display
        land_list = run_query("""
            SELECT L.LandID, F.Name AS FarmerName, L.Village, L.District
            FROM LandDetails L
            JOIN Farmers F ON L.FarmerID = F.FarmerID
            ORDER BY F.Name LIMIT 20
        """)
        
        return render_template('ml_recommend.html',
            lands=land_list,
            prediction=prediction,
            input_params={
                'N': N, 'P': P, 'K': K,
                'temperature': temperature,
                'humidity': humidity,
                'ph': ph,
                'rainfall': rainfall
            }
        )
        
    except Exception as e:
        flash(f'Error making prediction: {str(e)}', 'error')
        return redirect(url_for('ml_recommend'))


@app.route('/api/ml-predict', methods=['POST'])
def api_ml_predict():
    """
    API endpoint for ML predictions (JSON response).
    Used for AJAX calls from frontend.
    """
    try:
        data = request.get_json()
        
        if not os.path.exists('models/crop_model.pkl'):
            return jsonify({'error': 'ML model not found'}), 500
        
        predictor = CropPredictor()
        prediction = predictor.predict(
            N=float(data.get('N', 50)),
            P=float(data.get('P', 40)),
            K=float(data.get('K', 40)),
            temperature=float(data.get('temperature', 25)),
            humidity=float(data.get('humidity', 70)),
            ph=float(data.get('ph', 7.0)),
            rainfall=float(data.get('rainfall', 100))
        )
        
        return jsonify({
            'success': True,
            'primary_crop': prediction['primary_recommendation'],
            'confidence': prediction['confidence'],
            'top_3': prediction['top_3_recommendations'],
            'characteristics': prediction['characteristics']
        })
        
    except Exception as e:
        return jsonify({'error': str(e)}), 400


# =============================================================
# RUN THE APP
# =============================================================
if __name__ == '__main__':
    app.run(debug=True, port=5000)
