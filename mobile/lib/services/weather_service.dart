import 'dart:convert';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import '../models/atmosphere.dart';

class WeatherSnapshot {
  final double temperatureCelsius;
  final int weatherCode;
  final bool isDay;
  final String cityName;
  final DateTime fetchedAt;

  const WeatherSnapshot({
    required this.temperatureCelsius,
    required this.weatherCode,
    required this.isDay,
    required this.cityName,
    required this.fetchedAt,
  });

  String formattedTemperature({required bool useFahrenheit}) {
    final val = useFahrenheit ? (temperatureCelsius * 9.0 / 5.0 + 32.0) : temperatureCelsius;
    return '${val.round()}°';
  }

  IconData get icon {
    switch (weatherCode) {
      case 0:
        return isDay ? CupertinoIcons.sun_max : CupertinoIcons.moon_stars;
      case 1:
      case 2:
        return isDay ? CupertinoIcons.cloud_sun : CupertinoIcons.cloud_moon;
      case 3:
        return CupertinoIcons.cloud;
      case 45:
      case 48:
        return CupertinoIcons.cloud_fog;
      case 51:
      case 53:
      case 55:
      case 56:
      case 57:
        return CupertinoIcons.cloud_drizzle;
      case 61:
      case 63:
      case 65:
      case 66:
      case 67:
      case 80:
      case 81:
      case 82:
        return CupertinoIcons.cloud_rain;
      case 71:
      case 73:
      case 75:
      case 77:
      case 85:
      case 86:
        return CupertinoIcons.snow;
      case 95:
      case 96:
      case 99:
        return CupertinoIcons.cloud_bolt_rain;
      default:
        return isDay ? CupertinoIcons.cloud_sun : CupertinoIcons.cloud_moon;
    }
  }

  String get conditionLabel {
    switch (weatherCode) {
      case 0:
        return isDay ? 'Clear Sky' : 'Clear Night';
      case 1:
      case 2:
        return 'Partly Cloudy';
      case 3:
        return 'Overcast';
      case 45:
      case 48:
        return 'Mist & Fog';
      case 51:
      case 53:
      case 55:
      case 56:
      case 57:
        return 'Light Drizzle';
      case 61:
      case 63:
      case 65:
      case 66:
      case 67:
      case 80:
      case 81:
      case 82:
        return 'Rain';
      case 71:
      case 73:
      case 75:
      case 77:
      case 85:
      case 86:
        return 'Snow';
      case 95:
      case 96:
      case 99:
        return 'Thunderstorm';
      default:
        return 'Ambient Sky';
    }
  }

  AtmosphereId get suggestedAtmosphereId {
    switch (weatherCode) {
      case 51:
      case 53:
      case 55:
      case 56:
      case 57:
      case 61:
      case 63:
      case 65:
      case 66:
      case 67:
      case 80:
      case 81:
      case 82:
      case 95:
      case 96:
      case 99:
        return AtmosphereId.kyotoRain;
      case 71:
      case 73:
      case 75:
      case 77:
      case 85:
      case 86:
        return AtmosphereId.midnightCabin;
      case 0:
      case 1:
      case 2:
        return isDay ? AtmosphereId.alpineDawn : AtmosphereId.orbitalDrift;
      case 3:
      case 45:
      case 48:
        return temperatureCelsius <= 6.0 ? AtmosphereId.midnightCabin : AtmosphereId.nordicCoast;
      default:
        return isDay ? AtmosphereId.nordicCoast : AtmosphereId.orbitalDrift;
    }
  }
}

/// Keyless opt-in weather service using Open-Meteo + GeoJS auto-location.
/// Never invoked unless the user enables Live Weather in Studio Preferences.
class WeatherService {
  static Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(uri);
      final response = await request.close().timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw const HttpException('Weather unavailable');
      }
      final body = await response.transform(utf8.decoder).join();
      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close(force: true);
    }
  }

  static Future<WeatherSnapshot> fetchWeather(String cityOverride) async {
    final trimmed = cityOverride.trim();
    double lat;
    double lon;
    String city;

    if (trimmed.isNotEmpty) {
      final geoUri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
        'name': trimmed,
        'count': '1',
        'format': 'json',
      });
      final geoMap = await _getJson(geoUri);
      final results = geoMap['results'] as List<dynamic>?;
      if (results == null || results.isEmpty) {
        throw Exception('City "$trimmed" not found');
      }
      final first = results.first as Map<String, dynamic>;
      lat = (first['latitude'] as num).toDouble();
      lon = (first['longitude'] as num).toDouble();
      city = (first['name'] as String?) ?? trimmed;
    } else {
      final ipUri = Uri.https('get.geojs.io', '/v1/ip/geo.json');
      final ipMap = await _getJson(ipUri);
      lat = double.parse(ipMap['latitude'].toString());
      lon = double.parse(ipMap['longitude'].toString());
      final detectedCity = (ipMap['city'] as String?)?.trim() ?? '';
      final region = (ipMap['region'] as String?)?.trim() ?? '';
      city = detectedCity.isNotEmpty ? detectedCity : (region.isNotEmpty ? region : 'Local');
    }

    final forecastUri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': lat.toString(),
      'longitude': lon.toString(),
      'current': 'temperature_2m,weather_code,is_day',
      'timezone': 'auto',
    });
    final forecastMap = await _getJson(forecastUri);
    final current = forecastMap['current'] as Map<String, dynamic>;

    return WeatherSnapshot(
      temperatureCelsius: (current['temperature_2m'] as num).toDouble(),
      weatherCode: (current['weather_code'] as num).toInt(),
      isDay: (current['is_day'] as num).toInt() == 1,
      cityName: city,
      fetchedAt: DateTime.now(),
    );
  }
}
