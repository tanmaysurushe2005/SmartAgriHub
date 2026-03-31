# =============================================================
# SmartAgriHub — ml_model.py
# Machine Learning Model for Crop Recommendation
# =============================================================
# This script trains a Random Forest classifier on the Kaggle
# crop recommendation dataset and saves the model for predictions.
#
# Dataset: https://www.kaggle.com/datasets/atharvaingle/crop-recommendation-dataset
#
# Run:  python ml_model.py
# Output: crop_model.pkl (trained model), feature_scaler.pkl (optional)
# =============================================================

import pandas as pd
import numpy as np
import pickle
import warnings
from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import accuracy_score, confusion_matrix, classification_report
from sklearn.preprocessing import LabelEncoder
import matplotlib.pyplot as plt
import seaborn as sns

warnings.filterwarnings('ignore')

# =============================================================
# CONFIGURATION
# =============================================================
DATASET_PATH = "ml_data/Crop_recommendation.csv"  # Download from Kaggle
MODEL_PATH = "models/crop_model.pkl"
LABEL_ENCODER_PATH = "models/label_encoder.pkl"
FEATURE_NAMES_PATH = "models/feature_names.pkl"

# Create directories if they don't exist
import os
os.makedirs("models", exist_ok=True)
os.makedirs("ml_data", exist_ok=True)

# =============================================================
# STEP 1: LOAD & EXPLORE DATASET
# =============================================================
def load_dataset(filepath):
    """Load and display dataset information."""
    print("\n" + "="*60)
    print("📊 STEP 1: LOADING DATASET")
    print("="*60)
    
    try:
        df = pd.read_csv(filepath)
        print(f"✅ Dataset loaded successfully!")
        print(f"📈 Shape: {df.shape[0]} samples × {df.shape[1]} features")
        print(f"\n📋 Column Names & Types:")
        print(df.dtypes)
        print(f"\n📊 Dataset Preview:")
        print(df.head(10))
        print(f"\n🎯 Target Variable Distribution:")
        print(df.iloc[:, -1].value_counts())
        
        return df
    except FileNotFoundError:
        print(f"❌ Dataset not found at {filepath}")
        print("📥 Please download from: https://www.kaggle.com/datasets/atharvaingle/crop-recommendation-dataset")
        print("📂 Extract and place 'Crop_recommendation.csv' in 'ml_data/' folder")
        raise

# =============================================================
# STEP 2: DATA PREPROCESSING
# =============================================================
def preprocess_data(df):
    """
    Clean, transform, and prepare data for training.
    Handles missing values, outliers, and feature engineering.
    """
    print("\n" + "="*60)
    print("🔧 STEP 2: DATA PREPROCESSING")
    print("="*60)
    
    # Check for missing values
    print(f"\n❓ Missing Values:")
    missing = df.isnull().sum()
    if missing.sum() == 0:
        print("✅ No missing values found!")
    else:
        print(missing[missing > 0])
        df = df.dropna()
        print(f"✅ Removed rows with missing values. New shape: {df.shape}")
    
    # Handle duplicates
    duplicates = df.duplicated().sum()
    if duplicates > 0:
        print(f"⚠️  Found {duplicates} duplicate rows")
        df = df.drop_duplicates()
        print(f"✅ Removed duplicates. New shape: {df.shape}")
    
    # Handle outliers using IQR method for numerical columns
    print(f"\n📌 Handling Outliers (IQR Method):")
    numeric_cols = df.iloc[:, :-1].columns
    initial_size = len(df)
    
    for col in numeric_cols:
        Q1 = df[col].quantile(0.25)
        Q3 = df[col].quantile(0.75)
        IQR = Q3 - Q1
        lower_bound = Q1 - 3 * IQR
        upper_bound = Q3 + 3 * IQR
        
        # Keep only values within bounds
        df = df[(df[col] >= lower_bound) & (df[col] <= upper_bound)]
    
    outliers_removed = initial_size - len(df)
    if outliers_removed > 0:
        print(f"✅ Removed {outliers_removed} outlier samples")
    else:
        print(f"✅ No significant outliers found")
    
    # Normalize numerical features to 0-100 scale for better visualization
    print(f"\n📊 Feature Statistics After Cleaning:")
    print(df.iloc[:, :-1].describe().T)
    
    return df

