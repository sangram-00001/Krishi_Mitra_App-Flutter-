"""
AI Agriculture Chatbot routes.
Uses rule-based + optional LLM backend.
"""
import os
import re
import requests
from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity
from utils.database import get_connection

chatbot_bp = Blueprint('chatbot', __name__)

OPENAI_API_KEY = os.getenv('OPENAI_API_KEY', '')
GEMINI_API_KEY = os.getenv('GEMINI_API_KEY', '')


# ─── Agriculture Knowledge Base ─────────────────────────────────────────────

KNOWLEDGE_BASE = {
    'irrigation': {
        'keywords': ['water', 'irrigat', 'drip', 'sprinkler', 'moisture', 'drought'],
        'response': """💧 **Irrigation Best Practices:**

• **Drip irrigation** is most efficient (90%+ efficiency) — great for vegetables and fruits
• Water early morning (6–8 AM) or evening to reduce evaporation
• Check soil moisture 5–10 cm deep before watering
• Most crops need 25–50 mm water per week depending on season

**General Guide by crop:**
- Rice: Keep 2–5 cm standing water during vegetative stage
- Wheat: Critical stages are tillering and grain filling
- Vegetables: Consistent moisture, avoid waterlogging

💡 Use moisture sensors or the "finger test" to determine when to irrigate."""
    },
    'fertilizer': {
        'keywords': ['fertiliz', 'nutrient', 'nitrogen', 'phosphor', 'potassium', 'npk', 'manure', 'compost', 'urea'],
        'response': """🌿 **Fertilizer & Nutrient Guide:**

**Primary Nutrients (NPK):**
- **Nitrogen (N)**: Promotes leaf/stem growth — use Urea or DAP
- **Phosphorus (P)**: Root development, flowering — use SSP or DAP
- **Potassium (K)**: Disease resistance, fruit quality — use MOP

**Organic Options:**
- Cow dung compost: 5–10 tons/acre
- Vermicompost: 2–4 tons/acre
- Green manure (Dhaincha, Sunhemp)
- Neem cake: natural pest repellent + fertilizer

**Timing Tip:** Apply base fertilizer before sowing; top-dress nitrogen in 2–3 splits for better uptake."""
    },
    'disease': {
        'keywords': ['disease', 'blight', 'rust', 'fungus', 'wilt', 'rot', 'spot', 'leaf curl', 'virus', 'bacterial'],
        'response': """🍃 **Plant Disease Management:**

**Common Diseases by Crop:**
- **Rice**: Blast, Brown spot, Sheath blight
- **Wheat**: Rust (yellow/brown/black), Powdery mildew
- **Tomato**: Late blight, Early blight, Leaf curl virus
- **Potato**: Late blight, Common scab

**Integrated Disease Management:**
1. Use certified disease-resistant varieties
2. Practice crop rotation (2–3 year cycle)
3. Apply fungicides preventively during humid weather
4. Remove and destroy infected plant material
5. Ensure proper plant spacing for air circulation

📸 **Use our Leaf Disease Detection feature** to identify diseases instantly from a photo!"""
    },
    'pest': {
        'keywords': ['pest', 'insect', 'aphid', 'whitefly', 'caterpillar', 'moth', 'beetle', 'mite', 'locust', 'neem'],
        'response': """🐛 **Integrated Pest Management (IPM):**

**Biological Controls:**
- Release beneficial insects (ladybugs for aphids)
- Use Bacillus thuringiensis (Bt) for caterpillars
- Trichogramma cards for stem borers

**Natural Repellents:**
- Neem oil spray (3–5 ml/liter water)
- Garlic-ginger spray
- Yellow sticky traps for whiteflies

**Chemical Control (last resort):**
- Use recommended pesticides at proper dosage
- Spray early morning or evening
- Maintain pre-harvest intervals
- Always wear protective gear

💡 Monitor fields regularly — early detection prevents crop losses!"""
    },
    'soil': {
        'keywords': ['soil', 'ph', 'loam', 'clay', 'sandy', 'organic', 'texture', 'erosion', 'compost'],
        'response': """🌱 **Soil Health Management:**

**Ideal Soil pH by Crop:**
- Most crops: 6.0–7.0
- Rice: 5.5–6.5
- Blueberries: 4.5–5.5
- Cabbage: 6.5–7.5

**Improving Soil Health:**
- Add organic matter (compost, FYM) annually
- Use cover crops to prevent erosion
- Subsoil plowing every 3–4 years
- Avoid heavy machinery on wet soil

**Soil Testing:** Test soil every 2–3 years for pH and nutrients.
Available at: Krishi Vigyan Kendras (KVKs) and soil testing labs."""
    },
    'crop_selection': {
        'keywords': ['which crop', 'best crop', 'grow', 'sow', 'plant', 'cultivat', 'recommend', 'suitable'],
        'response': """🌾 **Crop Selection Guide:**

**Key factors for crop selection:**
1. Soil type and pH
2. Rainfall pattern / water availability
3. Temperature range
4. Market demand and price
5. Farm size and resources

**Seasonal Crops (India):**
- **Kharif (June–Nov)**: Rice, Maize, Cotton, Groundnut, Soybean
- **Rabi (Nov–March)**: Wheat, Barley, Mustard, Peas, Chickpea
- **Zaid (March–June)**: Watermelon, Muskmelon, Cucumber, Fodder crops

🤖 **Use our Crop Recommendation System** — enter your soil parameters and get an AI-powered recommendation!"""
    },
    'weather': {
        'keywords': ['weather', 'rain', 'temperature', 'climate', 'season', 'monsoon', 'humidity', 'frost'],
        'response': """🌤️ **Weather & Farming Advisory:**

**Weather Impact on Agriculture:**
- **High temp (>35°C)**: Irrigate in morning/evening; use shade nets for vegetables
- **Low temp (<10°C)**: Protect crops with mulching; avoid frost-sensitive crops
- **High humidity (>80%)**: Risk of fungal diseases; ensure air circulation
- **Drought**: Prioritize drip irrigation; grow drought-tolerant varieties

**Monsoon Planning:**
- Prepare drainage channels before monsoon
- Use raised bed technique in flood-prone areas
- Store seeds and fertilizers in dry conditions

🌡️ **Check our Weather Module** for real-time updates and 5-day forecast!"""
    },
}

