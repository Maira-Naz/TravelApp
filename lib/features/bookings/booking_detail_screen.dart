import 'package:flutter/material.dart';
import '../../core/core.dart';
import '../../core/models.dart';
import '../trips/trip_store.dart';
import '../trips/trip_detail_screen.dart';
import 'add_booking_screen.dart';

/// Full details of a tracked booking (opened from the Bookings tab).
class BookingDetailScreen extends StatelessWidget {
  final String bookingId;
  const BookingDetailScreen({super.key, required this.bookingId});

  Widget _row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 110, child: Text(k, style: body(14))),
        Expanded(child: Text(v, style: body(15, c: C.forest, w: FontWeight.w700))),
      ]));

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: TripStore.i,
        builder: (_, __) {
          final b = TripStore.i.bookingById(bookingId);
          if (b == null) return const SubPage('Booking', child: EmptyState(Icons.confirmation_number_outlined, 'Booking not found', 'It may have been removed.'));
          final trip = TripStore.i.tripById(b.tripId);
          final dates = b.end == null ? fmtDate(b.start, year: true) : rangeText(b.start, b.end!);
          return SubPage('Booking details',
              sub: b.reference.isEmpty ? b.kind : 'Ref ${b.reference}',
              bottom: Row(children: [
                Expanded(child: Btn('Edit details', () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddBookingScreen(booking: b))), icon: Icons.edit_outlined)),
                if (trip != null) ...[
                  const SizedBox(width: 10),
                  Expanded(child: Btn('View trip', () => Navigator.push(context, MaterialPageRoute(builder: (_) => TripDetailScreen(tripId: trip.id))), outlined: true)),
                ],
              ]),
              child: ListView(padding: const EdgeInsets.symmetric(horizontal: 22), children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF3F6355), C.forest])),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: Text(b.title, style: head(26, c: C.cream))),
                      const SizedBox(width: 8),
                      statusTag(b.timeline),
                    ]),
                    const SizedBox(height: 6),
                    Text('${b.kind}  ·  ${b.place}', style: body(15, c: C.cream, w: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(dates, style: body(13, c: const Color(0xFFD5DDD6))),
                  ]),
                ),
                const SizedBox(height: 18),
                Text('Booking', style: head(20)),
                const SizedBox(height: 8),
                Box(
                    child: Column(children: [
                  _row('Type', b.kind),
                  _row('Place', b.place),
                  _row('Dates', dates),
                  _row('Confirmation', b.reference.isEmpty ? '-' : b.reference),
                  _row('Cost', b.amount > 0 ? money(b.amount) : '-'),
                  _row('Added on', '${fmtWeekday(b.createdAt)}, ${fmtDate(b.createdAt, year: true)}'),
                  _row('Added from', b.fromDestination ? 'Marked as booked on a destination' : 'Added by me'),
                ])),
                const SizedBox(height: 18),
                Text('Notes', style: head(20)),
                const SizedBox(height: 8),
                Box(child: SizedBox(width: double.infinity, child: Text(b.notes.isEmpty ? 'No notes.' : b.notes, style: body(15, c: b.notes.isEmpty ? C.muted : C.forest)))),
                const SizedBox(height: 16),
              ]));
        },
      );
}
