"""
ML Model loader — loads crop prediction and disease detection models.
"""
import os
import pickle
import numpy as np

# Global model cache
_crop_model = None
_crop_scaler = None
_crop_label_encoder = None
_disease_model = None
_disease_class_names = []


def load_crop_model():
    """Load crop recommendation model."""
    global _crop_model, _crop_scaler, _crop_label_encoder
    model_path = os.path.join('ml_models', 'crop_model.pkl')
    scaler_path = os.path.join('ml_models', 'crop_scaler.pkl')
    encoder_path = os.path.join('ml_models', 'crop_label_encoder.pkl')

    if os.path.exists(model_path):
        with open(model_path, 'rb') as f:
            _crop_model = pickle.load(f)
        print("✅ Crop prediction model loaded")
    else:
        print("⚠️ Crop model not found. Using demo mode.")

    if os.path.exists(scaler_path):
        with open(scaler_path, 'rb') as f:
            _crop_scaler = pickle.load(f)

    if os.path.exists(encoder_path):
        with open(encoder_path, 'rb') as f:
            _crop_label_encoder = pickle.load(f)


def load_disease_model():
    """Load leaf disease detection model."""
    global _disease_model, _disease_class_names
    model_path = os.path.join('ml_models', 'disease_model.h5')
    classes_path = os.path.join('ml_models', 'disease_classes.pkl')

    if os.path.exists(model_path):
        try:
            import tensorflow as tf
            _disease_model = tf.keras.models.load_model(model_path)
            print("✅ Disease detection model loaded")
        except Exception as e:
            print(f"⚠️ Disease model load error: {e}")

    if os.path.exists(classes_path):
        with open(classes_path, 'rb') as f:
            _disease_class_names = pickle.load(f)
    else:
        # Default class names (PlantVillage dataset classes)
        _disease_class_names = [
            'Apple___Apple_scab', 'Apple___Black_rot', 'Apple___Cedar_apple_rust',
            'Apple___healthy', 'Corn_(maize)___Common_rust',
            'Corn_(maize)___Northern_Leaf_Blight', 'Corn_(maize)___healthy',
            'Grape___Black_rot', 'Grape___Esca', 'Grape___healthy',
            'Potato___Early_blight', 'Potato___Late_blight', 'Potato___healthy',
            'Rice___Blast', 'Rice___Brown_spot', 'Rice___Leaf_scald', 'Rice___healthy',
            'Tomato___Bacterial_spot', 'Tomato___Early_blight', 'Tomato___Late_blight',
            'Tomato___Leaf_Mold', 'Tomato___Septoria_leaf_spot', 'Tomato___healthy',
        ]
        print(f"ℹ️ Using default {len(_disease_class_names)} disease class names")


def predict_crop(features: list) -> dict:
    """
    Predict crop given [N, P, K, ph, temperature, humidity, rainfall].
    Returns dict with crop name and confidence.
    """
    # Demo crops for fallback
    demo_crops = [
        'rice', 'wheat', 'maize', 'chickpea', 'cotton',
        'sugarcane', 'jute', 'coffee', 'mango', 'banana'
    ]

    if _crop_model is None:
        # Demo mode: rule-based fallback
        N, P, K, ph, temp, humidity, rainfall = features
        if temp > 25 and humidity > 70 and rainfall > 100:
            crop = 'rice'
        elif temp < 20 and humidity < 60:
            crop = 'wheat'
        elif temp > 25 and humidity > 60:
            crop = 'maize'
        else:
            crop = 'chickpea'
        return {'crop': crop, 'confidence': 0.85, 'description': f'Recommended based on your soil and climate conditions.'}

    arr = np.array([features])
    if _crop_scaler:
        arr = _crop_scaler.transform(arr)

    proba = _crop_model.predict_proba(arr)[0]
    pred_idx = int(np.argmax(proba))
    confidence = float(proba[pred_idx])

    if _crop_label_encoder:
        crop_name = _crop_label_encoder.inverse_transform([pred_idx])[0]
    else:
        crop_name = _crop_model.classes_[pred_idx]

    return {
        'crop': crop_name,
        'confidence': confidence,
        'description': f'This crop is highly suitable for your current soil and climate conditions.'
    }


def predict_disease(image_array: np.ndarray) -> dict:
    """
    Predict plant disease from preprocessed image array.
    Returns dict with disease name and confidence.
    """
    if _disease_model is None:
        # Demo mode
        return {
            'disease': 'Tomato Late Blight',
            'confidence': 0.89,
            'class_index': 19
        }

    preds = _disease_model.predict(image_array)
    pred_idx = int(np.argmax(preds[0]))
    confidence = float(preds[0][pred_idx])

    if pred_idx < len(_disease_class_names):
        raw_name = _disease_class_names[pred_idx]
        # Format: "Tomato___Late_blight" → "Tomato Late Blight"
        parts = raw_name.replace('___', ' ').replace('_', ' ').split()
        disease_name = ' '.join(p.capitalize() for p in parts)
    else:
        disease_name = 'Unknown Disease'

    return {
        'disease': disease_name,
        'confidence': confidence,
        'class_index': pred_idx
    }


def preprocess_image(image_path: str, target_size=(224, 224)) -> np.ndarray:
    """Preprocess image for disease detection model."""
    from PIL import Image
    img = Image.open(image_path).convert('RGB')
    img = img.resize(target_size)
    arr = np.array(img) / 255.0
    arr = np.expand_dims(arr, axis=0)
    return arr.astype(np.float32)