# =============================================================
# STEP 3: FEATURE ENGINEERING & ENCODING
# =============================================================
def encode_features(X, y):
    """
    Encode categorical features and prepare training data.
    """
    print("\n" + "="*60)
    print("🧠 STEP 3: FEATURE ENCODING")
    print("="*60)
    
    # If there are categorical columns, encode them
    categorical_cols = X.select_dtypes(include=['object']).columns
    if len(categorical_cols) > 0:
        print(f"🔤 Found categorical columns: {list(categorical_cols)}")
        for col in categorical_cols:
            le = LabelEncoder()
            X[col] = le.fit_transform(X[col])
            print(f"✅ Encoded {col}: {dict(zip(le.classes_, le.transform(le.classes_)))}")
    
    # Encode target variable
    le_target = LabelEncoder()
    y_encoded = le_target.fit_transform(y)
    
    print(f"\n🎯 Crop Classes:")
    crop_mapping = dict(zip(le_target.classes_, le_target.transform(le_target.classes_)))
    for crop, code in crop_mapping.items():
        print(f"  {code:2d} → {crop}")
    
    return X, y_encoded, le_target

# =============================================================
# STEP 4: TRAIN TEST SPLIT & MODEL TRAINING
# =============================================================
def train_model(X, y, le_target):
    """
    Split data and train Random Forest Classifier.
    """
    print("\n" + "="*60)
    print("🤖 STEP 4: MODEL TRAINING")
    print("="*60)
    
    # Split data: 80% train, 20% test
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )
    
    print(f"\n📊 Data Split:")
    print(f"  Training Set:  {X_train.shape[0]} samples ({X_train.shape[0]/len(X)*100:.1f}%)")
    print(f"  Testing Set:   {X_test.shape[0]} samples ({X_test.shape[0]/len(X)*100:.1f}%)")
    
    # Train Random Forest
    print(f"\n🌲 Training Random Forest Classifier...")
    print(f"  Hyperparameters:")
    print(f"    - n_estimators: 100 trees")
    print(f"    - max_depth: 15")
    print(f"    - min_samples_split: 5")
    print(f"    - random_state: 42")
    
    model = RandomForestClassifier(
        n_estimators=100,
        max_depth=15,
        min_samples_split=5,
        min_samples_leaf=2,
        random_state=42,
        n_jobs=-1,
        verbose=0
    )
    
    model.fit(X_train, y_train)
    print(f"✅ Model trained successfully!")
    
    # Evaluate on training set
    train_pred = model.predict(X_train)
    train_accuracy = accuracy_score(y_train, train_pred)
    print(f"\n📈 Training Accuracy: {train_accuracy:.4f} ({train_accuracy*100:.2f}%)")
    
    # Evaluate on test set
    test_pred = model.predict(X_test)
    test_accuracy = accuracy_score(y_test, test_pred)
    print(f"📊 Testing Accuracy:  {test_accuracy:.4f} ({test_accuracy*100:.2f}%)")
    
    return model, X_test, y_test, test_pred, le_target

