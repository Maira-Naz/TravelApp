import 'dart:convert';
import '../../core/storage.dart';
import 'open_meteo.dart';

class WeatherException implements Exception {
  final String message;
  WeatherException(this.message);
}

// ---- parsing helpers (times look like "2026-10-25T14:05") ----
DateTime _dt(String s) {
  final p = s.trim().split(RegExp(r'[ T]'));
  final d = p[0].split('-').map(int.parse).toList();
  final t = p.length > 1 ? p[1].split(':').map(int.parse).toList() : [0, 0];
  return DateTime(d[0], d[1], d[2], t[0], t[1]);
}

double _d(dynamic v) => v is num ? v.toDouble() : (double.tryParse('$v') ?? 0);
int _i(dynamic v) => v is num ? v.round() : (int.tryParse('$v') ?? 0);

class WHour {
  final DateTime time;
  final double temp;
  final String text;
  final int code, rain;
  final bool isDay;
  WHour(this.time, this.temp, this.text, this.code, this.rain, this.isDay);
  factory WHour.fromJson(Map<String, dynamic> j) => WHour(_dt(j['time']), _d(j['temp_c']), j['condition']['text'],
      _i(j['condition']['code']), _i(j['chance_of_rain']), _i(j['is_day']) == 1);
}

class WDay {
  final DateTime date;
  final double max, min, maxWind, uv, precip, avgVis;
  final int avgHumidity, rain, code;
  final String text, sunrise, sunset;
  final List<WHour> hours;
  WDay(this.date, this.max, this.min, this.maxWind, this.uv, this.precip, this.avgVis, this.avgHumidity, this.rain,
      this.code, this.text, this.sunrise, this.sunset, this.hours);
  factory WDay.fromJson(Map<String, dynamic> j) {
    final day = j['day'], astro = j['astro'];
    return WDay(
        _dt(j['date']), _d(day['maxtemp_c']), _d(day['mintemp_c']), _d(day['maxwind_kph']), _d(day['uv']),
        _d(day['totalprecip_mm']), _d(day['avgvis_km']), _i(day['avghumidity']), _i(day['daily_chance_of_rain']),
        _i(day['condition']['code']), day['condition']['text'], astro['sunrise'], astro['sunset'],
        (j['hour'] as List).map((h) => WHour.fromJson(Map<String, dynamic>.from(h))).toList());
  }
}

class Weather {
  final String place, region, country, text;
  final DateTime localTime, fetched;
  final double temp, feels, wind, gust, uv, vis, pressure, precip;
  final int humidity, cloud, code;
  final bool isDay;
  final List<WDay> days;
  Weather(this.place, this.region, this.country, this.text, this.localTime, this.fetched, this.temp, this.feels,
      this.wind, this.gust, this.uv, this.vis, this.pressure, this.precip, this.humidity, this.cloud, this.code,
      this.isDay, this.days);
  factory Weather.fromJson(Map<String, dynamic> j) {
    final l = j['location'], c = j['current'];
    return Weather(
        l['name'], l['region'] ?? '', l['country'] ?? '', c['condition']['text'], _dt(l['localtime']),
        j['_fetched'] == null ? DateTime.now() : DateTime.parse(j['_fetched']),
        _d(c['temp_c']), _d(c['feelslike_c']), _d(c['wind_kph']), _d(c['gust_kph']), _d(c['uv']), _d(c['vis_km']),
        _d(c['pressure_mb']), _d(c['precip_mm']), _i(c['humidity']), _i(c['cloud']), _i(c['condition']['code']),
        _i(c['is_day']) == 1,
        (j['forecast']['forecastday'] as List).map((d) => WDay.fromJson(Map<String, dynamic>.from(d))).toList());
  }
}

/// Real weather from Open-Meteo (16-day forecast, no key).
/// The last answer for each place is saved on the phone so it can be shown offline.
class WeatherService {
  static String _k(String q) => 'weather_om_${q.toLowerCase().trim()}';

  static Weather? cached(String q) {
    final s = Store.localGet(_k(q));
    if (s == null) return null;
    try {
      return Weather.fromJson(Map<String, dynamic>.from(jsonDecode(s)));
    } catch (_) {
      return null;
    }
  }

