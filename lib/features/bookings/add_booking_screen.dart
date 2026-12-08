import 'package:flutter/material.dart';
import '../../core/core.dart';
import '../../core/models.dart';
import '../destinations/place_service.dart';
import '../trips/trip_store.dart';
import 'booking_detail_screen.dart';

/// Bookings tab > Add booking, step 1: choose a destination from the app's destination list
/// (built-in + cloud), or "Other" if it is not listed. Both open the same booking form.
class ChooseTripForBookingScreen extends StatelessWidget {
  const ChooseTripForBookingScreen({super.key});

  void _open(BuildContext context, Widget form) =>
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => form));

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<Place>>(
        valueListenable: PlaceService.remote,
        builder: (_, __, ___) {
          final all = PlaceService.all;
          return SubPage('Add a booking',
              sub: 'Which trip is this booking for?',
              child: ListView(padding: const EdgeInsets.symmetric(horizontal: 22), children: [
                for (final p in all)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Box(
                        onTap: () => _open(context, AddBookingScreen(place: p)),
                        child: Row(children: [
                          PlaceThumb(p.colors, size: 52),
                          const SizedBox(width: 14),
                          Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(p.name, style: body(16, c: C.forest, w: FontWeight.w800)),
                            if (p.region.isNotEmpty) Text(p.region, style: body(13)),
                          ])),
                          const Icon(Icons.chevron_right, color: C.muted),
                        ])),
                  ),
                Box(
                    onTap: () => _open(context, const AddBookingScreen(custom: true)),
                    child: Row(children: [
                      Container(
                          width: 52, height: 52,
                          decoration: BoxDecoration(color: const Color(0xFFE3EEE7), borderRadius: BorderRadius.circular(16)),
                          child: const Icon(Icons.add, color: C.forest)),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Other', style: body(16, c: C.forest, w: FontWeight.w800)),
                        Text('Not in the list? Add your own trip name', style: body(13)),
                      ])),
                      const Icon(Icons.chevron_right, color: C.muted),
                    ])),
                const SizedBox(height: 16),
              ]));
        },
      );
}

/// ONE booking form for everything (tracking only, no payment):
///  * [place]  - "Mark as booked" on a destination, or a destination picked in Add booking
///  * [custom] - Add booking > Other: the user types the trip name and place
///  * [booking] - edit an existing booking
/// Below the trip: choose a Type. If the type is Hotel and the place has listed hotels, they are shown
/// (plus Other to type one). For Other trips, or any other type, just type the booking name.
/// Saving adds the booking and puts it in a trip in the Trips tab.
class AddBookingScreen extends StatefulWidget {
  final Booking? booking;
  final Place? place;
  final bool custom;
  const AddBookingScreen({super.key, this.booking, this.place, this.custom = false});
  @override
  State<AddBookingScreen> createState() => _AddBookingScreenState();
}

class _AddBookingScreenState extends State<AddBookingScreen> {
  static const kinds = ['Hotel', 'Flight', 'Bus', 'Train', 'Car rental', 'Food', 'Tour', 'Other'];
  static const other = 'Other';

  bool get isEdit => widget.booking != null;
  bool get isDest => !isEdit && widget.place != null;
  bool get isCustom => !isEdit && widget.custom;

  /// Listed hotels of the chosen destination (empty for Other trips and places without data).
  // NEW: Hotels now come from Firestore, not from PlaceInfo.of()
  List<String> listedHotels = [];
  bool _hotelsLoading = true;
  bool get showHotelList => !isEdit && kind == 'Hotel' && listedHotels.isNotEmpty;
  String hotel = other;

  @override
  void initState() {
    super.initState();
    _loadHotels();
  }

  void _loadHotels() {
    if (!isDest || widget.place == null) {
      _hotelsLoading = false;
      return;
    }
    // NO getPlaceInfo anymore - hotels are already inside widget.place
    // because Place now comes from destinations.json
    listedHotels = widget.place!.hotels.map((h) => h.name).toList();
    if (listedHotels.isNotEmpty) {
      hotel = listedHotels.first;
    }
    _hotelsLoading = false;
    if (mounted) setState(() {});
  }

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

  String get _nameHint {
    switch (kind) {
      case 'Hotel':
        return 'Hotel name';
      case 'Flight':
        return 'Flight (e.g. Islamabad to Skardu)';
      case 'Bus':
      case 'Train':
        return '$kind (e.g. route or company)';
      case 'Car rental':
        return 'Car rental (company or car)';
      case 'Food':
        return 'Restaurant or meal booking';
      case 'Tour':
        return 'Tour name';
      default:
        return 'Booking name';
    }
  }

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