GREETINGS = ['hello', 'hi', 'hey', 'namaste', 'good morning', 'good afternoon', 'good evening']
NAVIGATION_HINTS = {
    'crop': 'the Crop Recommendation module',
    'disease': 'the Leaf Disease Detection module',
    'weather': 'the Weather module',
    'chat': 'this chatbot',
}


def get_rule_based_response(message: str) -> str:
    msg_lower = message.lower()

    # Greeting
    if any(g in msg_lower for g in GREETINGS):
        return (
            "🌱 Namaste! I'm your KrishiMitra AI agriculture assistant.\n\n"
            "I can help you with:\n"
            "• Crop selection & management\n"
            "• Pest & disease identification\n"
            "• Irrigation & fertilization tips\n"
            "• Soil health guidance\n"
            "• Weather-based farming advice\n\n"
            "What farming question can I answer for you today?"
        )

    # Thank you
    if any(w in msg_lower for w in ['thank', 'thanks', 'shukriya', 'dhanyawad']):
        return "🙏 You're welcome! Feel free to ask any agriculture questions anytime. Happy farming!"

    # Knowledge base match
    for topic, data in KNOWLEDGE_BASE.items():
        if any(kw in msg_lower for kw in data['keywords']):
            return data['response']

    # Module navigation hints
    if 'photo' in msg_lower or 'image' in msg_lower or 'scan' in msg_lower:
        return "📸 You can upload a leaf photo in the **Leaf Disease Detection** module to identify plant diseases instantly. Tap the 🍃 card on your dashboard!"

    if 'price' in msg_lower or 'market' in msg_lower or 'mandi' in msg_lower:
        return "📊 Market price information will be available in a future update. Currently, I recommend checking your local mandi prices or the eNAM portal (enam.gov.in) for crop prices."

    # Default helpful response
    return (
        "🤔 I'm not sure about that specific question. Here's what I can help with:\n\n"
        "• **Crop selection** — which crop to grow\n"
        "• **Diseases & pests** — identification and treatment\n"
        "• **Fertilizers** — types, timing, application\n"
        "• **Irrigation** — techniques and scheduling\n"
        "• **Soil health** — testing and improvement\n"
        "• **Weather advice** — season-specific tips\n\n"
        "Try asking: *'What fertilizer should I use for wheat?'* or *'How to control tomato blight?'*"
    )


def get_llm_response(message: str, user_context: dict = None) -> str:
    """Get response from LLM API if available."""
    if OPENAI_API_KEY:
        try:
            headers = {
                'Authorization': f'Bearer {OPENAI_API_KEY}',
                'Content-Type': 'application/json'
            }
            payload = {
                'model': 'gpt-3.5-turbo',
                'messages': [
                    {
                        'role': 'system',
                        'content': (
                            'You are KrishiMitra AI, an expert agriculture assistant helping '
                            'Indian farmers. Provide practical, concise advice about crop cultivation, '
                            'soil health, pest management, irrigation, and farming practices. '
                            'Use simple language suitable for farmers. Include emojis for readability.'
                        )
                    },
                    {'role': 'user', 'content': message}
                ],
                'max_tokens': 400,
                'temperature': 0.7
            }
            res = requests.post(
                'https://api.openai.com/v1/chat/completions',
                json=payload, headers=headers, timeout=15
            )
            if res.status_code == 200:
                return res.json()['choices'][0]['message']['content']
        except Exception:
            pass

    return None


@chatbot_bp.route('/message', methods=['POST'])
@jwt_required()
def message():
    user_id = get_jwt_identity()
    data = request.get_json()
    user_message = data.get('message', '').strip()

    if not user_message:
        return jsonify({'message': 'Message cannot be empty'}), 400

    if len(user_message) > 1000:
        return jsonify({'message': 'Message too long (max 1000 characters)'}), 400

    # Try LLM first, fall back to rule-based
    response = get_llm_response(user_message)
    if not response:
        response = get_rule_based_response(user_message)

    # Log conversation
    try:
        conn = get_connection()
        cursor = conn.cursor()
        cursor.execute(
            "INSERT INTO chat_logs (user_id, message, response) VALUES (%s, %s, %s)",
            (user_id, user_message, response)
        )
        conn.commit()
        cursor.close()
        conn.close()
    except Exception:
        pass

    return jsonify({'response': response}), 200


@chatbot_bp.route('/history', methods=['GET'])
@jwt_required()
def history():
    user_id = get_jwt_identity()
    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("""
            SELECT message, response, created_at
            FROM chat_logs
            WHERE user_id = %s
            ORDER BY created_at DESC
            LIMIT 50
        """, (user_id,))
        rows = cursor.fetchall()
        for r in rows:
            r['created_at'] = str(r['created_at'])
        cursor.close()
        conn.close()
        return jsonify({'history': rows}), 200
    except Exception as e:
        return jsonify({'message': str(e)}), 500
