import 'package:flutter/material.dart';
import '../../core/core.dart';
import '../../core/models.dart';
import '../trips/trip_store.dart';
import 'add_booking_screen.dart';
import 'booking_detail_screen.dart';

IconData kindIcon(String k) {
  switch (k) {
    case 'Hotel':
      return Icons.hotel_outlined;
    case 'Flight':
      return Icons.flight_outlined;
    case 'Bus':
      return Icons.directions_bus_outlined;
    case 'Train':
      return Icons.train_outlined;
    case 'Car rental':
      return Icons.directions_car_outlined;
    case 'Tour':
      return Icons.tour_outlined;
    default:
      return Icons.bookmark_border;
  }
}

// Bookings tab (also used by Profile > My bookings). Tracking only: no buying or paying here.
class Bookings extends StatelessWidget {
  const Bookings({super.key});

  /// One card for every tracked booking. Tap opens its details; Edit / Delete stay on the card.
  Widget _card(BuildContext context, Booking b) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Box(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BookingDetailScreen(bookingId: b.id))),
            child: Column(children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(color: const Color(0xFFE3EEE7), borderRadius: BorderRadius.circular(16)),
                    child: Icon(kindIcon(b.kind), color: C.forest)),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(b.title, style: body(17, c: C.forest, w: FontWeight.w800)),
                  Text('${b.kind}  ·  ${b.place}', style: body(13)),
                  Text(b.end == null ? fmtDate(b.start, year: true) : rangeText(b.start, b.end!), style: body(13)),
                  if (b.amount > 0 || b.reference.isNotEmpty)
                    Text([if (b.amount > 0) money(b.amount), if (b.reference.isNotEmpty) 'Ref ${b.reference}'].join('  ·  '), style: body(13, c: C.forest, w: FontWeight.w700)),
                ])),
                statusTag(b.timeline),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                const Icon(Icons.chevron_right, color: C.muted, size: 20),
                Text('Tap for details', style: body(12)),
                const Spacer(),
                EditDelete(
                    onEdit: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddBookingScreen(booking: b))),
                    onDelete: () async {
                      if (await confirmDelete(context, b.title)) {
                        TripStore.i.removeBooking(b);
                        if (context.mounted) showUndoSnack(context, 'Deleted "${b.title}"', () => TripStore.i.addBooking(b));
                      }
                    }),
              ]),
            ])),
      );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: TripStore.i,
        builder: (_, __) {
          final all = [...TripStore.i.bookings]..sort((a, b) => a.start.compareTo(b.start));
          return Scaffold(
            backgroundColor: C.cream,
            floatingActionButton: FloatingActionButton.extended(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChooseTripForBookingScreen())),
                backgroundColor: C.forest, foregroundColor: C.cream,
                icon: const Icon(Icons.add), label: const Text('Add booking', style: TextStyle(fontWeight: FontWeight.w800))),
            body: SafeArea(
              child: ListView(padding: const EdgeInsets.fromLTRB(22, 22, 22, 100), children: [
                Row(children: [
                  BackDot(onTap: () => TabNav.index.value = 0),
                  const SizedBox(width: 14),
                  Text('My bookings', style: head(30)),
                ]),
                const SizedBox(height: 8),
                Text('Keep track of hotels, flights, buses and tours you booked elsewhere. Nothing is booked or paid in this app.', style: body(13)),
                const SizedBox(height: 14),
                if (all.isEmpty)
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text('No bookings yet. Tap Add booking, or open a destination and tap Mark as booked.', style: body(14))),
                for (final b in all) _card(context, b),
              ]),
            ),
          );
        },
      );
}
