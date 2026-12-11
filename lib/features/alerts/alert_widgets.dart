import 'package:flutter/material.dart';
import '../../core/core.dart';
import 'alerts_service.dart';

/// Ek alert ka card (red / orange / green).
class AlertCard extends StatelessWidget {
  final TripAlert alert;
  final VoidCallback? onTap;
  const AlertCard(this.alert, {super.key, this.onTap});
  @override
  Widget build(BuildContext context) {
    final green = alert.level == 'green';
    final red = alert.level == 'red';
    final fg = green ? const Color(0xFF2A6B3C) : (red ? const Color(0xFF8E2A18) : const Color(0xFF6B5410));
    final bg = green ? const Color(0xFFD9EBDD) : (red ? const Color(0xFFFBE3D7) : const Color(0xFFF3E8BF));
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Box(
        color: bg,
        border: fg,
        onTap: onTap,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(green ? Icons.check_circle_outline : Icons.warning_amber_rounded, color: fg, size: 30),
          const SizedBox(width: 12),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(alert.title, style: body(16, c: fg, w: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(alert.message, style: body(14, c: fg)),
            const SizedBox(height: 6),
            Text('Weather data by Open-Meteo.com (CC BY 4.0)', style: body(11, c: fg)),
          ])),
        ]),
      ),
    );
  }
}