# =============================================================
# STEP 5: MODEL EVALUATION & VISUALIZATION
# =============================================================
def evaluate_model(model, X_test, y_test, y_pred, le_target, feature_names):
    """
    Generate detailed evaluation metrics and visualizations.
    """
    print("\n" + "="*60)
    print("📊 STEP 5: MODEL EVALUATION")
    print("="*60)
    
    # Classification Report
    print(f"\n🎯 Classification Report:")
    print(classification_report(
        y_test, y_pred,
        target_names=le_target.classes_,
        digits=4
    ))
    
    # Confusion Matrix
    cm = confusion_matrix(y_test, y_pred)
    print(f"\n📋 Confusion Matrix:")
    print(cm)
    
    # Feature Importance
    importance = pd.DataFrame({
        'Feature': feature_names,
        'Importance': model.feature_importances_
    }).sort_values('Importance', ascending=False)
    
    print(f"\n⭐ Top 10 Most Important Features:")
    print(importance.head(10).to_string(index=False))
    
    # Visualization: Feature Importance
    try:
        plt.figure(figsize=(10, 6))
        sns.barplot(data=importance.head(10), x='Importance', y='Feature', palette='viridis')
        plt.title('Top 10 Feature Importance - Crop Recommendation Model')
        plt.xlabel('Importance Score')
        plt.ylabel('Feature')
        plt.tight_layout()
        plt.savefig('models/feature_importance.png', dpi=100, bbox_inches='tight')
        print(f"\n✅ Feature importance plot saved: models/feature_importance.png")
        plt.close()
    except Exception as e:
        print(f"⚠️  Could not save feature importance plot: {e}")
    
    # Visualization: Confusion Matrix
    try:
        plt.figure(figsize=(12, 10))
        sns.heatmap(cm, annot=True, fmt='d', cmap='Blues',
                    xticklabels=le_target.classes_,
                    yticklabels=le_target.classes_)
        plt.title('Confusion Matrix - Crop Recommendation Model')
        plt.ylabel('True Label')
        plt.xlabel('Predicted Label')
        plt.tight_layout()
        plt.savefig('models/confusion_matrix.png', dpi=100, bbox_inches='tight')
        print(f"✅ Confusion matrix plot saved: models/confusion_matrix.png")
        plt.close()
    except Exception as e:
        print(f"⚠️  Could not save confusion matrix plot: {e}")

# =============================================================
# STEP 6: SAVE MODEL & ENCODERS
# =============================================================
def save_model(model, le_target, feature_names):
    """
    Save trained model and label encoder for predictions.
    """
    print("\n" + "="*60)
    print("💾 STEP 6: SAVING MODEL")
    print("="*60)
    
    # Save model
    with open(MODEL_PATH, 'wb') as f:
        pickle.dump(model, f)
    print(f"✅ Model saved: {MODEL_PATH}")
    
    # Save label encoder
    with open(LABEL_ENCODER_PATH, 'wb') as f:
        pickle.dump(le_target, f)
    print(f"✅ Label encoder saved: {LABEL_ENCODER_PATH}")
    
    # Save feature names
    with open(FEATURE_NAMES_PATH, 'wb') as f:
        pickle.dump(feature_names, f)
    print(f"✅ Feature names saved: {FEATURE_NAMES_PATH}")
    
    print(f"\n📦 Model artifacts ready for deployment!")

# =============================================================
# MAIN EXECUTION
# =============================================================
def main():
    """
    Main pipeline: Load → Preprocess → Encode → Train → Evaluate → Save
    """
    print("\n")
    print("╔" + "="*58 + "╗")
    print("║" + " "*15 + "SMARTAGRIHUB ML MODEL TRAINING" + " "*13 + "║")
    print("║" + " "*16 + "Crop Recommendation System" + " "*17 + "║")
    print("╚" + "="*58 + "╝")
    
    try:
        # 1. Load dataset
        df = load_dataset(DATASET_PATH)
        
        # 2. Preprocess
        df = preprocess_data(df)
        
        # 3. Separate features and target
        X = df.iloc[:, :-1]
        y = df.iloc[:, -1]
        feature_names = X.columns.tolist()
        
        # 4. Encode features
        X, y_encoded, le_target = encode_features(X, y)
        
        # 5. Train model
        model, X_test, y_test, y_pred, le_target = train_model(X, y_encoded, le_target)
        
        # 6. Evaluate
        evaluate_model(model, X_test, y_test, y_pred, le_target, feature_names)
        
        # 7. Save model
        save_model(model, le_target, feature_names)
        
        print("\n" + "="*60)
        print("✅ TRAINING COMPLETE!")
        print("="*60)
        print("\n📝 Next Steps:")
        print("  1. Use 'crop_predictor.py' to make predictions")
        print("  2. Integrate model into Flask app (app.py)")
        print("  3. Create web interface for crop recommendations")
        print("\n")
        
    except Exception as e:
        print(f"\n❌ Error during training: {str(e)}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    main()
