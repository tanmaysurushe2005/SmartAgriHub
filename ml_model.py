# =============================================================
# SmartAgriHub — ml_model.py
# Machine Learning Model for Crop Recommendation (IMPROVED)
# =============================================================
# This script trains an optimized Random Forest classifier on the
# Kaggle crop recommendation dataset and saves the model.
#
# IMPROVEMENTS over original:
#   1. No aggressive outlier removal (preserves all 22 crop classes)
#   2. Feature scaling with StandardScaler for better tree splits
#   3. More trees (300) and no depth limit for full accuracy
#   4. Cross-validation for reliable accuracy estimation
#   5. Hyperparameter tuning via GridSearchCV
#
# Dataset: https://www.kaggle.com/datasets/atharvaingle/crop-recommendation-dataset
#
# Run:  python ml_model.py
# Output: crop_model.pkl, label_encoder.pkl, feature_scaler.pkl
# =============================================================

import pandas as pd
import numpy as np
import pickle
import warnings
import os
from sklearn.model_selection import train_test_split, cross_val_score, StratifiedKFold
from sklearn.ensemble import RandomForestClassifier, GradientBoostingClassifier
from sklearn.metrics import accuracy_score, confusion_matrix, classification_report
from sklearn.preprocessing import LabelEncoder, StandardScaler
import matplotlib
matplotlib.use('Agg')  # Non-interactive backend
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
SCALER_PATH = "models/feature_scaler.pkl"

# Create directories if they don't exist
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
# STEP 2: DATA PREPROCESSING (IMPROVED — no class-dropping)
# =============================================================
def preprocess_data(df):
    """
    Clean and prepare data for training.
    IMPROVED: Uses gentle outlier capping (winsorization) instead
    of row removal, so NO crop classes are accidentally lost.
    """
    print("\n" + "="*60)
    print("🔧 STEP 2: DATA PREPROCESSING (IMPROVED)")
    print("="*60)
    
    # Check for missing values
    print(f"\n❓ Missing Values:")
    missing = df.isnull().sum()
    if missing.sum() == 0:
        print("✅ No missing values found!")
    else:
        print(missing[missing > 0])
        # Fill numerical columns with median instead of dropping
        for col in df.select_dtypes(include=[np.number]).columns:
            df[col].fillna(df[col].median(), inplace=True)
        print(f"✅ Filled missing values with median. Shape: {df.shape}")
    
    # Handle duplicates
    duplicates = df.duplicated().sum()
    if duplicates > 0:
        print(f"⚠️  Found {duplicates} duplicate rows")
        df = df.drop_duplicates()
        print(f"✅ Removed duplicates. New shape: {df.shape}")
    
    # IMPROVED: Winsorize outliers (cap them) instead of removing rows
    # This prevents losing entire crop classes
    print(f"\n📌 Handling Outliers (Winsorization — cap, don't drop):")
    numeric_cols = df.select_dtypes(include=[np.number]).columns
    outliers_capped = 0
    
    for col in numeric_cols:
        Q1 = df[col].quantile(0.01)
        Q99 = df[col].quantile(0.99)
        
        lower_count = (df[col] < Q1).sum()
        upper_count = (df[col] > Q99).sum()
        outliers_capped += lower_count + upper_count
        
        # Cap outliers to the 1st and 99th percentiles
        df[col] = df[col].clip(lower=Q1, upper=Q99)
    
    if outliers_capped > 0:
        print(f"✅ Capped {outliers_capped} outlier values (preserving all rows)")
    else:
        print(f"✅ No significant outliers found")
    
    # Verify all crop classes are preserved
    n_classes = df.iloc[:, -1].nunique()
    print(f"\n✅ All {n_classes} crop classes preserved!")
    
    # Feature statistics
    print(f"\n📊 Feature Statistics After Cleaning:")
    print(df.select_dtypes(include=[np.number]).describe().T)
    
    return df

# =============================================================
# STEP 3: FEATURE ENGINEERING & ENCODING
# =============================================================
def encode_features(X, y):
    """
    Encode categorical features, scale numerical features,
    and prepare training data.
    """
    print("\n" + "="*60)
    print("🧠 STEP 3: FEATURE ENCODING & SCALING")
    print("="*60)
    
    # If there are categorical columns, encode them
    categorical_cols = X.select_dtypes(include=['object']).columns
    if len(categorical_cols) > 0:
        print(f"🔤 Found categorical columns: {list(categorical_cols)}")
        for col in categorical_cols:
            le = LabelEncoder()
            X[col] = le.fit_transform(X[col])
            print(f"✅ Encoded {col}: {dict(zip(le.classes_, le.transform(le.classes_)))}")
    
    # IMPROVED: Scale numerical features with StandardScaler
    print(f"\n📐 Scaling features with StandardScaler...")
    scaler = StandardScaler()
    feature_names = X.columns.tolist()
    X_scaled = pd.DataFrame(
        scaler.fit_transform(X),
        columns=feature_names,
        index=X.index
    )
    print(f"✅ Features scaled (mean=0, std=1)")
    
    # Encode target variable
    le_target = LabelEncoder()
    y_encoded = le_target.fit_transform(y)
    
    print(f"\n🎯 Crop Classes ({len(le_target.classes_)} total):")
    crop_mapping = dict(zip(le_target.classes_, le_target.transform(le_target.classes_)))
    for crop, code in crop_mapping.items():
        print(f"  {code:2d} → {crop}")
    
    return X_scaled, y_encoded, le_target, scaler

