import 'package:flutter/material.dart';
import '../../core/core.dart';
import '../../core/models.dart';
import '../destinations/place_info.dart';
import '../trips/trip_store.dart';
import 'booking_detail_screen.dart';

/// One form for every way of tracking a booking (tracking only, no payment):
///  * Mark as booked on a destination  -> pass [place]: choose a listed hotel or "Other", add details.
///    Saving creates the booking AND a trip in the Trips tab.
///  * Bookings tab > Add booking       -> first choose the trip (or "Other" and type a trip name), then add details.
///  * Edit                              -> pass [booking].
class AddBookingScreen extends StatefulWidget {
  final Booking? booking;
  final Place? place;
  const AddBookingScreen({super.key, this.booking, this.place});
  @override
  State<AddBookingScreen> createState() => _AddBookingScreenState();
}

class _AddBookingScreenState extends State<AddBookingScreen> {
  static const kinds = ['Hotel', 'Flight', 'Bus', 'Train', 'Car rental', 'Tour', 'Other'];
  static const other = 'Other';

  bool get isEdit => widget.booking != null;
  bool get isDest => !isEdit && widget.place != null;
  bool get isManual => !isEdit && widget.place == null;

  // manual mode: step 1 = choose a trip
  bool chosen = false;
  Trip? trip; // null + chosen = "Other" (new trip)

  // destination mode: hotel choice
  late final List<String> hotelNames = [
    if (widget.place != null) ...PlaceInfo.of(widget.place!.name).hotels.map((h) => h[0]),
    other,
  ];
  late String hotel = hotelNames.first;

  late final tripName = TextEditingController();
  late final title = TextEditingController(text: widget.booking?.title ?? '');
  late final place = TextEditingController(text: widget.booking?.place ?? widget.place?.name ?? '');
  late final amount = TextEditingController(text: (widget.booking?.amount ?? 0) > 0 ? '${widget.booking!.amount}' : '');
  late final ref = TextEditingController(text: widget.booking?.reference ?? '');
  late final notes = TextEditingController(text: widget.booking?.notes ?? '');
  late String kind = kinds.contains(widget.booking?.kind) ? widget.booking!.kind : 'Hotel';
  late DateTime? start = widget.booking?.start;
  late DateTime? end = widget.booking?.end;
  Map<String, String> err = {};

  void _clear(String k) => setState(() => err.remove(k));

  Future<void> _pick(bool isStart) async {
    final d = await pickDate(context, (isStart ? start : end) ?? start ?? dateOnly(DateTime.now()));
    if (d == null) return;
    setState(() {
      if (isStart) {
        start = dateOnly(d);
        if (end != null && end!.isBefore(start!)) end = null;
      } else {
        end = dateOnly(d);
      }
      err.remove('dates');
    });
  }

  void _chooseTrip(Trip? t) => setState(() {
        chosen = true;
        trip = t;
        if (t != null) {
          place.text = t.destination;
          start = t.start;
          end = t.end;
        }
      });

  void _save() {
    final errs = <String, String>{};
    if (isManual && trip == null && tripName.text.trim().isEmpty) errs['tripName'] = 'Enter the trip name';
    final needsName = isDest ? hotel == other : true;
    if (needsName && title.text.trim().isEmpty) errs['title'] = isDest ? 'Enter the hotel name' : 'Give this booking a name';
    if (place.text.trim().isEmpty) errs['place'] = 'Enter the place';
    if (start == null) {
      errs['dates'] = isDest ? 'Choose the check-in date' : 'Choose the start date';
    } else if (isDest && end == null) {
      errs['dates'] = 'Choose the check-out date';
    } else if (end != null && end!.isBefore(start!)) {
      errs['dates'] = 'The end date must be after the start date';
    }
    final a = amount.text.trim().isEmpty ? 0 : int.tryParse(amount.text.trim());
    if (a == null || a < 0) errs['amount'] = 'Enter a valid amount';
    setState(() => err = errs);
    if (errs.isNotEmpty) return;

    final nav = Navigator.of(context);
    if (isEdit) {
      final b = widget.booking!;
      b.title = title.text.trim();
      b.kind = kind;
      b.place = place.text.trim();
      b.start = start!;
      b.end = end;
      b.amount = a!;
      b.reference = ref.text.trim();
      b.notes = notes.text.trim();
      // a trip that was created from this booking follows its dates
      final t = TripStore.i.tripById(b.tripId);
      if (t != null && t.source == 'booking') {
        t.start = b.start;
        t.end = b.end ?? b.start;
        TripStore.i.updateTrip(t);
      }
      TripStore.i.touch(b: true);
      nav.pop();
      return;
    }

    Booking made;
    if (isDest) {
      made = TripStore.i.markPlaceBooked(
          place: widget.place!,
          hotel: hotel == other ? title.text.trim() : hotel,
          start: start!, end: end!, amount: a!, reference: ref.text.trim(), notes: notes.text.trim());
    } else {
      made = Booking(
          id: newId(), source: 'manual', kind: kind, title: title.text.trim(), place: place.text.trim(),
          start: start!, end: end, createdAt: DateTime.now(), amount: a!, reference: ref.text.trim(), notes: notes.text.trim());
      if (trip == null) {
        TripStore.i.addBookingWithNewTrip(made, tripName.text.trim());
      } else {
        TripStore.i.addBookingToTrip(made, trip!);
      }
    }
    // show the new booking's details (with View trip / Edit details)
    nav.pushReplacement(MaterialPageRoute(builder: (_) => BookingDetailScreen(bookingId: made.id)));
  }

