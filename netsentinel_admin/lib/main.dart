import 'package:flutter/material.dart';
import 'widgets/sidebar_widget.dart'; //sidebar widget
// Screens
import 'screens/dashboard_screen.dart';
import 'screens/clients_screen.dart';
import 'screens/monitoring_screen.dart';
import 'screens/logs_screen.dart';
import 'screens/settings_screen.dart';

void main() {
  runApp(const NetSentinelApp());
}

class NetSentinelApp extends StatelessWidget {
  const NetSentinelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      title: 'NetSentinel',

      theme: ThemeData.dark(),

      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Current Selected Page
  int selectedIndex = 0;

  // Screen Titles
  final List<String> pageTitles = [
    'Dashboard',

    'Clients Management',

    'Live Monitoring',

    'Analytics & Logs',

    'Settings',
  ];

  // Screens List
  final List<Widget> screens = [
    const DashboardScreen(),

    const ClientsScreen(),

    const MonitoringScreen(),

    const LogsScreen(),

    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),

      body: Row(
        children: [
          SidebarWidget(
            selectedIndex: selectedIndex,

            onItemSelected: (index) {
              setState(() {
                selectedIndex = index;
              });
            },
          ),

          // Main Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  // Dynamic Title
                  Text(
                    pageTitles[selectedIndex],

                    style: const TextStyle(
                      fontSize: 32,

                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Dynamic Screen
                  Expanded(child: screens[selectedIndex]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Sidebar Widget
}
