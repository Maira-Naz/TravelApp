import 'package:flutter/material.dart';
import '../../core/core.dart';
import '../../core/models.dart';
import '../../core/storage.dart';
import '../destinations/place_service.dart';
import '../alerts/alerts_service.dart';

class TripStore extends ChangeNotifier {
  static final TripStore i = TripStore._();
  TripStore._();

  List<Trip> trips = [];
  List<Stop> stops = [];
  List<Expense> expenses = [];
  List<TripPlace> places = [];
  List<Booking> bookings = [];

  List<T> _read<T>(String k, T Function(Map<String, dynamic>) f) {
    final s = Store.getJson(k);
    if (s is! List) return [];
    return s.map((e) => f(Map<String, dynamic>.from(e as Map))).toList();
  }

  void load() {
    trips = _read('trips', Trip.fromJson);
    stops = _read('trip_stops', Stop.fromJson);
    expenses = _read('trip_expenses', Expense.fromJson);
    places = _read('trip_places', TripPlace.fromJson);
    bookings = _read('bookings', Booking.fromJson);
    notifyListeners();
  }

  void reset() {
    trips = [];
    stops = [];
    expenses = [];
    places = [];
    bookings = [];
    notifyListeners();
  }

  void touch({bool t = false, bool s = false, bool e = false, bool p = false, bool b = false}) {
    if (t) Store.setJson('trips', trips.map((x) => x.toJson()).toList());
    if (s) Store.setJson('trip_stops', stops.map((x) => x.toJson()).toList());
    if (e) Store.setJson('trip_expenses', expenses.map((x) => x.toJson()).toList());
    if (p) Store.setJson('trip_places', places.map((x) => x.toJson()).toList());
    if (b) Store.setJson('bookings', bookings.map((x) => x.toJson()).toList());
    notifyListeners();
  }

  Trip? tripById(String? id) {
    for (final t in trips) {
      if (t.id == id) return t;
    }
    return null;
  }

  Booking? bookingById(String? id) {
    for (final b in bookings) {
      if (b.id == id) return b;
    }
    return null;
  }

  Trip? get active {
    if (trips.isEmpty) return null;
    final cur = trips.where((t) => t.status == 'Ongoing').toList();
    if (cur.isNotEmpty) return cur.first;
    final up = trips.where((t) => t.status == 'Upcoming').toList()..sort((a, b) => a.start.compareTo(b.start));
    if (up.isNotEmpty) return up.first;
    final past = [...trips]..sort((a, b) => b.end.compareTo(a.end));
    return past.first;
  }

  List<Stop> stopsFor(String tid) => stops.where((s) => s.tripId == tid).toList();
  List<Expense> expensesFor(String tid) => expenses.where((e) => e.tripId == tid).toList();
  List<TripPlace> placesFor(String tid) => places.where((p) => p.tripId == tid).toList();
  int spentFor(String tid) => expensesFor(tid).fold(0, (a, e) => a + e.amount);

  void addTrip(Trip t) {
    trips.add(t);
    touch(t: true);
    AlertService.checkAllTrips();
  }

  void updateTrip(Trip t) {
    for (final s in stops) {
      if (s.tripId == t.id && s.day >= t.days) s.day = t.days - 1;
    }
    touch(t: true, s: true);
    AlertService.checkAllTrips();
  }

  void deleteTrip(Trip t) {
    trips.remove(t);
    stops.removeWhere((s) => s.tripId == t.id);
    expenses.removeWhere((e) => e.tripId == t.id);
    places.removeWhere((p) => p.tripId == t.id);
    touch(t: true, s: true, e: true, p: true);
    AlertService.checkAllTrips();
  }

  void addStop(Stop s) { stops.add(s); touch(s: true); }
  void removeStop(Stop s) { stops.remove(s); touch(s: true); }
  void addExpense(Expense e) { expenses.add(e); touch(e: true); }
  void removeExpense(Expense e) { expenses.remove(e); touch(e: true); }
  void addPlace(TripPlace p) { places.add(p); touch(p: true); }
  void removePlace(TripPlace p) { places.remove(p); touch(p: true); }

  void addBooking(Booking b) { bookings.add(b); touch(b: true); }
  void removeBooking(Booking b) { bookings.remove(b); touch(b: true); }

  static String _expenseCat(String kind) {
    switch (kind) {
      case 'Hotel':
        return 'Stay';
      case 'Flight':
      case 'Bus':
      case 'Train':
      case 'Car rental':
        return 'Transport';
      case 'Food':
        return 'Food';
      case 'Tour':
        return 'Activities';
      default:
        return 'Other';
    }
  }

  Booking addBookingForDestination({
    required String destination,
    String? tripName,
    required String kind,
    required String title,
    required DateTime start,
    DateTime? end,
    int amount = 0,
    String reference = '',
    String notes = '',
  }) {
    final custom = tripName != null;
    final name = custom ? tripName : '$destination trip';
    final s = dateOnly(start), e = dateOnly(end ?? start);
    final bid = newId();
    final booking = Booking(
        id: bid, source: custom ? 'manual' : 'marked', kind: kind, title: title, place: destination,
        start: s, end: end == null ? null : e, createdAt: DateTime.now(), amount: amount, reference: reference, notes: notes);

    Trip? trip;
    for (final t in trips) {
      final sameName = t.source == 'booking' && t.name.toLowerCase() == name.toLowerCase();
      final overlaps = !s.isAfter(t.end) && !e.isBefore(t.start);
      if (sameName && (custom || overlaps)) {
        trip = t;
        break;
      }
    }

    if (trip == null) {
      trip = Trip(
          id: newId(), name: name, destination: destination, type: 'Other', start: s, end: e,
          budget: amount, notes: notes, source: 'booking', bookingId: bid);
      trips.add(trip);
      stops.add(Stop(
          id: newId(), tripId: trip.id, day: 0, time: const TimeOfDay(hour: 9, minute: 0),
          title: 'Travel to $destination', sub: kind == 'Hotel' ? 'Check in at $title' : title));
      if (!custom) {
        Place? place;
        for (final p in PlaceService.all) {
          if (p.name.toLowerCase() == destination.toLowerCase()) { place = p; break; }
        }
        final spots = place?.spots ?? [];
        for (var k = 0; k < spots.length; k++) {
          final day = (k + 1) < trip.days ? k + 1 : trip.days - 1;
          // FIXED: Spot is now an object with name/details/duration/difficulty
          stops.add(Stop(
              id: newId(), tripId: trip.id, day: day, time: TimeOfDay(hour: 10 + (k + 1 - day).clamp(0, 6), minute: 0),
              title: spots[k].name, sub: spots[k].details));
          places.add(TripPlace(id: newId(), tripId: trip.id, name: spots[k].name));
        }
      }
    } else {
      if (s.isBefore(trip.start)) trip.start = s;
      if (e.isAfter(trip.end)) trip.end = e;
      trip.budget += amount;
      trip.bookingId ??= bid;
      for (final st in stops) {
        if (st.tripId == trip.id && st.day >= trip.days) st.day = trip.days - 1;
      }
    }
    booking.tripId = trip.id;
    bookings.add(booking);
    if (amount > 0) expenses.add(Expense(id: newId(), tripId: trip.id, name: title, cat: _expenseCat(kind), amount: amount));
    touch(t: true, s: true, e: true, p: true, b: true);
    PlaceService.notify('Booking added', '$title, ${rangeText(s, e)}. It is in your Trips tab under "${trip.name}".');
    AlertService.checkAllTrips();
    return booking;
  }
}