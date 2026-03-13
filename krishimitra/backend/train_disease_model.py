"""
train_disease_model.py
========================
Train the leaf disease detection model using the PlantVillage dataset.
Dataset: https://www.kaggle.com/datasets/emmarex/plantdisease (or PlantVillage on Kaggle)

Usage:
    python train_disease_model.py

Saves:
    ml_models/disease_model.h5
    ml_models/disease_classes.pkl
"""

import os
import pickle
import numpy as np
import tensorflow as tf
from tensorflow.keras import layers, models
from tensorflow.keras.preprocessing.image import ImageDataGenerator
from tensorflow.keras.applications import MobileNetV2
from tensorflow.keras.callbacks import EarlyStopping, ModelCheckpoint, ReduceLROnPlateau

os.makedirs('ml_models', exist_ok=True)

# ─── Configuration ───────────────────────────────────────────────────────────

DATA_DIR = 'data/PlantVillage'  # Folder with disease class subfolders
IMG_SIZE = (224, 224)
BATCH_SIZE = 32
EPOCHS = 20
LEARNING_RATE = 1e-4


# ─── Data Generators ─────────────────────────────────────────────────────────

def create_generators():
    train_datagen = ImageDataGenerator(
        rescale=1./255,
        rotation_range=20,
        width_shift_range=0.2,
        height_shift_range=0.2,
        shear_range=0.2,
        zoom_range=0.2,
        horizontal_flip=True,
        validation_split=0.2,
    )

    train_gen = train_datagen.flow_from_directory(
        DATA_DIR,
        target_size=IMG_SIZE,
        batch_size=BATCH_SIZE,
        class_mode='categorical',
        subset='training',
    )

    val_gen = train_datagen.flow_from_directory(
        DATA_DIR,
        target_size=IMG_SIZE,
        batch_size=BATCH_SIZE,
        class_mode='categorical',
        subset='validation',
    )

    return train_gen, val_gen


# ─── Model Architecture ───────────────────────────────────────────────────────

def build_model(num_classes: int):
    """Transfer learning with MobileNetV2."""
    base_model = MobileNetV2(
        input_shape=(*IMG_SIZE, 3),
        include_top=False,
        weights='imagenet',
    )
    base_model.trainable = False  # Freeze base layers

    model = models.Sequential([
        base_model,
        layers.GlobalAveragePooling2D(),
        layers.BatchNormalization(),
        layers.Dense(256, activation='relu'),
        layers.Dropout(0.4),
        layers.Dense(128, activation='relu'),
        layers.Dropout(0.3),
        layers.Dense(num_classes, activation='softmax'),
    ])

    model.compile(
        optimizer=tf.keras.optimizers.Adam(learning_rate=LEARNING_RATE),
        loss='categorical_crossentropy',
        metrics=['accuracy'],
    )

    return model


# ─── Training ─────────────────────────────────────────────────────────────────

def train():
    print("📦 Loading dataset...")
    train_gen, val_gen = create_generators()
    num_classes = len(train_gen.class_indices)
    class_names = list(train_gen.class_indices.keys())

    print(f"✅ Found {num_classes} disease classes")
    print(f"   Training samples: {train_gen.samples}")
    print(f"   Validation samples: {val_gen.samples}")

    model = build_model(num_classes)
    model.summary()

    callbacks = [
        EarlyStopping(patience=5, restore_best_weights=True, monitor='val_accuracy'),
        ModelCheckpoint('ml_models/disease_model_best.h5', save_best_only=True,
                        monitor='val_accuracy'),
        ReduceLROnPlateau(factor=0.5, patience=3, min_lr=1e-7),
    ]

    print("\n🚀 Starting training...")
    history = model.fit(
        train_gen,
        validation_data=val_gen,
        epochs=EPOCHS,
        callbacks=callbacks,
    )

    # Fine-tuning: unfreeze last 20 layers of base model
    print("\n🔧 Fine-tuning...")
    base_model = model.layers[0]
    base_model.trainable = True
    for layer in base_model.layers[:-20]:
        layer.trainable = False

    model.compile(
        optimizer=tf.keras.optimizers.Adam(learning_rate=LEARNING_RATE / 10),
        loss='categorical_crossentropy',
        metrics=['accuracy'],
    )

    history_fine = model.fit(
        train_gen,
        validation_data=val_gen,
        epochs=10,
        callbacks=callbacks,
    )

    # Save final model
    model.save('ml_models/disease_model.h5')
    with open('ml_models/disease_classes.pkl', 'wb') as f:
        pickle.dump(class_names, f)

    # Evaluate
    val_loss, val_acc = model.evaluate(val_gen)
    print(f"\n✅ Final Validation Accuracy: {val_acc*100:.2f}%")
    print(f"✅ Disease model saved to ml_models/disease_model.h5")
    print(f"✅ Class names saved to ml_models/disease_classes.pkl")
    print(f"\n🍃 Supported disease classes ({num_classes}):")
    for i, name in enumerate(class_names):
        print(f"   {i}: {name}")


if __name__ == '__main__':
    train()
