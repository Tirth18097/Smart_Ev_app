import 'package:flutter/material.dart';
import '../home/home_screen.dart';
import '../map/map_screen.dart';
import '../battery/battery_screen.dart';
import '../route/route_screen.dart';
import '../profile/profile_screen.dart';
import '../../utils/constants.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _idx = 0;

  final _screens = const [
    HomeScreen(), MapScreen(), RouteScreen(), BatteryScreen(), ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: _idx, children: _screens),
    bottomNavigationBar: Container(
      decoration: BoxDecoration(
        color: kSurface,
        border: const Border(top: BorderSide(color: kBorder)),
        boxShadow: [BoxShadow(color: kPrimary.withOpacity(0.05), blurRadius: 20)],
      ),
      child: BottomNavigationBar(
        currentIndex: _idx,
        onTap: (i) => setState(() => _idx = i),
        backgroundColor: Colors.transparent, elevation: 0,
        selectedItemColor: kPrimary, unselectedItemColor: kTextSecondary,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 10),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined),      activeIcon: Icon(Icons.home),           label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.map_outlined),        activeIcon: Icon(Icons.map),             label: 'Map'),
          BottomNavigationBarItem(icon: Icon(Icons.alt_route),           activeIcon: Icon(Icons.alt_route),       label: 'Route'),
          BottomNavigationBarItem(icon: Icon(Icons.battery_charging_full_outlined), activeIcon: Icon(Icons.battery_charging_full), label: 'Battery'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline),      activeIcon: Icon(Icons.person),          label: 'Profile'),
        ],
      ),
    ),
  );
}
