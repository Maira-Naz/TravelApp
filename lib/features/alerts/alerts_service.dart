import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../core/app_state.dart';
import '../../core/core.dart';
import '../../core/models.dart';
import '../../core/storage.dart';
import '../destinations/place_service.dart';
import '../notifications/notifications_service.dart';
import '../trips/trip_store.dart';
import '../weather/open_meteo.dart';

class TripAlert {
  final String tripId, tripName, placeName;
  final DateTime date;
  final String level; // 'red', 'orange', 'green'
  final String kind; // 'snow', 'rain', 'wind', 'clear'
  final String title, message;
  TripAlert({required this.tripId, required this.tripName, required this.placeName, required this.date,
      required this.level, required this.kind, required this.title, required this.message});
}

class AlertService {
  /// Is se door ki date = "Early outlook": app me dikhega, phone notification nahi.
  static const _notifyDays = 7;

  static final alerts = ValueNotifier<List<TripAlert>>([]);
  /// Trips jinka mausam abhi check nahi ho saka (date door hai / internet nahi).
  static final unchecked = ValueNotifier<List<String>>([]);

  static Future<void>? _running;
  static bool _again = false;
  static int _session = 0; // logout pe badalta hai

  // App khulne pe + trip badalne pe + background me - sab yahi call hoga
  static Future<void> checkAllTrips() {
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  static void reset() {
    _session++;
    alerts.value = [];
    unchecked.value = [];
    NotificationService.cancelAll();
  }

  static Future<void> _loop() async {
    do {
      _again = false;
      try {
        await _check();
      } catch (e) {
        debugPrint('Alert check failed: $e');
      }
    } while (_again);
  }

  static Future<void> _check() async {
    final session = _session;
    final found = <TripAlert>[];
    final skipped = <String>[];
    final today = dateOnly(DateTime.now());

    for (final trip in [...TripStore.i.trips]) {
      if (trip.status == 'Completed') continue;

      final forecast = await _fetchForecast(trip.destination);
      if (session != _session) return;

      var covered = false;
      for (final day in forecast ?? const <Map<String, dynamic>>[]) {
        final date = DateTime.parse(day['date']);
        if (date.isBefore(today) || date.isBefore(dateOnly(trip.start)) || date.isAfter(dateOnly(trip.end))) continue;
        covered = true;
        final alert = _evaluate(trip, date, day);
        if (alert != null) found.add(alert);
      }
      if (!covered) {
        skipped.add(forecast == null
            ? '${trip.name}: weather could not be checked.'
            : '${trip.name}: forecast for your dates is not available yet.');
      }
    }

    const rank = {'red': 0, 'orange': 1, 'green': 2};
    found.sort((a, b) {
      final r = rank[a.level]!.compareTo(rank[b.level]!);
      return r != 0 ? r : a.date.compareTo(b.date);
    });
    alerts.value = found;
    unchecked.value = skipped;
    await _send(found, session);
  }

  // Ek alert sirf ek baar bheja jata hai (phone pe save rehta hai)
  static Future<void> _send(List<TripAlert> list, int session) async {
    final storeKey = 'sent_alerts';
    await Store.reload();
    List<String> sent;
    try {
      sent = List<String>.from(jsonDecode(Store.localGet(storeKey) ?? '[]'));
    } catch (_) {
      sent = [];
    }
    for (final a in list) {
      final key = '${a.tripId}_${a.date.toIso8601String()}_${a.kind}_${a.level}';
      if (session != _session || sent.contains(key)) continue;
      if (daysBetween(DateTime.now(), a.date) > _notifyDays) continue; // early outlook
      sent.add(key);
      if (sent.length > 200) sent.removeAt(0);
      await Store.localSet(storeKey, jsonEncode(sent));

      PlaceService.notify(a.title, a.message);

      final setting = a.level == 'green' ? 'Weather updates' : 'Safety alerts';
      if (AppState.notifs.value[setting] == false) continue;
      try {
        await NotificationService.show(title: a.title, body: a.message, id: key);
      } catch (e) {
        debugPrint('Notification failed: $e');
      }
    }
  }

  // Place list me ho to lat/lng, warna naam se dhoondo
  static Future<(double, double)?> _locate(String destination) async {
    final d = destination.toLowerCase().trim();
    for (final p in PlaceService.all) {
      final n = p.name.toLowerCase().trim();
      if (n.isEmpty || (p.lat == 0 && p.lng == 0)) continue;
      if (d == n || d.contains(n) || n.contains(d)) return (p.lat, p.lng);
    }
    final r = await findPlace(destination);
    return r == null ? null : ((r['latitude'] as num).toDouble(), (r['longitude'] as num).toDouble());
  }

  /// 16 din ka daily forecast: har din {date, snow (cm), rain (mm), wind (km/h)}
  static Future<List<Map<String, dynamic>>?> _fetchForecast(String destination) async {
    Map<String, dynamic>? j;
    try {
      final at = await _locate(destination);
      if (at == null) return null;
      j = await openMeteo('api', '/v1/forecast', {
      'latitude': '${at.$1}',
      'longitude': '${at.$2}',
      'daily': 'snowfall_sum,rain_sum,showers_sum,wind_speed_10m_max',
      'forecast_days': '16',
      'timezone': 'auto',
      });
    } catch (_) {
      return null;
    }
    final d = j?['daily'] as Map<String, dynamic>?;
    if (d == null) return null;
    final dates = d['time'] as List;
    num? v(String k, int i) => (d[k] as List)[i] as num?;
    return [
      for (var i = 0; i < dates.length; i++)
        if (v('wind_speed_10m_max', i) != null)
          {
            'date': dates[i],
            'snow': v('snowfall_sum', i) ?? 0,
            'rain': (v('rain_sum', i) ?? 0) + (v('showers_sum', i) ?? 0),
            'wind': v('wind_speed_10m_max', i),
          }
    ];
  }

  // YAHAN RULES HAIN - inko apne hisaab se tune kar sakte ho
  static TripAlert? _evaluate(Trip trip, DateTime date, Map<String, dynamic> d) {
    final snow = (d['snow'] as num).toDouble();
    final rain = (d['rain'] as num).toDouble();
    final wind = (d['wind'] as num).toDouble();
    final place = trip.destination;
    final on = fmtDate(date);
    TripAlert make(String level, String kind, String title, String message) => TripAlert(
        tripId: trip.id, tripName: trip.name, placeName: place, date: date,
        level: level, kind: kind,
        title: '${daysBetween(DateTime.now(), date) > _notifyDays ? 'Early outlook: ' : ''}$title - ${trip.name}',
        message: message);

    if (snow >= 15) {
      return make('red', 'snow', '⚠️ Heavy snowfall', 'Heavy snowfall expected in $place on $on. Roads may close. Consider delaying.');
    }
    if (rain >= 30) {
      return make('red', 'rain', '⚠️ Flood / landslide alert', 'Heavy rain expected in $place on $on (${rain.round()} mm). Avoid rivers, lakes and steep roads.');
    }
    if (snow >= 5) {
      return make('orange', 'snow', '⚠️ Snow alert', 'Snow expected in $place on $on (${snow.round()} cm). Check road status before travel.');
    }
    if (rain >= 15) {
      return make('orange', 'rain', '⚠️ Rain alert', 'Rain expected in $place on $on (${rain.round()} mm). Check road status before travel.');
    }
    if (wind >= 60) {
      return make('orange', 'wind', '⚠️ Strong wind', 'Strong wind expected in $place on $on (${wind.round()} km/h).');
    }
    // Sirf tab jab trip kal start ho rahi ho
    if (date == dateOnly(trip.start) && daysBetween(DateTime.now(), date) == 1) {
      return make('green', 'clear', '✅ No severe weather', 'No severe weather expected for your $place trip tomorrow.');
    }
    return null;
  }

  static List<TripAlert> forTrip(String tripId) => alerts.value.where((a) => a.tripId == tripId).toList();
}
