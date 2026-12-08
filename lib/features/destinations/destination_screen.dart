import 'package:flutter/material.dart';
import '../../core/core.dart';
import '../../core/models.dart';
import '../../core/app_state.dart';
import '../bookings/add_booking_screen.dart';
import '../trips/trip_store.dart';
import 'place_service.dart';

class DestinationScreen extends StatefulWidget {
  final Place place;
  const DestinationScreen(this.place, {super.key});
  @override
  State<DestinationScreen> createState() => _DestinationScreenState();
}

class _DestinationScreenState extends State<DestinationScreen> {
  int tab = 0;
  bool showBestMonths = false; // dropdown state for Best Time card
  bool get fav => AppState.saved.value.contains(widget.place.name);
  static const tabs = ['About', 'Hotels', 'Food', 'Spots', 'Reviews'];

  // Standard sizes: 14 heading, 12 name, 10 desc, 9 sub-desc
  TextStyle h14() => body(14, c: C.forest, w: FontWeight.w800);
  TextStyle n12() => body(12, c: C.forest, w: FontWeight.w800);
  TextStyle d10() => body(10, c: C.muted);
  TextStyle s9() => body(9, c: C.sage);

  void _markBooked() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => AddBookingScreen(place: widget.place)));

  void _addSpot(String name) {
    final t = TripStore.i.active;
    final msg = ScaffoldMessenger.of(context)..clearSnackBars();
    if (t == null) {
      msg.showSnackBar(const SnackBar(
          content: Text('Add a trip first, then you can save spots to it.')));
      return;
    }
    if (TripStore.i.placesFor(t.id).any((x) => x.name == name)) {
      msg.showSnackBar(SnackBar(content: Text('"$name" is already in ${t.name}.')));
      return;
    }
    TripStore.i.addPlace(TripPlace(id: newId(), tripId: t.id, name: name));
    msg.showSnackBar(SnackBar(content: Text('Added "$name" to ${t.name}.')));
  }

  Widget _empty(String what) => Box(
      child: Text('No $what added for ${widget.place.name} yet.', style: d10()));

  Widget _stars(String rating) => Row(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.star, color: C.sky, size: 11),
    const SizedBox(width: 3),
    Text(rating, style: body(10, c: C.forest, w: FontWeight.w800)),
  ]);

  Widget _tabBody() {
    final p = widget.place;
    switch (tab) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (p.category.isNotEmpty)
              Tag(p.category, const Color(0xFFE3EEE7), C.forest),
            const SizedBox(height: 12),
            // 3 EQUAL CARDS - same height when Best Months is closed
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. BEST TIME - with dropdown inside, no separate section below
                Expanded(
                  child: Box(
                    radius: 16,
                    padding: const EdgeInsets.all(10),
                    onTap: () => setState(() => showBestMonths = !showBestMonths),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text('Best time', style: s9())),
                            Icon(
                              showBestMonths
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              size: 14,
                              color: C.sage,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          p.bestMonths.isEmpty
                              ? '-'
                              : '${p.bestMonths.first} - ${p.bestMonths.last}',
                          style: n12(),
                        ),
                        Text('Tap to view months', style: s9()),
                        // Dropdown - only when clicked
                        if (showBestMonths) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              for (final m in p.bestMonths)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE3EEE7),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(m, style: s9()),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // 2. SUGGESTED STAY
                Expanded(
                  child: Box(
                    radius: 16,
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Suggested stay', style: s9()),
                        const SizedBox(height: 3),
                        Text(
                          p.suggestedStay.isEmpty ? '-' : p.suggestedStay,
                          style: n12(),
                        ),
                        // Spacer to keep height aligned with Best Time card when closed
                        Text('', style: s9()),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // 3. ALTITUDE
                Expanded(
                  child: Box(
                    radius: 16,
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Altitude', style: s9()),
                        const SizedBox(height: 3),
                        Text(p.altitude, style: n12()),
                        Text('', style: s9()),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            // REMOVED: separate Best Months section below - now inside Best Time card
            const SizedBox(height: 14),
            Text('About', style: h14()),
            const SizedBox(height: 4),
            Text(p.about.isEmpty ? 'No description yet.' : p.about,
                style: d10()),
            if (p.vehicleRequired.isNotEmpty) ...[
              const SizedBox(height: 10),
              Box(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(children: [
                  const Icon(Icons.directions_car_outlined,
                      color: C.sage, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Vehicle', style: s9()),
                        Text(p.vehicleRequired, style: n12()),
                      ],
                    ),
                  ),
                ]),
              ),
            ],
            if (p.nearestAirport.isNotEmpty) ...[
              const SizedBox(height: 8),
              Box(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(children: [
                  const Icon(Icons.flight_outlined, color: C.sage, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Nearest airport', style: s9()),
                        Text(p.nearestAirport, style: n12()),
                      ],
                    ),
                  ),
                ]),
              ),
            ],
            if (p.highlights.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Highlights', style: h14()),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final h in p.highlights)
                    Tag(h, const Color(0xFFE3EEE7), C.forest)
                ],
              ),
            ],
          ],
        );

      case 1:
      // HOTELS - 12 name, 10 area, 9 type/price
        return Column(
          children: [
            if (p.hotels.isEmpty) _empty('hotels'),
            for (final h in p.hotels)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      PlaceThumb(p.colors, size: 44),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(h.name, style: n12()),
                            if (h.area.isNotEmpty) Text(h.area, style: d10()),
                            if (h.type.isNotEmpty) Text(h.type, style: s9()),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (h.rating > 0) _stars('${h.rating}'),
                          if (h.priceLabel.isNotEmpty)
                            Text(h.priceLabel,
                                style: body(10, c: C.forest, w: FontWeight.w800)),
                          Text('per night', style: s9()),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );

      case 2:
      // FOOD - 12 name, 10 area, 9 specialty - SMALLER
        return Column(
          children: [
            if (p.restaurants.isEmpty) _empty('restaurants'),
            for (final r in p.restaurants)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      PlaceThumb(p.colors, size: 44),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.name, style: n12()),
                            if (r.area.isNotEmpty) Text(r.area, style: d10()),
                            if (r.specialty.isNotEmpty)
                              Text(r.specialty, style: s9()),
                            const SizedBox(height: 2),
                            if (r.rating > 0) _stars('${r.rating}'),
                          ],
                        ),
                      ),
                      if (r.priceLabel.isNotEmpty)
                        Text(r.priceLabel,
                            style: body(10, c: C.forest, w: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
          ],
        );

      case 3:
      // SPOTS - 12 name, 10 details, 9 tags
        return Column(
          children: [
            if (p.spots.isEmpty) _empty('famous spots'),
            for (final sp in p.spots)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      PlaceThumb(p.colors, size: 44),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(sp.name, style: n12()),
                            if (sp.details.isNotEmpty)
                              Text(sp.details, style: d10()),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 4,
                              children: [
                                if (sp.duration.isNotEmpty)
                                  Tag('⏱ ${sp.duration}',
                                      const Color(0xFFE3EEE7), C.forest),
                                if (sp.difficulty.isNotEmpty)
                                  Tag(sp.difficulty, Colors.white, C.forest),
                              ],
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () => _addSpot(sp.name),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: C.forest,
                          side: const BorderSide(color: C.forest, width: 1.2),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          minimumSize: const Size(0, 28),
                          textStyle: body(10, w: FontWeight.w700),
                        ),
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );

      default:
      // REVIEWS - 12 author, 10 comment, 9 source/date
        return Column(
          children: [
            if (p.reviews.isEmpty) _empty('tourist reviews'),
            for (final r in p.reviews)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: C.forest,
                            child: Text(r.initial,
                                style: body(10, c: C.cream, w: FontWeight.w800)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.author, style: n12()),
                                Text('${r.source} • ${r.date}', style: s9()),
                              ],
                            ),
                          ),
                          _stars('${r.rating}'),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(r.comment, style: d10()),
                    ],
                  ),
                ),
              ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.place;
    return Scaffold(
      backgroundColor: C.cream,
      body: Column(
        children: [
          Container(
            height: 220, // was 250 - a bit smaller, header feels less heavy
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: p.colors,
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: C.cream,
                      child: IconButton(
                        icon: const Icon(Icons.chevron_left, color: C.forest, size: 22),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: C.cream,
                      child: IconButton(
                        icon: Icon(
                            fav ? Icons.favorite : Icons.favorite_border,
                            color: C.forest, size: 20),
                        onPressed: () => setState(
                                () => AppState.toggleSaved(widget.place.name)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -24),
              child: Container(
                decoration: const BoxDecoration(
                  color: C.cream,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.name, style: head(22)), // was 32 - now compact
                              Text(p.region, style: body(12)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.star, color: C.sky, size: 14),
                              const SizedBox(width: 4),
                              Text('${p.rating}',
                                  style: body(12, c: C.forest, w: FontWeight.w800)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: C.line),
                      ),
                      child: Row(
                        children: [
                          for (var i = 0; i < tabs.length; i++)
                            Expanded(
                              child: Tap(
                                radius: 22,
                                onTap: () => setState(() => tab = i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: tab == i ? C.forest : Colors.transparent,
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                  child: Center(
                                    child: Text(
                                      tabs[i],
                                      style: body(11,
                                          c: tab == i ? C.cream : C.muted,
                                          w: tab == i
                                              ? FontWeight.w800
                                              : FontWeight.w400),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _tabBody(),
                  ],
                ),
              ),
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: SizedBox(
              width: double.infinity,
              child: Btn('Mark as booked', _markBooked,
                  icon: Icons.check_circle_outline),
            ),
          ),
        ],
      ),
    );
  }
}