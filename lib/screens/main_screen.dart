import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'home_screen.dart';
import 'video_download_screen.dart';
import 'electric_bill_screen.dart';
import 'water_bill_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    const VideoDownloadScreen(),
    const ElectricBillScreen(),
    const WaterBillScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() => _currentIndex = index);
          },
          height: 70,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          indicatorColor: Colors.indigo.withOpacity(0.2),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_rounded),
              selectedIcon: Icon(Icons.home, color: Colors.indigo),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.download_rounded),
              selectedIcon: Icon(Icons.download, color: Colors.indigo),
              label: 'Download',
            ),
            NavigationDestination(
              icon: Icon(Icons.electric_bolt_rounded),
              selectedIcon: Icon(Icons.electric_bolt, color: Colors.indigo),
              label: 'Electric',
            ),
            NavigationDestination(
              icon: Icon(Icons.water_drop_rounded),
              selectedIcon: Icon(Icons.water_drop, color: Colors.indigo),
              label: 'Water',
            ),
          ],
        ),
      ),
    );
  }
}