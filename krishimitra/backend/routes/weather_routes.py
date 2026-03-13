"""
Weather data API routes using OpenWeatherMap.
"""
import os
import requests
from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required
from datetime import datetime

weather_bp = Blueprint('weather', __name__)

OPENWEATHER_API_KEY = os.getenv('OPENWEATHER_API_KEY', 'YOUR_API_KEY')
OW_BASE = 'https://api.openweathermap.org/data/2.5'

WEATHER_ICONS = {
    '01': '☀️', '02': '🌤️', '03': '☁️', '04': '🌥️',
    '09': '🌧️', '10': '🌦️', '11': '⛈️', '13': '❄️', '50': '🌫️'
}

DAYS = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday']


def get_weather_icon(icon_code: str) -> str:
    prefix = icon_code[:2] if icon_code else '01'
    return WEATHER_ICONS.get(prefix, '🌡️')


@weather_bp.route('', methods=['GET'])
@jwt_required()
def get_weather():
    lat = request.args.get('lat', type=float)
    lon = request.args.get('lon', type=float)

    if lat is None or lon is None:
        return jsonify({'message': 'lat and lon query parameters are required'}), 400

    try:
        # Current weather
        current_url = f"{OW_BASE}/weather?lat={lat}&lon={lon}&appid={OPENWEATHER_API_KEY}&units=metric"
        current_res = requests.get(current_url, timeout=10)

        if current_res.status_code != 200:
            return jsonify({'message': 'Weather API error. Check your API key.'}), 502

        cw = current_res.json()

        # Forecast
        forecast_url = f"{OW_BASE}/forecast?lat={lat}&lon={lon}&appid={OPENWEATHER_API_KEY}&units=metric"
        forecast_res = requests.get(forecast_url, timeout=10)
        forecast_data = []

        if forecast_res.status_code == 200:
            fc = forecast_res.json()
            daily = {}
            for item in fc['list']:
                date = item['dt_txt'].split(' ')[0]
                if date not in daily:
                    daily[date] = []
                daily[date].append(item)

            for date, items in list(daily.items())[:5]:
                temps = [i['main']['temp'] for i in items]
                icon_code = items[len(items)//2]['weather'][0]['icon']
                desc = items[len(items)//2]['weather'][0]['description']
                dt = datetime.strptime(date, '%Y-%m-%d')
                forecast_data.append({
                    'date': date,
                    'day': DAYS[dt.weekday()],
                    'min_temp': round(min(temps), 1),
                    'max_temp': round(max(temps), 1),
                    'description': desc.capitalize(),
                    'icon': get_weather_icon(icon_code),
                })

        rain = cw.get('rain', {})
        rainfall = rain.get('1h', rain.get('3h', 0))

        response = {
            'city': cw.get('name', 'Your Location'),
            'country': cw.get('sys', {}).get('country', ''),
            'temperature': round(cw['main']['temp'], 1),
            'feels_like': round(cw['main']['feels_like'], 1),
            'min_temp': round(cw['main']['temp_min'], 1),
            'max_temp': round(cw['main']['temp_max'], 1),
            'humidity': cw['main']['humidity'],
            'pressure': cw['main']['pressure'],
            'wind_speed': round(cw.get('wind', {}).get('speed', 0), 1),
            'visibility': round(cw.get('visibility', 0) / 1000, 1),
            'description': cw['weather'][0]['description'].capitalize(),
            'icon': get_weather_icon(cw['weather'][0]['icon']),
            'rainfall': rainfall,
            'forecast': forecast_data,
            'lat': lat,
            'lon': lon,
        }

        return jsonify(response), 200

    except requests.Timeout:
        return jsonify({'message': 'Weather service timeout. Try again.'}), 504
    except Exception as e:
        return jsonify({'message': f'Weather error: {str(e)}'}), 500