  void _save() {
    final errs = <String, String>{};
    if (isCustom && tripName.text.trim().isEmpty) errs['tripName'] = 'Enter the trip name';
    if (!isDest && place.text.trim().isEmpty) errs['place'] = 'Enter the place';
    final listedPick = showHotelList && hotel != other;
    if (!listedPick && title.text.trim().isEmpty) errs['title'] = kind == 'Hotel' ? 'Enter the hotel name' : 'Give this booking a name';
    final isHotel = kind == 'Hotel';
    if (start == null) {
      errs['dates'] = isHotel ? 'Choose the check-in date' : 'Choose the start date';
    } else if (!isEdit && isHotel && end == null) {
      errs['dates'] = 'Choose the check-out date';
    } else if (end != null && end!.isBefore(start!)) {
      errs['dates'] = 'The end date must be after the start date';
    }
    final a = amount.text.trim().isEmpty ? 0 : int.tryParse(amount.text.trim());
    if (a == null || a < 0) errs['amount'] = 'Enter a valid amount';
    setState(() => err = errs);
    if (errs.isNotEmpty) return;

    final nav = Navigator.of(context);
    final name = listedPick ? hotel : title.text.trim();
    if (isEdit) {
      final b = widget.booking!;
      b.title = name;
      b.kind = kind;
      b.place = place.text.trim();
      b.start = start!;
      b.end = end;
      b.amount = a!;
      b.reference = ref.text.trim();
      b.notes = notes.text.trim();
      // a trip made from bookings grows to cover this booking's dates
      final t = TripStore.i.tripById(b.tripId);
      if (t != null && t.source == 'booking') {
        final e = b.end ?? b.start;
        if (b.start.isBefore(t.start)) t.start = b.start;
        if (e.isAfter(t.end)) t.end = e;
        TripStore.i.updateTrip(t);
      }
      TripStore.i.touch(b: true);
      nav.pop();
      return;
    }

    final made = TripStore.i.addBookingForDestination(
        destination: isDest ? widget.place!.name : place.text.trim(),
        tripName: isCustom ? tripName.text.trim() : null,
        kind: kind, title: name, start: start!, end: end,
        amount: a!, reference: ref.text.trim(), notes: notes.text.trim());
    // show the new booking's details (with View trip / Edit details)
    nav.pushReplacement(MaterialPageRoute(builder: (_) => BookingDetailScreen(bookingId: made.id)));
  }

  Widget _label(String t) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 8), child: Text(t, style: head(18)));

  @override
  Widget build(BuildContext context) {
    final isHotel = kind == 'Hotel';
    return SubPage(isEdit ? 'Edit booking' : (isDest ? 'Mark as booked' : 'Booking details'),
        sub: isDest ? '${widget.place!.name}: choose the type and add the details' : (isEdit ? 'Update the details of this booking' : 'Add the details of your booking'),
        bottom: SizedBox(width: double.infinity, child: Btn(isEdit ? 'Save changes' : (isDest ? 'Save as booked' : 'Save booking'), _save)),
        child: ListView(padding: const EdgeInsets.symmetric(horizontal: 22), children: [
          // ---- trip ----
          if (isDest)
            Box(
                child: Row(children: [
              const Icon(Icons.place_outlined, color: C.sage),
              const SizedBox(width: 10),
              Expanded(child: Text(widget.place!.name, style: body(16, c: C.forest, w: FontWeight.w800))),
            ]))
          else if (isCustom) ...[
            AppField(tripName, 'Trip name (e.g. Family trip to Murree)', Icons.luggage_outlined, error: err['tripName'], action: TextInputAction.next, onChanged: (_) => _clear('tripName')),
            const SizedBox(height: 14),
            AppField(place, 'Place / destination', Icons.place_outlined, error: err['place'], action: TextInputAction.next, onChanged: (_) => _clear('place')),
          ] else
            AppField(place, 'Place / destination', Icons.place_outlined, error: err['place'], action: TextInputAction.next, onChanged: (_) => _clear('place')),

          // ---- type ----
          _label('Type'),
          ChipRow(kinds, kind, (v) => setState(() {
                kind = v;
                err.remove('title');
                err.remove('dates');
              })),

          // ---- hotel list (listed trips only) or booking name ----
          if (isDest && kind == 'Hotel' && _hotelsLoading)
            const Padding(
              padding: EdgeInsets.only(top: 18),
              child: Center(child: CircularProgressIndicator()),
            ),

          if (showHotelList) ...[
            _label('Hotel'),
            ChipRow([...listedHotels, other], hotel, (v) => setState(() {
                  hotel = v;
                  err.remove('title');
                })),
            if (hotel == other) ...[
              const SizedBox(height: 14),
              AppField(title, 'Hotel name', Icons.hotel_outlined, error: err['title'], action: TextInputAction.next, onChanged: (_) => _clear('title')),
            ],
          ] else ...[
            const SizedBox(height: 18),
            AppField(title, _nameHint, Icons.confirmation_number_outlined, error: err['title'], action: TextInputAction.next, onChanged: (_) => _clear('title')),
          ],

          // ---- details ----
          _label('Dates'),
          DateTile(isHotel ? 'Check-in date' : 'Start date', start, () => _pick(true)),
          const SizedBox(height: 10),
          DateTile(isHotel ? 'Check-out date' : 'End date (optional)', end, () => _pick(false), empty: 'Not set'),
          if (end != null && !isHotel) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => end = null), child: const Text('Clear end date'))),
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
