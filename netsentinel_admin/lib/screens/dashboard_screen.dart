import 'package:flutter/material.dart';
import '../widgets/dashboard_card.dart';
class DashboardScreen
    extends StatelessWidget {

  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {

   return Row(

  children: [

    DashboardCard(

      title: 'Online Users',

      value: '2',

      icon: Icons.people,

      color: Colors.green,
    ),

    const SizedBox(width: 20),

    DashboardCard(

      title: 'Server Status',

      value: 'Running',

      icon: Icons.wifi,

      color: Colors.blue,
    ),

    const SizedBox(width: 20),

    DashboardCard(

      title: 'Alerts',

      value: '1',

      icon: Icons.warning,

      color: Colors.orange,
    ),
  ],
);
  }

  Widget buildCard(

      String title,
      String value) {

    return Container(

      width: 220,

      height: 120,

      padding:
          const EdgeInsets.all(20),

      decoration: BoxDecoration(

        color:
            const Color(0xFF1E293B),

        borderRadius:
            BorderRadius.circular(20),
      ),

      child: Column(

        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          Text(title),

          const Spacer(),

          Text(

            value,

            style: const TextStyle(

              fontSize: 26,

              fontWeight:
                  FontWeight.bold,
            ),
          )
        ],
      ),
    );
  }
}