  static Future<Weather> fetch(String q, {String? label}) async {
    Map<String, dynamic>? j;
    var name = label ?? q, region = '', country = '';
    try {
      var at = q.split(',').map((e) => double.tryParse(e.trim())).toList();
      if (at.length != 2 || at.contains(null)) {
        final p = await findPlace(q);
        if (p == null) throw WeatherException('We could not find "$q". Try a nearby city.');
        at = [(p['latitude'] as num).toDouble(), (p['longitude'] as num).toDouble()];
        name = p['name'];
        region = p['admin1'] ?? '';
        country = p['country'] ?? '';
      }
      j = await openMeteo('api', '/v1/forecast', {
        'latitude': '${at[0]}',
        'longitude': '${at[1]}',
        'current': 'temperature_2m,apparent_temperature,relative_humidity_2m,is_day,precipitation,weather_code,cloud_cover,pressure_msl,wind_speed_10m,wind_gusts_10m,uv_index,visibility',
        'hourly': 'temperature_2m,weather_code,precipitation_probability,is_day,relative_humidity_2m,visibility',
        'daily': 'weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_sum,precipitation_probability_max,wind_speed_10m_max',
        'forecast_days': '16',
        'timezone': 'auto',
      });
    } on WeatherException {
      rethrow;
    } catch (_) {
      throw WeatherException('No internet connection.');
    }
    if (j == null) throw WeatherException('The weather service had a problem. Try again later.');
    try {
      final data = _convert(j, name, region, country);
      final w = Weather.fromJson(data);
      await Store.localSet(_k(q), jsonEncode(data));
      return w;
    } catch (_) {
      throw WeatherException('Could not read the weather data.');
    }
  }

  // WMO code -> (text, wohi icon code jo screen pehle se samajhti hai)
  static (String, int) _wmo(dynamic v) {
    final c = _i(v);
    if (c <= 1) return ('Clear', 1000);
    if (c == 2) return ('Partly cloudy', 1003);
    if (c == 3) return ('Overcast', 1009);
    if (c <= 48) return ('Fog', 1135);
    if (c <= 57) return ('Drizzle', 1153);
    if (c <= 67) return ('Rain', 1189);
    if (c <= 77) return ('Snow', 1219);
    if (c <= 82) return ('Rain showers', 1240);
    if (c <= 86) return ('Snow showers', 1255);
    return ('Thunderstorm', 1276);
  }

  static Map<String, dynamic> _cond(dynamic v) => {'text': _wmo(v).$1, 'code': _wmo(v).$2};

  static String _clock(String iso) {
    final t = _dt(iso);
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  /// Open-Meteo ka jawab usi shakal me badalta hai jo Weather.fromJson parhta hai.
  static Map<String, dynamic> _convert(Map<String, dynamic> j, String name, String region, String country) {
    final c = j['current'], h = j['hourly'], d = j['daily'];
    final times = h['time'] as List;
    double avg(String k, List<int> ids) => ids.isEmpty ? 0 : ids.fold(0.0, (a, i) => a + _d(h[k][i])) / ids.length;
    final days = <Map<String, dynamic>>[];
    for (var n = 0; n < (d['time'] as List).length; n++) {
      if (d['temperature_2m_max'][n] == null) continue;
      final date = d['time'][n] as String;
      final ids = [for (var i = 0; i < times.length; i++) if ('${times[i]}'.startsWith(date)) i];
      days.add({
        'date': date,
        'day': {
          'maxtemp_c': d['temperature_2m_max'][n],
          'mintemp_c': d['temperature_2m_min'][n],
          'maxwind_kph': d['wind_speed_10m_max'][n],
          'uv': d['uv_index_max'][n],
          'totalprecip_mm': d['precipitation_sum'][n],
          'avgvis_km': avg('visibility', ids) / 1000,
          'avghumidity': avg('relative_humidity_2m', ids),
          'daily_chance_of_rain': d['precipitation_probability_max'][n],
          'condition': _cond(d['weather_code'][n]),
        },
        'astro': {'sunrise': _clock(d['sunrise'][n]), 'sunset': _clock(d['sunset'][n])},
        'hour': [
          for (final i in ids)
            {
              'time': times[i],
              'temp_c': h['temperature_2m'][i],
              'condition': _cond(h['weather_code'][i]),
              'chance_of_rain': h['precipitation_probability'][i],
              'is_day': h['is_day'][i],
            }
        ],
      });
    }
    return {
      '_fetched': DateTime.now().toIso8601String(),
      'location': {'name': name, 'region': region, 'country': country, 'localtime': c['time']},
      'current': {
        'condition': _cond(c['weather_code']),
        'temp_c': c['temperature_2m'],
        'feelslike_c': c['apparent_temperature'],
        'wind_kph': c['wind_speed_10m'],
        'gust_kph': c['wind_gusts_10m'],
        'uv': c['uv_index'],
        'vis_km': _d(c['visibility']) / 1000,
        'pressure_mb': c['pressure_msl'],
        'precip_mm': c['precipitation'],
        'humidity': c['relative_humidity_2m'],
        'cloud': c['cloud_cover'],
        'is_day': c['is_day'],
      },
      'forecast': {'forecastday': days},
    };
  }
}
