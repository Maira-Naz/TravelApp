import 'package:flutter/material.dart';
import '../../core/core.dart';
import 'alert_widgets.dart';
import 'alerts_service.dart';

// ---------------- SAFETY ALERTS (real Open-Meteo forecast; AI model can be added later) ----------------
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return SubPage('Safety alerts',
        bottom: SizedBox(
            width: double.infinity,
            child: Btn('Emergency contacts', () => showModalBottomSheet(
                context: context,
                builder: (_) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      for (final c in [['Rescue', '1122'], ['Police', '15'], ['Tourist helpline', '1422']])
                        ListTile(
                            leading: const Icon(Icons.call, color: C.rust),
                            title: Text(c[0]), trailing: Text(c[1], style: const TextStyle(fontWeight: FontWeight.w800))),
                    ]))),
                bg: C.rust, fg: Colors.white)),
        child: ListenableBuilder(
          listenable: Listenable.merge([AlertService.alerts, AlertService.unchecked]),
          builder: (_, __) {
            final alerts = AlertService.alerts.value;
            final unchecked = AlertService.unchecked.value;
            return RefreshIndicator(
              onRefresh: AlertService.checkAllTrips,
              child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  children: [
                    if (alerts.isEmpty)
                      Box(child: Text('No weather alerts for your trips right now.', style: body(16))),
                    for (final a in alerts) AlertCard(a),
                    if (unchecked.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text('Not checked yet', style: head(22)),
                      const SizedBox(height: 10),
                      for (final u in unchecked)
                        Padding(padding: const EdgeInsets.only(bottom: 10), child: Box(child: Text(u, style: body(15)))),
                    ],
                    const SizedBox(height: 12),
                    Text('What to do', style: head(22)),
                    const SizedBox(height: 10),
                    Box(
                        child: Text('Avoid steep roads during rain, keep your phone charged and share your route with someone you trust.',
                            style: body(16))),
                    const SizedBox(height: 16),
                  ]),
            );
          },
        ));
  }
}
