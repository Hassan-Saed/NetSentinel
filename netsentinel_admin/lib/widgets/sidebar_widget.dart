import 'package:flutter/material.dart';

// Reusable Sidebar Widget
class SidebarWidget extends StatelessWidget {
  // Current Selected Page
  final int selectedIndex;

  // Change Page Callback
  final Function(int) onItemSelected;

  const SidebarWidget({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      color: const Color(0xFF111827),

      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 40),

                  // App Logo + Name
                  Column(
                    children: [
                      Image.asset(
                        'assets/logo.png',
                        width: 120,
                        height: 120,
                        fit: BoxFit.contain,
                      ),

                      const SizedBox(height: 10),

                      // App Name
                      const Text(
                        'NetSentinel',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 50),

                  // Navigation Buttons
                  buildSidebarItem(
                    0,
                    Icons.dashboard,
                    'Dashboard',
                  ),

                  buildSidebarItem(
                    1,
                    Icons.people,
                    'Clients',
                  ),

                  buildSidebarItem(
                    2,
                    Icons.monitor,
                    'Monitoring',
                  ),

                  buildSidebarItem(
                    3,
                    Icons.analytics,
                    'Logs',
                  ),

                  buildSidebarItem(
                    4,
                    Icons.settings,
                    'Settings',
                  ),
                ],
              ),
            ),
          ),

          // Server Status
          Padding(
            padding: const EdgeInsets.all(20),
            child: Container(
              padding: const EdgeInsets.all(15),

              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(15),
              ),

              child: const Row(
                children: [
                  CircleAvatar(
                    radius: 6,
                    backgroundColor: Colors.green,
                  ),

                  SizedBox(width: 10),

                  Text(
                    'Server Online',
                    style: TextStyle(
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Sidebar Navigation Item
  Widget buildSidebarItem(
    int index,
    IconData icon,
    String title,
  ) {
    bool isSelected = selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),

      child: InkWell(
        borderRadius: BorderRadius.circular(15),

        onTap: () {
          // Change Current Screen
          onItemSelected(index);
        },

        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 15,
          ),

          decoration: BoxDecoration(
            color: isSelected
                ? Colors.deepPurple
                : Colors.transparent,

            borderRadius: BorderRadius.circular(15),
          ),

          child: Row(
            children: [
              // Navigation Icon
              Icon(
                icon,
                color: isSelected
                    ? Colors.white
                    : Colors.white70,
              ),

              const SizedBox(width: 15),

              // Navigation Title
              Text(
                title,

                style: TextStyle(
                  fontSize: 16,
                  color: isSelected
                      ? Colors.white
                      : Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}