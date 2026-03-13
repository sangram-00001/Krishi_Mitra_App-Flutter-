"""
train_crop_model.py
====================
Train the crop recommendation model using the Crop Recommendation Dataset.
Download dataset from Kaggle: https://www.kaggle.com/datasets/atharvaingle/crop-recommendation-dataset

Usage:
    python train_crop_model.py

Saves:
    ml_models/crop_model.pkl
    ml_models/crop_scaler.pkl
    ml_models/crop_label_encoder.pkl
"""

import os
import pickle
import numpy as np
import pandas as pd
from sklearn.ensemble import RandomForestClassifier, GradientBoostingClassifier
from sklearn.model_selection import train_test_split, cross_val_score
from sklearn.preprocessing import StandardScaler, LabelEncoder
from sklearn.metrics import accuracy_score, classification_report

os.makedirs('ml_models', exist_ok=True)

# ─── Load Data ───────────────────────────────────────────────────────────────

def load_data(csv_path='data/Crop_recommendation.csv'):
    """
    Expected CSV columns: N, P, K, temperature, humidity, ph, rainfall, label
    """
    df = pd.read_csv(csv_path)
    print(f"Dataset loaded: {df.shape[0]} rows, {df.shape[1]} columns")
    print(f"Crops: {sorted(df['label'].unique())}")
    print(f"Class distribution:\n{df['label'].value_counts()}")
    return df


# ─── Train Model ─────────────────────────────────────────────────────────────

def train_model(csv_path='data/Crop_recommendation.csv'):
    df = load_data(csv_path)

    feature_cols = ['N', 'P', 'K', 'temperature', 'humidity', 'ph', 'rainfall']
    X = df[feature_cols].values
    y = df['label'].values

    # Encode labels
    le = LabelEncoder()
    y_encoded = le.fit_transform(y)

    # Scale features
    scaler = StandardScaler()
    X_scaled = scaler.fit_transform(X)

    # Split
    X_train, X_test, y_train, y_test = train_test_split(
        X_scaled, y_encoded, test_size=0.2, random_state=42, stratify=y_encoded
    )

    # Train Random Forest
    print("\n🌲 Training Random Forest...")
    rf = RandomForestClassifier(n_estimators=200, random_state=42, n_jobs=-1)
    rf.fit(X_train, y_train)
    rf_score = accuracy_score(y_test, rf.predict(X_test))
    print(f"Random Forest Accuracy: {rf_score:.4f} ({rf_score*100:.2f}%)")

    # Cross-validation
    cv_scores = cross_val_score(rf, X_scaled, y_encoded, cv=5)
    print(f"Cross-validation: {cv_scores.mean():.4f} ± {cv_scores.std():.4f}")

    print("\n📊 Classification Report:")
    print(classification_report(y_test, rf.predict(X_test),
                                target_names=le.classes_))

    # Save model artifacts
    with open('ml_models/crop_model.pkl', 'wb') as f:
        pickle.dump(rf, f)
    with open('ml_models/crop_scaler.pkl', 'wb') as f:
        pickle.dump(scaler, f)
    with open('ml_models/crop_label_encoder.pkl', 'wb') as f:
        pickle.dump(le, f)

    print("\n✅ Crop model saved to ml_models/")
    print(f"   - crop_model.pkl")
    print(f"   - crop_scaler.pkl")
    print(f"   - crop_label_encoder.pkl")
    print(f"\n🌾 Supported crops: {list(le.classes_)}")

    return rf, scaler, le


if __name__ == '__main__':
    train_model()
