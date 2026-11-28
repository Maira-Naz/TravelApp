import 'package:flutter/material.dart';
import '../../core/core.dart';
import 'home_screen.dart';
import '../trips/trips_screen.dart';
import '../bookings/bookings_screen.dart';
import '../profile/profile_screen.dart';

// ---------------- SHELL (bottom nav) ----------------
class Shell extends StatelessWidget {
  const Shell({super.key});
  static const tabs = [Home(), TripsScreen(), Bookings(), Profile()];
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: TabNav.index,
        builder: (_, i, __) => Scaffold(
          body: IndexedStack(index: i, children: tabs),
          bottomNavigationBar: NavigationBar(
            backgroundColor: Colors.white,
            indicatorColor: const Color(0x336E927F),
            selectedIndex: i,
            onDestinationSelected: (v) => TabNav.index.value = v,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: C.forest), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map, color: C.forest), label: 'Trips'),
              NavigationDestination(icon: Icon(Icons.confirmation_number_outlined), selectedIcon: Icon(Icons.confirmation_number_outlined, color: C.forest), label: 'Bookings'),
              NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: C.forest), label: 'Profile'),
            ],
          ),
        ),
      );
}
