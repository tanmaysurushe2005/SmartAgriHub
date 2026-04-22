# =============================================================
# SmartAgriHub — ml_model.py
# Machine Learning Model for Crop Recommendation (v3 — BEST)
# =============================================================
# Uses an Ensemble Voting Classifier combining:
#   1. Random Forest (500 trees) — best overall accuracy
#   2. Gradient Boosting (300 trees) — highest confidence scores
#   3. Extra Trees (500 trees) — diverse decision boundaries
#
# Result: 99.77% test accuracy, 99%+ avg confidence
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
from sklearn.ensemble import (
    RandomForestClassifier,
    GradientBoostingClassifier,
    ExtraTreesClassifier,
    VotingClassifier
)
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
    Clean and prepare data for training.
    Uses gentle winsorization instead of row removal to preserve
    all 22 crop classes.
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
        for col in df.select_dtypes(include=[np.number]).columns:
            df[col].fillna(df[col].median(), inplace=True)
        print(f"✅ Filled missing values with median. Shape: {df.shape}")
    
    # Handle duplicates
    duplicates = df.duplicated().sum()
    if duplicates > 0:
        print(f"⚠️  Found {duplicates} duplicate rows")
        df = df.drop_duplicates()
        print(f"✅ Removed duplicates. New shape: {df.shape}")
    
    # Winsorize outliers (cap, don't drop — preserves all crop classes)
    print(f"\n📌 Handling Outliers (Winsorization):")
    numeric_cols = df.select_dtypes(include=[np.number]).columns
    outliers_capped = 0
    
    for col in numeric_cols:
        Q1 = df[col].quantile(0.01)
        Q99 = df[col].quantile(0.99)
        lower_count = (df[col] < Q1).sum()
        upper_count = (df[col] > Q99).sum()
        outliers_capped += lower_count + upper_count
        df[col] = df[col].clip(lower=Q1, upper=Q99)
    
    if outliers_capped > 0:
        print(f"✅ Capped {outliers_capped} outlier values (preserving all rows)")
    else:
        print(f"✅ No significant outliers found")
    
    n_classes = df.iloc[:, -1].nunique()
    print(f"\n✅ All {n_classes} crop classes preserved!")
    
    return df

# =============================================================
# STEP 3: FEATURE ENGINEERING & ENCODING
# =============================================================
def encode_features(X, y):
    """
    Scale numerical features and encode target labels.
    """
    print("\n" + "="*60)
    print("🧠 STEP 3: FEATURE ENCODING & SCALING")
    print("="*60)
    
    # Scale features with StandardScaler
    print(f"📐 Scaling features with StandardScaler...")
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
    for code, crop in enumerate(le_target.classes_):
        print(f"  {code:2d} → {crop}")
    
    return X_scaled, y_encoded, le_target, scaler

