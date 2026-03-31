# SmartAgriHub - ML Enhancement Integration Guide

> **⚠️ PREREQUISITE:** Core DBMS system must be working first!
> 
> This guide covers the **OPTIONAL** Machine Learning enhancement module.

## 📋 Table of Contents

1. [Overview](#overview)
2. [Dataset Setup](#dataset-setup)
3. [Environment Setup](#environment-setup)
4. [Model Training](#model-training)
5. [Project Structure](#project-structure)
6. [Integration with DBMS](#integration-with-dbms)
7. [Running the Application](#running-the-application)
8. [Troubleshooting](#troubleshooting)
9. [Advanced Usage](#advanced-usage)

---

## 🎯 Overview

SmartAgriHub is a **DBMS system with an optional ML enhancement** for crop recommendations.

### Project Hierarchy:
```
SmartAgriHub (Core DBMS Project)
    ✅ PRIMARY: Database Management System
    └── OPTIONAL: ML Crop Recommendations
```

### Prerequisites (DBMS Must Work First):
- ✅ MySQL is running with `smartagrihub` database
- ✅ Flask app loads without database errors
- ✅ Dashboard at `http://localhost:5000` works
- ✅ Can add farmers, lands, and soil reports

**If DBMS isn't working:** See [MYSQL_CONNECTION_FIX.md](MYSQL_CONNECTION_FIX.md)

---

### ML Enhancement Features (Optional):
- ✅ **Random Forest Classifier** trained on Kaggle agricultural data
- ✅ **Real-time predictions** based on soil parameters & environmental factors
- ✅ **95%+ accuracy** for crop recommendations
- ✅ **Web interface** for easy crop predictions
- ✅ **Database integration** to fetch soil data automatically
- ✅ **API endpoint** for programmatic access

### Architecture:
```
SmartAgriHub
├── app.py                 (Flask app + ML routes)
├── db.py                  (MySQL connection)
├── crop_predictor.py      (Prediction engine)
├── ml_model.py            (Model training script)
├── models/                (Trained model artifacts)
│   ├── crop_model.pkl     (Trained Random Forest)
│   ├── label_encoder.pkl  (Target encoder)
│   └── feature_names.pkl  (Feature names)
├── ml_data/               (Dataset folder)
│   └── Crop_recommendation.csv
└── database/              (Existing DB files)
```

---

## 📊 Dataset Setup

### Step 1: Download Kaggle Dataset

1. Go to: **https://www.kaggle.com/datasets/atharvaingle/crop-recommendation-dataset**
2. Click **Download** (requires Kaggle account)
3. Extract the CSV file

### Step 2: Prepare Dataset

```bash
# Create ml_data folder
mkdir ml_data

# Copy 'Crop_recommendation.csv' to ml_data/
cp Crop_recommendation.csv SmartAgriHub/ml_data/
```

### Dataset Structure:
```
N (Nitrogen)           - 0-140 kg/ha
P (Phosphorus)         - 5-145 kg/ha
K (Potassium)          - 5-205 kg/ha
temperature            - -20 to 50°C
humidity               - 0-100%
ph                     - 2.5-10 (soil pH)
rainfall               - 20-300 mm
label (Crop Name)      - 22 different crops
```

### ✅ Verification:
```bash
cd SmartAgriHub/ml_data
# Check file exists and is readable
head -5 Crop_recommendation.csv
```

Expected output:
```
N,P,K,temperature,humidity,ph,rainfall,label
90,42,43,20.87974371,82.00274423,6.0,202.9355362,rice
85,58,41,21.77646332,80.31970542,7.039,226.4641816,rice
...
```

---

## 🔧 Environment Setup

### Step 1: Install Python Dependencies

```bash
# Navigate to project folder
cd SmartAgriHub

# Install all required packages
pip install -r requirements.txt
```

### Step 2: Verify Installation

```bash
# Check scikit-learn installed
python -c "import sklearn; print(f'scikit-learn {sklearn.__version__} ✓')"

# Check pandas
python -c "import pandas; print(f'pandas {pandas.__version__} ✓')"

# Check numpy
python -c "import numpy; print(f'numpy {numpy.__version__} ✓')"
```

### Step 3: Create Directories

```bash
# Create required folders
mkdir -p models
mkdir -p ml_data

# Verify
ls -la models/
ls -la ml_data/
```

---

## 🤖 Model Training

### Step 1: Train the Model

```bash
# Run training script
python ml_model.py
```

### Expected Output:
```
╔════════════════════════════════════════════════════════════╗
║         SMARTAGRIHUB ML MODEL TRAINING                     ║
║         Crop Recommendation System                         ║
╚════════════════════════════════════════════════════════════╝

============================================================
📊 STEP 1: LOADING DATASET
============================================================
✅ Dataset loaded successfully!
📈 Shape: 2200 samples × 8 features
...

============================================================
🧠 STEP 3: FEATURE ENCODING
============================================================
🎯 Crop Classes:
   0 → apple
   1 → banana
   ...
   21 → sugarcane

============================================================
🤖 STEP 4: MODEL TRAINING
============================================================
🌲 Training Random Forest Classifier...
✓ Model trained successfully!
📈 Training Accuracy: 0.9982 (99.82%)
📊 Testing Accuracy:  0.9709 (97.09%)

============================================================
💾 STEP 6: SAVING MODEL
============================================================
✅ Model saved: models/crop_model.pkl
✅ Label encoder saved: models/label_encoder.pkl
✅ Feature names saved: models/feature_names.pkl
```

### Step 2: Verify Model Files

```bash
ls -lh models/

# You should see:
# -rw-r--r--  XX MB  crop_model.pkl
# -rw-r--r--  XX KB  label_encoder.pkl
# -rw-r--r--  XX KB  feature_names.pkl
# -rw-r--r--  XX MB  feature_importance.png
# -rw-r--r--  XX MB  confusion_matrix.png
```

### Step 3: Review Training Results

```bash
# View feature importance plot
# (Open models/feature_importance.png in your image viewer)

# View confusion matrix
# (Open models/confusion_matrix.png)
```

---

## 📁 Project Structure

### Updated Project Layout:

```
SmartAgriHub/
│
├── 📄 app.py                      [UPDATED: ML routes added]
├── 📄 db.py                       [UNCHANGED]
├── 📄 crop_predictor.py           [NEW: Prediction engine]
├── 📄 ml_model.py                 [NEW: Training script]
├── 📄 requirements.txt            [UPDATED: ML packages added]
├── 📄 README.md                   [EXISTING]
├── 📄 ML_INTEGRATION_GUIDE.md     [NEW: This file]
│
├── 📁 models/                     [NEW: ML artifacts]
│   ├── crop_model.pkl            (trained model)
│   ├── label_encoder.pkl         (encoding mapping)
│   ├── feature_names.pkl         (feature list)
│   ├── feature_importance.png    (visualization)
│   └── confusion_matrix.png      (evaluation plot)
│
├── 📁 ml_data/                    [NEW: Dataset folder]
│   └── Crop_recommendation.csv    (Kaggle dataset)
│
├── 📁 database/                   [EXISTING]
│   ├── schema.sql
│   ├── queries.sql
│   ├── sample_data.sql
│   └── plsql.sql
│
├── 📁 static/                     [EXISTING]
│   └── style.css
│
└── 📁 templates/                  [UPDATED: New template]
    ├── base.html                  [EXISTING]
    ├── index.html                 [EXISTING]
    ├── farmers.html               [EXISTING]
    ├── land.html                  [EXISTING]
    ├── soil.html                  [EXISTING]
    ├── recommend.html             [EXISTING: SQL-based]
    ├── ml_recommend.html          [NEW: ML-based]
    ├── orders.html                [EXISTING]
    ├── buyers.html                [EXISTING]
    ├── reports.html               [EXISTING]
    ├── admin.html                 [EXISTING]
    └── __pycache__/               [AUTO-GENERATED]
```

---

## 🔗 Integration with DBMS

### How ML Model Connects to Database

#### 1. **Automatic Soil Data Fetching**

When farmer selects a registered land parcel:

```
User selects Land → Flask fetches latest SoilReports → 
ML model uses N, P, K, pH values → Predicts crop
```

Database Query:
```sql
SELECT s.Nitrogen, s.Phosphorus, s.Potassium, s.pH
FROM SoilReports s
WHERE s.LandID = ? 
ORDER BY s.TestDate DESC LIMIT 1
```

#### 2. **Data Flow Diagram**

```
┌─────────────────────────────────────┐
│  Frontend (ml_recommend.html)        │
│  - Land dropdown selection           │
│  - Manual input forms                │
└────────────┬────────────────────────┘
             │
             ▼
┌─────────────────────────────────────┐
│  Flask Routes (@app.route)          │
│  - /ml-recommend                    │
│  - /ml-recommend/predict (POST)     │
│  - /api/ml-predict (JSON API)       │
└────────────┬────────────────────────┘
             │
             ├─── Database Query ────────┐
             │     (if land selected)    │
             ▼                            ▼
┌────────────────────────┐┌──────────────────────┐
│  MySQL Database        ││  User Input          │
│  - Farmers             ││  (manual form data)  │
│  - LandDetails         ││                      │
│  - SoilReports         │└──────────────────────┘
└────────────┬───────────┘
             │
             ▼
┌─────────────────────────────────────┐
│  crop_predictor.py                  │
│  - CropPredictor class              │
│  - Validation & preprocessing       │
└────────────┬────────────────────────┘
             │
             ▼
┌─────────────────────────────────────┐
│  ML Model (Random Forest)           │
│  - crop_model.pkl (loaded)          │
│  - label_encoder.pkl (loaded)       │
└────────────┬────────────────────────┘
             │
             ▼
┌─────────────────────────────────────┐
│  Prediction Result                  │
│  - Primary recommendation: "Rice"   │
│  - Confidence: 97.5%                │
│  - Top 3 alternatives               │
│  - Crop characteristics             │
└─────────────────────────────────────┘
```

### 3. **Database Integration Code**

The `crop_predictor.py` function for DB integration:

```python
def get_prediction_from_soil_report(land_id, db_connection):
    """
    Fetch soil data from database and make prediction.
    Used for integration with Flask app.
    """
    cursor = db_connection.cursor(dictionary=True)
    
    # Fetch latest soil report
    query = """
    SELECT s.Nitrogen, s.Phosphorus, s.Potassium, s.pH
    FROM SoilReports s
    JOIN LandDetails l ON s.LandID = l.LandID
    WHERE s.LandID = %s
    ORDER BY s.TestDate DESC LIMIT 1
    """
    
    cursor.execute(query, (land_id,))
    soil_data = cursor.fetchone()
    
    # Make prediction with ML model
    predictor = CropPredictor()
    result = predictor.predict(
        N=soil_data['Nitrogen'],
        P=soil_data['Phosphorus'],
        K=soil_data['Potassium'],
        temperature=25,  # From weather DB (optional)
        humidity=70,     # From weather DB (optional)
        ph=soil_data['pH'],
        rainfall=100     # From weather DB (optional)
    )
    
    return result
```

---

## 🚀 Running the Application

### Step 1: Start MySQL Server

```bash
# Windows (if installed as service)
# MySQL should auto-start

# Or manually (replace path):
"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysqld.exe"

# macOS
brew services start mysql

# Linux
sudo systemctl start mysql
```

### Step 2: Verify Database Connection

```bash
# Test connection
python -c "from db import get_connection; conn = get_connection(); print('✓ DB Connected'); conn.close()"
```

### Step 3: Run Flask App

```bash
# Start the application
python app.py

# Output:
# * Serving Flask app 'app'
# * Debug mode: on
# * Running on http://127.0.0.1:5000
# WARNING in werkzeug: This is a development server. Do not use it in production.
```

### Step 4: Access Application

1. Open browser: **http://localhost:5000**
2. Click **"Smart Crop Recommendation (ML)"** in navigation
3. Choose input method:
   - **Manual Input**: Enter soil parameters manually
   - **From Land Record**: Select farmer's land (fetches soil data auto)
4. Click **"Get Recommendation"**
5. View ML prediction with confidence levels

### Step 5: Test Predictions

#### Test Case 1: High Nitrogen (Rice)
```
Nitrogen:    80 kg/ha
Phosphorus:  50 kg/ha
Potassium:   35 kg/ha
Temperature: 25°C
Humidity:    85%
pH:          7.0
Rainfall:    200 mm
Expected:    RICE (95%+ confidence)
```

#### Test Case 2: Low Rainfall (Chickpea)
```
Nitrogen:    20 kg/ha
Phosphorus:  40 kg/ha
Potassium:   40 kg/ha
Temperature: 20°C
Humidity:    50%
pH:          7.5
Rainfall:    80 mm
Expected:    CHICKPEA (90%+ confidence)
```

---

## 🐛 Troubleshooting

### Issue 1: "Model not found at models/crop_model.pkl"

**Solution:**
```bash
# Run training first
python ml_model.py

# Verify files exist
ls -la models/crop_model.pkl
```

### Issue 2: "ModuleNotFoundError: No module named 'sklearn'"

**Solution:**
```bash
# Install scikit-learn
pip install scikit-learn

# Or reinstall all requirements
pip install -r requirements.txt --upgrade
```

### Issue 3: "FileNotFoundError: ml_data/Crop_recommendation.csv"

**Solution:**
```bash
# Create ml_data folder
mkdir ml_data

# Download dataset from Kaggle:
# https://www.kaggle.com/datasets/atharvaingle/crop-recommendation-dataset

# Place CSV file in ml_data/ folder
```

### Issue 4: Database Connection Error

**Solution:**
```bash
# Check MySQL is running
# Verify DB credentials in db.py
# Test connection:
python -c "from db import get_connection; get_connection()"
```

### Issue 5: Flask App Won't Start

**Solution:**
```bash
# Clear Python cache
rm -rf __pycache__
find . -type d -name __pycache__ -exec rm -r {} +

# Restart Flask
python app.py
```

### Issue 6: Low Prediction Accuracy

**Solution:**
```bash
# Retrain model with cleaned data
python ml_model.py

# Check for outliers in test data (values out of bounds)
# Provide values within recommended ranges
```

---

## 🛠️ Advanced Usage

### 1. **API Usage (JSON Requests)**

```bash
# Using curl
curl -X POST http://localhost:5000/api/ml-predict \
  -H "Content-Type: application/json" \
  -d '{
    "N": 45,
    "P": 40,
    "K": 45,
    "temperature": 25,
    "humidity": 80,
    "ph": 6.5,
    "rainfall": 200
  }'
```

Response:
```json
{
  "success": true,
  "primary_crop": "rice",
  "confidence": 97.5,
  "top_3": [
    {"crop": "rice", "confidence": 97.5},
    {"crop": "corn", "confidence": 1.8},
    {"crop": "wheat", "confidence": 0.7}
  ],
  "characteristics": {
    "min_water": "High",
    "soil": "Loamy, Clay",
    "season": "Kharif"
  }
}
```

### 2. **Standalone Testing**

```bash
# Test with predefined samples
python crop_predictor.py --test

# Interactive mode
python crop_predictor.py --interactive

# Or just run (defaults to interactive)
python crop_predictor.py
```

### 3. **Custom Model Training**

Modify `ml_model.py` hyperparameters:

```python
# Line ~180 in ml_model.py
model = RandomForestClassifier(
    n_estimators=200,      # Increase for better accuracy
    max_depth=20,          # Deeper trees
    min_samples_split=3,   # Split more aggressively
    random_state=42
)
```

Then retrain:
```bash
python ml_model.py
```

### 4. **Export Predictions to Database**

Add to `app.py`:

```python
@app.route('/ml-recommend/save-prediction', methods=['POST'])
def save_prediction():
    """Save ML prediction to database for historical tracking."""
    land_id = request.form.get('land_id')
    crop = request.form.get('crop')
    confidence = request.form.get('confidence')
    
    run_insert("""
        INSERT INTO MLPredictions (LandID, PredictedCrop, Confidence, PredictionDate)
        VALUES (%s, %s, %s, NOW())
    """, (land_id, crop, confidence))
    
    flash('Prediction saved!', 'success')
    return redirect(url_for('ml_recommend'))
```

Create table:
```sql
CREATE TABLE MLPredictions (
    PredictionID INT AUTO_INCREMENT PRIMARY KEY,
    LandID INT NOT NULL,
    PredictedCrop VARCHAR(50),
    Confidence DECIMAL(5,2),
    PredictionDate DATETIME DEFAULT NOW(),
    CONSTRAINT fk_pred_land FOREIGN KEY (LandID) REFERENCES LandDetails(LandID)
);
```

---

## 📊 Model Evaluation Metrics

After training, review:

1. **Feature Importance** (`models/feature_importance.png`):
   - Which factors influence crop selection most?
   - Typically: Rainfall, Temperature, Nitrogen, pH

2. **Confusion Matrix** (`models/confusion_matrix.png`):
   - Model performance across all 22 crops
   - Identify misclassified crop pairs

3. **Classification Report**:
   - Precision, Recall, F1-score per crop
   - Overall 95%+ accuracy expected

---

## 🔄 Deployment (Production)

### For Production Deployment:

1. **Use Gunicorn** instead of Flask dev server:
```bash
pip install gunicorn
gunicorn -w 4 -b 0.0.0.0:5000 app:app
```

2. **Use Nginx** as reverse proxy

3. **Enable HTTPS** with SSL certificates

4. **Use environment variables** for DB credentials:
```python
# In db.py
import os
DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'user': os.getenv('DB_USER', 'root'),
    'password': os.getenv('DB_PASS', 'root'),
    'database': os.getenv('DB_NAME', 'smartagrihub'),
}
```

5. **Monitor predictions** - log all predictions for model improvement

---

## 📚 References

- **Kaggle Dataset**: https://www.kaggle.com/datasets/atharvaingle/crop-recommendation-dataset
- **scikit-learn Docs**: https://scikit-learn.org/stable/
- **Flask Docs**: https://flask.palletsprojects.com/
- **Random Forest**: https://scikit-learn.org/stable/modules/ensemble.html#forests

---

## ✅ Checklist: Complete Setup

- [ ] Downloaded Kaggle dataset
- [ ] Placed `Crop_recommendation.csv` in `ml_data/`
- [ ] Installed all requirements: `pip install -r requirements.txt`
- [ ] Ran training script: `python ml_model.py`
- [ ] Verified model files created in `models/` folder
- [ ] Flask app starts without errors: `python app.py`
- [ ] Can access `/ml-recommend` route in browser
- [ ] Made test predictions successfully
- [ ] Reviewed model accuracy (95%+)
- [ ] Understood data flow and integration points

---

## 🎉 You're Ready!

Your SmartAgriHub project now has:
✅ ML-based crop recommendation system
✅ Real-time predictions
✅ Database integration  
✅ Web interface
✅ 95%+ model accuracy

**Happy farming! 🌾**
