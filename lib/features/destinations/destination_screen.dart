import 'package:flutter/material.dart';
import '../../core/core.dart';
import '../../core/models.dart';
import '../../core/app_state.dart';
import '../bookings/add_booking_screen.dart';
import '../trips/trip_store.dart';
import 'place_info.dart';

// ---------------- DESTINATION DETAIL (About / Hotels / Food / Spots / Reviews) ----------------
// Tracker app: everything here is information. Nothing is booked or paid in the app.
// "Mark as booked" opens the same form as Bookings > Add booking, pre-filled.
class DestinationScreen extends StatefulWidget {
  final Place place;
  const DestinationScreen(this.place, {super.key});
  @override
  State<DestinationScreen> createState() => _DestinationScreenState();
}

class _DestinationScreenState extends State<DestinationScreen> {
  int tab = 0;
  bool get fav => AppState.saved.value.contains(widget.place.name);
  static const tabs = ['About', 'Hotels', 'Food', 'Spots' ];
  late final PlaceInfo info = PlaceInfo.of(widget.place.name);

  void _markBooked() => Navigator.push(context, MaterialPageRoute(builder: (_) => AddBookingScreen(place: widget.place)));

  /// Add a famous spot to the current trip's places-to-visit list.
  void _addSpot(String name) {
    final t = TripStore.i.active;
    final msg = ScaffoldMessenger.of(context)..clearSnackBars();
    if (t == null) {
      msg.showSnackBar(const SnackBar(content: Text('Add a trip first, then you can save spots to it.')));
      return;
    }
    if (TripStore.i.placesFor(t.id).any((x) => x.name == name)) {
      msg.showSnackBar(SnackBar(content: Text('"$name" is already in ${t.name}.')));
      return;
    }
    TripStore.i.addPlace(TripPlace(id: newId(), tripId: t.id, name: name));
    msg.showSnackBar(SnackBar(content: Text('Added "$name" to ${t.name}.')));
  }

  Widget _empty(String what) => Box(child: Text('No $what added for ${widget.place.name} yet.', style: body(15)));

  Widget _stars(String rating) => Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.star, color: C.sky, size: 16),
        const SizedBox(width: 4),
        Text(rating, style: body(14, c: C.forest, w: FontWeight.w800)),
      ]);

  Widget _tabBody() {
    switch (tab) {
      case 0:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            for (final s in [['Best time', info.bestTime], ['Suggested stay', info.stay], ['Altitude', info.altitude]])
              Expanded(
                  child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Box(
                    radius: 18, padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s[0], style: body(12)),
                      const SizedBox(height: 4),
                      Text(s[1], style: body(15, c: C.forest, w: FontWeight.w800)),
                    ])),
              )),
          ]),
          const SizedBox(height: 18),
          Text('About', style: head(22)),
          const SizedBox(height: 6),
          Text(widget.place.about.isEmpty ? 'No description yet.' : widget.place.about, style: body(16)),
          if (info.spots.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Highlights', style: head(22)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final sp in info.spots.take(4)) Tag(sp[0], const Color(0xFFE3EEE7), C.forest),
            ]),
          ],
        ]);
      case 1:
        return Column(children: [
          if (info.hotels.isEmpty) _empty('hotels'),
          for (var i = 0; i < info.hotels.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Box(
                  child: Column(children: [
                Row(children: [
                  PlaceThumb(thumbs[i % 4]),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(info.hotels[i][0], style: body(16, c: C.forest, w: FontWeight.w800)),
                    Text(info.hotels[i][1], style: body(13)),
                    const SizedBox(height: 2),
                    _stars(info.hotels[i][2]),
                  ])),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(info.hotels[i][3], style: body(14, c: C.forest, w: FontWeight.w800)),
                    Text('approx. per night', style: body(11)),
                  ]),
                ]),
              ])),
            ),
        ]);
      case 2:
        return Column(children: [
          if (info.restaurants.isEmpty) _empty('restaurants'),
          for (var i = 0; i < info.restaurants.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Box(
                  child: Row(children: [
                PlaceThumb(thumbs[(i + 2) % 4]),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(info.restaurants[i][0], style: body(16, c: C.forest, w: FontWeight.w800)),
                  Text(info.restaurants[i][1], style: body(13)),
                  const SizedBox(height: 2),
                  _stars(info.restaurants[i][2]),
                ])),
                Text(info.restaurants[i][3], style: body(14, c: C.forest, w: FontWeight.w800)),
              ])),
            ),
        ]);
      default:
        return Column(children: [
          if (info.spots.isEmpty) _empty('famous spots'),
          for (var i = 0; i < info.spots.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Box(
                  child: Row(children: [
                PlaceThumb(thumbs[i % 4]),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(info.spots[i][0], style: body(16, c: C.forest, w: FontWeight.w800)),
                  Text(info.spots[i][1], style: body(13)),
                ])),
                OutlinedButton(
                    onPressed: () => _addSpot(info.spots[i][0]),
                    style: OutlinedButton.styleFrom(foregroundColor: C.forest, side: const BorderSide(color: C.forest, width: 1.5), shape: const StadiumBorder()),
                    child: const Text('Add')),
              ])),
            ),
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.place;
    return Scaffold(
      backgroundColor: C.cream,
      body: Column(children: [
        Container(
          height: 250,
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: p.colors)),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                CircleAvatar(radius: 24, backgroundColor: C.cream,
                    child: IconButton(icon: const Icon(Icons.chevron_left, color: C.forest),
                        onPressed: () => Navigator.pop(context))),
                CircleAvatar(radius: 24, backgroundColor: C.cream,
                    child: IconButton(
                        icon: Icon(fav ? Icons.favorite : Icons.favorite_border, color: C.forest),
                        onPressed: () => setState(() => AppState.toggleSaved(widget.place.name)))),
              ]),
            ),
          ),
        ),
        Expanded(
          child: Transform.translate(
            offset: const Offset(0, -30),
            child: Container(
              decoration: const BoxDecoration(
                  color: C.cream,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(34))),
              child: ListView(padding: const EdgeInsets.fromLTRB(22, 24, 22, 20), children: [
                Row(children: [
                  Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.name, style: head(32)),
                    Text(p.region, style: body(15)),
                  ])),
                  Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                      child: Row(children: [
                        const Icon(Icons.star, color: C.sky, size: 18),
                        const SizedBox(width: 6),
                        Text('${p.rating}', style: body(16, c: C.forest, w: FontWeight.w800)),
                      ])),
                ]),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                      color: Colors.white, borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: C.line)),
                  child: Row(children: [
                    for (var i = 0; i < tabs.length; i++)
                      Expanded(
                          child: Tap(
                        radius: 26,
                        onTap: () => setState(() => tab = i),
                        child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            decoration: BoxDecoration(
                                color: tab == i ? C.forest : Colors.transparent,
                                borderRadius: BorderRadius.circular(26)),
                            child: Center(
                                child: Text(tabs[i],
                                    style: body(13, c: tab == i ? C.cream : C.muted,
                                        w: tab == i ? FontWeight.w800 : FontWeight.w400)))),
                      )),
                  ]),
                ),
                const SizedBox(height: 16),
                _tabBody(),
              ]),
            ),
          ),
        ),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          child: SizedBox(width: double.infinity, child: Btn('Mark as booked', _markBooked, icon: Icons.check_circle_outline)),
        ),
      ]),
    );
  }
}