  Widget _label(String t) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 8), child: Text(t, style: head(18)));

  // ---------- step 1 (Add booking tab): which trip? ----------
  Widget _tripPicker() => AnimatedBuilder(
        animation: TripStore.i,
        builder: (_, __) {
          final trips = [...TripStore.i.trips]..sort((a, b) => b.start.compareTo(a.start));
          return SubPage('Add a booking',
              sub: 'Which trip is this booking for?',
              child: ListView(padding: const EdgeInsets.symmetric(horizontal: 22), children: [
                for (final t in trips)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Box(
                        onTap: () => _chooseTrip(t),
                        child: Row(children: [
                          PlaceThumb(thumbs[t.destination.length % 4], size: 52),
                          const SizedBox(width: 14),
                          Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(t.name, style: body(16, c: C.forest, w: FontWeight.w800)),
                            Text('${t.destination}  ·  ${rangeText(t.start, t.end)}', style: body(13)),
                          ])),
                          const Icon(Icons.chevron_right, color: C.muted),
                        ])),
                  ),
                Box(
                    onTap: () => _chooseTrip(null),
                    child: Row(children: [
                      Container(
                          width: 52, height: 52,
                          decoration: BoxDecoration(color: const Color(0xFFE3EEE7), borderRadius: BorderRadius.circular(16)),
                          child: const Icon(Icons.add, color: C.forest)),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Other', style: body(16, c: C.forest, w: FontWeight.w800)),
                        Text('Not in the list? Add a new trip name', style: body(13)),
                      ])),
                      const Icon(Icons.chevron_right, color: C.muted),
                    ])),
                const SizedBox(height: 16),
              ]));
        },
      );

  @override
  Widget build(BuildContext context) {
    if (isManual && !chosen) return _tripPicker();
    return SubPage(isEdit ? 'Edit booking' : (isDest ? 'Mark as booked' : 'Booking details'),
        sub: isDest
            ? '${widget.place!.name}: choose your hotel and add the details'
            : (isEdit ? 'Update the details of this booking' : 'Add the details of your booking'),
        bottom: SizedBox(width: double.infinity, child: Btn(isEdit ? 'Save changes' : (isDest ? 'Save as booked' : 'Save booking'), _save)),
        child: ListView(padding: const EdgeInsets.symmetric(horizontal: 22), children: [
          if (isDest) ...[
            Box(
                child: Row(children: [
              const Icon(Icons.place_outlined, color: C.sage),
              const SizedBox(width: 10),
              Expanded(child: Text(widget.place!.name, style: body(16, c: C.forest, w: FontWeight.w800))),
            ])),
            _label('Hotel'),
            ChipRow(hotelNames, hotel, (v) => setState(() {
                  hotel = v;
                  err.remove('title');
                })),
            if (hotel == other) ...[
              const SizedBox(height: 14),
              AppField(title, 'Hotel name', Icons.hotel_outlined, error: err['title'], action: TextInputAction.next, onChanged: (_) => _clear('title')),
            ],
          ] else ...[
            if (isManual) ...[
              if (trip != null)
                Box(
                    child: Row(children: [
                  const Icon(Icons.luggage_outlined, color: C.sage),
                  const SizedBox(width: 10),
                  Expanded(child: Text('Trip: ${trip!.name}', style: body(16, c: C.forest, w: FontWeight.w800))),
                  TextButton(onPressed: () => setState(() => chosen = false), child: const Text('Change')),
                ]))
              else ...[
                AppField(tripName, 'Trip name (e.g. Family trip to Murree)', Icons.luggage_outlined, error: err['tripName'], action: TextInputAction.next, onChanged: (_) => _clear('tripName')),
                Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => chosen = false), child: const Text('Choose an existing trip instead'))),
              ],
              const SizedBox(height: 14),
            ],
            AppField(title, 'Booking name (e.g. PC Hotel, Skardu)', Icons.confirmation_number_outlined, error: err['title'], action: TextInputAction.next, onChanged: (_) => _clear('title')),
            _label('Type'),
            ChipRow(kinds, kind, (v) => setState(() => kind = v)),
            const SizedBox(height: 18),
            AppField(place, 'Place / destination', Icons.place_outlined, error: err['place'], action: TextInputAction.next, onChanged: (_) => _clear('place')),
          ],
          _label('Dates'),
          DateTile(isDest ? 'Check-in date' : 'Start date', start, () => _pick(true)),
          const SizedBox(height: 10),
          DateTile(isDest ? 'Check-out date' : 'End date (optional)', end, () => _pick(false), empty: 'Not set'),
          if (end != null && !isDest) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => end = null), child: const Text('Clear end date'))),
          if (err['dates'] != null) Padding(padding: const EdgeInsets.only(top: 6, left: 8), child: Text(err['dates']!, style: body(13, c: C.rust, w: FontWeight.w700))),
          const SizedBox(height: 14),
          AppField(amount, 'Cost in PKR (optional, for your records)', Icons.payments_outlined, type: TextInputType.number, error: err['amount'], onChanged: (_) => _clear('amount')),
          const SizedBox(height: 14),
          AppField(ref, 'Confirmation number (optional)', Icons.tag, action: TextInputAction.next),
          const SizedBox(height: 14),
          AppField(notes, 'Notes (optional)', Icons.notes_outlined, maxLines: 3),
          const SizedBox(height: 16),
        ]));
  }
}
