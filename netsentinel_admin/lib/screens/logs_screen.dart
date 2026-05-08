import 'package:flutter/material.dart';

class LogsScreen
    extends StatelessWidget {

  const LogsScreen({super.key});

  @override
  Widget build(BuildContext context) {

    return Column(

      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [

        const Text(

          'Analytics & Logs',

          style: TextStyle(

            fontSize: 28,

            fontWeight:
                FontWeight.bold,
          ),
        ),

        const SizedBox(height: 30),

        Row(

          children: [

            buildAnalyticsCard(
                'Messages',
                '150'),

            const SizedBox(width: 20),

            buildAnalyticsCard(
                'Connections',
                '12'),

            const SizedBox(width: 20),

            buildAnalyticsCard(
                'Alerts',
                '3'),
          ],
        )
      ],
    );
  }

  Widget buildAnalyticsCard(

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