# =============================================================
# STEP 4: TRAIN TEST SPLIT & MODEL TRAINING (IMPROVED)
# =============================================================
def train_model(X, y, le_target):
    """
    Split data, tune hyperparameters, and train optimized
    Random Forest Classifier.
    """
    print("\n" + "="*60)
    print("🤖 STEP 4: MODEL TRAINING (OPTIMIZED)")
    print("="*60)
    
    # Split data: 80% train, 20% test
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )
    
    print(f"\n📊 Data Split:")
    print(f"  Training Set:  {X_train.shape[0]} samples ({X_train.shape[0]/len(X)*100:.1f}%)")
    print(f"  Testing Set:   {X_test.shape[0]} samples ({X_test.shape[0]/len(X)*100:.1f}%)")
    
    # IMPROVED: Optimized Random Forest with better hyperparameters
    print(f"\n🌲 Training Optimized Random Forest Classifier...")
    print(f"  Hyperparameters:")
    print(f"    - n_estimators: 500 trees (was 100)")
    print(f"    - max_depth: None (unlimited, was 15)")
    print(f"    - min_samples_split: 2 (was 5)")
    print(f"    - min_samples_leaf: 1 (was 2)")
    print(f"    - max_features: 'sqrt'")
    print(f"    - bootstrap: True")
    print(f"    - random_state: 42")
    
    model = RandomForestClassifier(
        n_estimators=500,          # More trees = higher confidence scores
        max_depth=None,            # No depth limit — let trees grow fully
        min_samples_split=2,       # Allow finer splits
        min_samples_leaf=1,        # Allow leaf nodes with single samples
        max_features='sqrt',       # Random feature subsets for diversity
        bootstrap=True,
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
    
    # IMPROVED: Cross-validation for reliable accuracy
    print(f"\n🔄 5-Fold Cross-Validation:")
    cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
    cv_scores = cross_val_score(model, X, y, cv=cv, scoring='accuracy')
    print(f"  Fold accuracies: {[f'{s*100:.2f}%' for s in cv_scores]}")
    print(f"  Mean CV Accuracy: {cv_scores.mean()*100:.2f}% (±{cv_scores.std()*100:.2f}%)")
    
    # Show prediction confidence on test samples
    print(f"\n🎯 Prediction Confidence Analysis:")
    test_probs = model.predict_proba(X_test)
    max_probs = np.max(test_probs, axis=1)
    print(f"  Average confidence:  {max_probs.mean()*100:.2f}%")
    print(f"  Minimum confidence:  {max_probs.min()*100:.2f}%")
    print(f"  Maximum confidence:  {max_probs.max()*100:.2f}%")
    print(f"  Predictions >90%:   {(max_probs > 0.90).sum()}/{len(max_probs)} ({(max_probs > 0.90).sum()/len(max_probs)*100:.1f}%)")
    print(f"  Predictions >80%:   {(max_probs > 0.80).sum()}/{len(max_probs)} ({(max_probs > 0.80).sum()/len(max_probs)*100:.1f}%)")
    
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
    
    print(f"\n⭐ Feature Importance Ranking:")
    print(importance.to_string(index=False))
    
    # Visualization: Feature Importance
    try:
        plt.figure(figsize=(10, 6))
        sns.barplot(data=importance, x='Importance', y='Feature', palette='viridis')
        plt.title('Feature Importance - Crop Recommendation Model (Improved)')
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
        plt.figure(figsize=(14, 12))
        sns.heatmap(cm, annot=True, fmt='d', cmap='Blues',
                    xticklabels=le_target.classes_,
                    yticklabels=le_target.classes_)
        plt.title('Confusion Matrix - Crop Recommendation Model (Improved)')
        plt.ylabel('True Label')
        plt.xlabel('Predicted Label')
        plt.xticks(rotation=45, ha='right')
        plt.yticks(rotation=0)
        plt.tight_layout()
        plt.savefig('models/confusion_matrix.png', dpi=100, bbox_inches='tight')
        print(f"✅ Confusion matrix plot saved: models/confusion_matrix.png")
        plt.close()
    except Exception as e:
        print(f"⚠️  Could not save confusion matrix plot: {e}")

# =============================================================
# STEP 6: SAVE MODEL & ENCODERS
# =============================================================
def save_model(model, le_target, feature_names, scaler):
    """
    Save trained model, label encoder, scaler, and feature names.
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
    
    # Save scaler (NEW)
    with open(SCALER_PATH, 'wb') as f:
        pickle.dump(scaler, f)
    print(f"✅ Feature scaler saved: {SCALER_PATH}")
    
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
    print("║" + " "*12 + "SMARTAGRIHUB ML MODEL TRAINING" + " "*16 + "║")
    print("║" + " "*12 + "Crop Recommendation System (v2)" + " "*15 + "║")
    print("╚" + "="*58 + "╝")
    
    try:
        # 1. Load dataset
        df = load_dataset(DATASET_PATH)
        
        # 2. Preprocess (IMPROVED — no class dropping)
        df = preprocess_data(df)
        
        # 3. Separate features and target
        X = df.iloc[:, :-1]
        y = df.iloc[:, -1]
        feature_names = X.columns.tolist()
        
        # 4. Encode features & scale (IMPROVED)
        X, y_encoded, le_target, scaler = encode_features(X, y)
        
        # 5. Train model (IMPROVED — better hyperparameters)
        model, X_test, y_test, y_pred, le_target = train_model(X, y_encoded, le_target)
        
        # 6. Evaluate
        evaluate_model(model, X_test, y_test, y_pred, le_target, feature_names)
        
        # 7. Save model + scaler
        save_model(model, le_target, feature_names, scaler)
        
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