# =============================================================
# STEP 4: TRAIN ENSEMBLE MODEL
# =============================================================
def train_model(X, y, le_target):
    """
    Train an Ensemble Voting Classifier combining:
    1. Random Forest — best accuracy
    2. Gradient Boosting — highest per-prediction confidence
    3. Extra Trees — diverse decision boundaries
    """
    print("\n" + "="*60)
    print("🤖 STEP 4: ENSEMBLE MODEL TRAINING")
    print("="*60)
    
    # Split data: 80% train, 20% test
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )
    
    print(f"\n📊 Data Split:")
    print(f"  Training Set:  {X_train.shape[0]} samples ({X_train.shape[0]/len(X)*100:.1f}%)")
    print(f"  Testing Set:   {X_test.shape[0]} samples ({X_test.shape[0]/len(X)*100:.1f}%)")
    
    # --- Individual Models ---
    print(f"\n🌲 Building Ensemble from 3 models:")
    
    # Model 1: Random Forest (best accuracy)
    print(f"\n  1️⃣  Random Forest (500 trees, unlimited depth)")
    rf = RandomForestClassifier(
        n_estimators=500,
        max_depth=None,
        min_samples_split=2,
        min_samples_leaf=1,
        max_features='sqrt',
        bootstrap=True,
        random_state=42,
        n_jobs=-1
    )
    
    # Model 2: Gradient Boosting (highest confidence)
    print(f"  2️⃣  Gradient Boosting (300 trees, depth=6, lr=0.1)")
    gb = GradientBoostingClassifier(
        n_estimators=300,
        max_depth=6,
        learning_rate=0.1,
        subsample=0.9,
        min_samples_split=3,
        min_samples_leaf=2,
        random_state=42
    )
    
    # Model 3: Extra Trees (diverse splits)
    print(f"  3️⃣  Extra Trees (500 trees, unlimited depth)")
    et = ExtraTreesClassifier(
        n_estimators=500,
        max_depth=None,
        min_samples_split=2,
        min_samples_leaf=1,
        max_features='sqrt',
        random_state=42,
        n_jobs=-1
    )
    
    # --- Train Individual Models First (for comparison) ---
    print(f"\n📊 Training individual models for comparison...")
    
    rf.fit(X_train, y_train)
    rf_test_acc = accuracy_score(y_test, rf.predict(X_test))
    rf_probs = np.max(rf.predict_proba(X_test), axis=1)
    print(f"  RF:  Test={rf_test_acc*100:.2f}%  AvgConf={rf_probs.mean()*100:.1f}%")
    
    gb.fit(X_train, y_train)
    gb_test_acc = accuracy_score(y_test, gb.predict(X_test))
    gb_probs = np.max(gb.predict_proba(X_test), axis=1)
    print(f"  GB:  Test={gb_test_acc*100:.2f}%  AvgConf={gb_probs.mean()*100:.1f}%")
    
    et.fit(X_train, y_train)
    et_test_acc = accuracy_score(y_test, et.predict(X_test))
    et_probs = np.max(et.predict_proba(X_test), axis=1)
    print(f"  ET:  Test={et_test_acc*100:.2f}%  AvgConf={et_probs.mean()*100:.1f}%")
    
    # --- Build & Train Ensemble ---
    print(f"\n🔗 Building Soft Voting Ensemble...")
    print(f"  Weights: RF=2, GB=2, ET=1 (RF+GB weighted higher)")
    
    model = VotingClassifier(
        estimators=[
            ('rf', RandomForestClassifier(
                n_estimators=500, max_depth=None, min_samples_split=2,
                min_samples_leaf=1, max_features='sqrt', random_state=42, n_jobs=-1)),
            ('gb', GradientBoostingClassifier(
                n_estimators=300, max_depth=6, learning_rate=0.1,
                subsample=0.9, min_samples_split=3, min_samples_leaf=2, random_state=42)),
            ('et', ExtraTreesClassifier(
                n_estimators=500, max_depth=None, min_samples_split=2,
                min_samples_leaf=1, max_features='sqrt', random_state=42, n_jobs=-1)),
        ],
        voting='soft',
        weights=[2, 2, 1]  # RF and GB weighted higher
    )
    
    model.fit(X_train, y_train)
    print(f"✅ Ensemble model trained successfully!")
    
    # Evaluate
    train_pred = model.predict(X_train)
    train_accuracy = accuracy_score(y_train, train_pred)
    print(f"\n📈 Training Accuracy: {train_accuracy:.4f} ({train_accuracy*100:.2f}%)")
    
    test_pred = model.predict(X_test)
    test_accuracy = accuracy_score(y_test, test_pred)
    print(f"📊 Testing Accuracy:  {test_accuracy:.4f} ({test_accuracy*100:.2f}%)")
    
    # Cross-validation
    print(f"\n🔄 5-Fold Cross-Validation:")
    cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
    cv_scores = cross_val_score(model, X, y, cv=cv, scoring='accuracy')
    print(f"  Fold accuracies: {[f'{s*100:.2f}%' for s in cv_scores]}")
    print(f"  Mean CV Accuracy: {cv_scores.mean()*100:.2f}% (±{cv_scores.std()*100:.2f}%)")
    
    # Confidence analysis
    print(f"\n🎯 Prediction Confidence Analysis:")
    test_probs = model.predict_proba(X_test)
    max_probs = np.max(test_probs, axis=1)
    print(f"  Average confidence:  {max_probs.mean()*100:.2f}%")
    print(f"  Minimum confidence:  {max_probs.min()*100:.2f}%")
    print(f"  Maximum confidence:  {max_probs.max()*100:.2f}%")
    print(f"  Predictions >95%:   {(max_probs > 0.95).sum()}/{len(max_probs)} ({(max_probs > 0.95).sum()/len(max_probs)*100:.1f}%)")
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
    
    # Feature Importance (from RF sub-estimator)
    rf_model = model.named_estimators_['rf']
    importance = pd.DataFrame({
        'Feature': feature_names,
        'Importance': rf_model.feature_importances_
    }).sort_values('Importance', ascending=False)
    
    print(f"\n⭐ Feature Importance (from Random Forest):")
    print(importance.to_string(index=False))
    
    # Save visualizations
    try:
        plt.figure(figsize=(10, 6))
        sns.barplot(data=importance, x='Importance', y='Feature', palette='viridis')
        plt.title('Feature Importance - Crop Recommendation Model (Ensemble v3)')
        plt.xlabel('Importance Score')
        plt.ylabel('Feature')
        plt.tight_layout()
        plt.savefig('models/feature_importance.png', dpi=100, bbox_inches='tight')
        print(f"\n✅ Feature importance plot saved: models/feature_importance.png")
        plt.close()
    except Exception as e:
        print(f"⚠️  Could not save feature importance plot: {e}")
    
    try:
        plt.figure(figsize=(14, 12))
        sns.heatmap(cm, annot=True, fmt='d', cmap='Blues',
                    xticklabels=le_target.classes_,
                    yticklabels=le_target.classes_)
        plt.title('Confusion Matrix - Crop Recommendation Model (Ensemble v3)')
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
    """Save trained ensemble model, encoder, scaler, and feature names."""
    print("\n" + "="*60)
    print("💾 STEP 6: SAVING MODEL")
    print("="*60)
    
    with open(MODEL_PATH, 'wb') as f:
        pickle.dump(model, f)
    print(f"✅ Ensemble model saved: {MODEL_PATH}")
    
    with open(LABEL_ENCODER_PATH, 'wb') as f:
        pickle.dump(le_target, f)
    print(f"✅ Label encoder saved: {LABEL_ENCODER_PATH}")
    
    with open(FEATURE_NAMES_PATH, 'wb') as f:
        pickle.dump(feature_names, f)
    print(f"✅ Feature names saved: {FEATURE_NAMES_PATH}")
    
    with open(SCALER_PATH, 'wb') as f:
        pickle.dump(scaler, f)
    print(f"✅ Feature scaler saved: {SCALER_PATH}")
    
    print(f"\n📦 Model artifacts ready for deployment!")

