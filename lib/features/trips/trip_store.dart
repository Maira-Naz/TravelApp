import 'package:flutter/material.dart';
import '../../core/core.dart';
import '../../core/models.dart';
import '../../core/storage.dart';
import '../destinations/place_info.dart';
import '../destinations/place_service.dart';

/// All trips, stops, expenses, places-to-visit and bookings of the signed-in user.
/// Saved to Firestore through Store; screens listen to this object and rebuild.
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

  /// Save the lists that changed (t trips, s stops, e expenses, p places, b bookings) and refresh screens.
  void touch({bool t = false, bool s = false, bool e = false, bool p = false, bool b = false}) {
    if (t) Store.setJson('trips', trips.map((x) => x.toJson()).toList());
    if (s) Store.setJson('trip_stops', stops.map((x) => x.toJson()).toList());
    if (e) Store.setJson('trip_expenses', expenses.map((x) => x.toJson()).toList());
    if (p) Store.setJson('trip_places', places.map((x) => x.toJson()).toList());
    if (b) Store.setJson('bookings', bookings.map((x) => x.toJson()).toList());
    notifyListeners();
  }

  // ---- lookups ----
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

  /// Ongoing trip, else the next upcoming one, else the most recent.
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

  // ---- trips ----
  void addTrip(Trip t) {
    trips.add(t);
    touch(t: true);
  }

  void updateTrip(Trip t) {
    for (final s in stops) {
      if (s.tripId == t.id && s.day >= t.days) s.day = t.days - 1; // keep stops inside the new dates
    }
    touch(t: true, s: true);
  }

  void deleteTrip(Trip t) {
    trips.remove(t);
    stops.removeWhere((s) => s.tripId == t.id);
    expenses.removeWhere((e) => e.tripId == t.id);
    places.removeWhere((p) => p.tripId == t.id);
    touch(t: true, s: true, e: true, p: true);
  }

  // ---- stops / expenses / places ----
  void addStop(Stop s) { stops.add(s); touch(s: true); }
  void removeStop(Stop s) { stops.remove(s); touch(s: true); }
  void addExpense(Expense e) { expenses.add(e); touch(e: true); }
  void removeExpense(Expense e) { expenses.remove(e); touch(e: true); }
  void addPlace(TripPlace p) { places.add(p); touch(p: true); }
  void removePlace(TripPlace p) { places.remove(p); touch(p: true); }

  // ---- bookings ----
  void addBooking(Booking b) { bookings.add(b); touch(b: true); }
  void removeBooking(Booking b) { bookings.remove(b); touch(b: true); }

  /// "Mark as booked" on a destination: creates ONE booking (the chosen hotel is its title)
  /// AND a linked trip that works like any other trip (day plan, places to visit, budget, expenses).
  /// Nothing is paid here: the cost, if given, is what the user paid elsewhere.
  Booking markPlaceBooked({
    required Place place,
    required String hotel,
    required DateTime start,
    required DateTime end,
    int amount = 0,
    String reference = '',
    String notes = '',
  }) {
    final tid = newId(), bid = newId();
    final s = dateOnly(start), e = dateOnly(end);
    final trip = Trip(
        id: tid, name: '${place.name} trip', destination: place.name, type: 'Other',
        start: s, end: e, budget: amount, notes: notes, source: 'booking', bookingId: bid);
    final booking = Booking(
        id: bid, source: 'marked', kind: 'Hotel', title: hotel, place: place.name,
        start: s, end: e, createdAt: DateTime.now(), amount: amount, reference: reference, notes: notes, tripId: tid);
    trips.add(trip);
    bookings.add(booking);
    stops.add(Stop(id: newId(), tripId: tid, day: 0, time: const TimeOfDay(hour: 9, minute: 0), title: 'Travel to ${place.name}', sub: 'Check in at $hotel'));
    final spots = PlaceInfo.of(place.name).spots;
    for (var k = 0; k < spots.length; k++) {
      final day = (k + 1) < trip.days ? k + 1 : trip.days - 1;
      stops.add(Stop(id: newId(), tripId: tid, day: day, time: TimeOfDay(hour: 10 + (k + 1 - day).clamp(0, 6), minute: 0), title: spots[k][0], sub: spots[k][1]));
      places.add(TripPlace(id: newId(), tripId: tid, name: spots[k][0]));
    }
    if (amount > 0) expenses.add(Expense(id: newId(), tripId: tid, name: 'Stay: $hotel', cat: 'Stay', amount: amount));
    touch(t: true, s: true, e: true, p: true, b: true);
    PlaceService.notify('Marked as booked', '${place.name}, ${rangeText(s, e)}. A trip was added to your Trips tab.');
    return booking;
  }

  static String _expenseCat(String kind) {
    switch (kind) {
      case 'Hotel':
        return 'Stay';
      case 'Flight':
      case 'Bus':
      case 'Train':
      case 'Car rental':
        return 'Transport';
      case 'Tour':
        return 'Activities';
      default:
        return 'Other';
    }
  }

  /// Add Booking > "Other": the user typed a new trip name, so make that trip and link the booking to it.
  void addBookingWithNewTrip(Booking b, String tripName) {
    final tid = newId();
    final trip = Trip(
        id: tid, name: tripName, destination: b.place, type: 'Other', start: dateOnly(b.start),
        end: dateOnly(b.end ?? b.start), budget: b.amount, notes: b.notes, source: 'booking', bookingId: b.id);
    b.tripId = tid;
    trips.add(trip);
    bookings.add(b);
    if (b.amount > 0) expenses.add(Expense(id: newId(), tripId: tid, name: b.title, cat: _expenseCat(b.kind), amount: b.amount));
    touch(t: true, e: true, b: true);
  }

  /// Add Booking > an existing trip: link the booking to it (the trip keeps its own dates and budget).
  void addBookingToTrip(Booking b, Trip t) {
    b.tripId = t.id;
    bookings.add(b);
    if (t.bookingId == null) t.bookingId = b.id;
    touch(t: true, b: true);
  }
}