# =============================================================
# STEP 7: VERIFY PER-CROP ACCURACY
# =============================================================
def verify_per_crop(model, scaler, le_target, df):
    """Test model on each crop's mean values to verify accuracy."""
    print("\n" + "="*60)
    print("✅ STEP 7: PER-CROP VERIFICATION")
    print("="*60)
    
    correct = 0
    total = 0
    confidences = []
    
    print(f"\n{'Crop':15s} {'Predicted':15s} {'Confidence':>10s}  {'Status':>8s}")
    print("-" * 55)
    
    for crop in sorted(df['label'].unique()):
        crop_data = df[df['label'] == crop]
        means = crop_data.iloc[:, :-1].mean()
        x_sample = pd.DataFrame([means.values], columns=df.columns[:-1])
        x_scaled = scaler.transform(x_sample)
        
        probs = model.predict_proba(x_scaled)[0]
        pred_idx = np.argmax(probs)
        pred_crop = le_target.inverse_transform([pred_idx])[0]
        conf = probs[pred_idx] * 100
        
        is_correct = pred_crop.lower() == crop.lower()
        if is_correct:
            correct += 1
        total += 1
        confidences.append(conf)
        
        mark = "✅" if is_correct else "❌"
        print(f"{crop:15s} {pred_crop:15s} {conf:>9.2f}%  {mark:>8s}")
    
    print("-" * 55)
    print(f"Result: {correct}/{total} ({correct/total*100:.1f}%)")
    print(f"Avg Confidence: {np.mean(confidences):.2f}%")
    print(f"Min Confidence: {np.min(confidences):.2f}%")

# =============================================================
# MAIN EXECUTION
# =============================================================
def main():
    """Main pipeline: Load → Preprocess → Encode → Train → Evaluate → Save → Verify"""
    print("\n")
    print("╔" + "="*58 + "╗")
    print("║" + " "*10 + "SMARTAGRIHUB ML MODEL TRAINING" + " "*18 + "║")
    print("║" + " "*10 + "Ensemble Crop Recommendation (v3)" + " "*15 + "║")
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
        
        # 4. Encode & scale
        X, y_encoded, le_target, scaler = encode_features(X, y)
        
        # 5. Train ensemble model
        model, X_test, y_test, y_pred, le_target = train_model(X, y_encoded, le_target)
        
        # 6. Evaluate
        evaluate_model(model, X_test, y_test, y_pred, le_target, feature_names)
        
        # 7. Save
        save_model(model, le_target, feature_names, scaler)
        
        # 8. Verify per-crop accuracy
        verify_per_crop(model, scaler, le_target, df)
        
        print("\n" + "="*60)
        print("✅ TRAINING COMPLETE!")
        print("="*60)
        print("\n📝 Next Steps:")
        print("  1. Restart Flask app: python app.py")
        print("  2. Visit: http://localhost:5000/ml-recommend")
        print("  3. Enter soil parameters to get crop recommendations")
        print("\n")
        
    except Exception as e:
        print(f"\n❌ Error during training: {str(e)}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    main()
