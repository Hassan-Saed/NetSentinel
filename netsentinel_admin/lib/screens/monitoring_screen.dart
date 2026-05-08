import 'package:flutter/material.dart';

class MonitoringScreen
    extends StatelessWidget {

  const MonitoringScreen({super.key});

  @override
  Widget build(BuildContext context) {

    return Container(

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(

        color: const Color(0xFF1E293B),

        borderRadius:
            BorderRadius.circular(20),
      ),

      child: ListView(

        children: const [

          Text(

            'Live Monitoring Logs',

            style: TextStyle(

              fontSize: 28,

              fontWeight:
                  FontWeight.bold,
            ),
          ),

          SizedBox(height: 20),

          Text(
              '[INFO] Ahmed connected'),

          SizedBox(height: 10),

          Text(
              '[CHAT] Mona: Hello'),

          SizedBox(height: 10),

          Text(
              '[ALERT] Unknown device detected'),

          SizedBox(height: 10),

          Text(
              '[INFO] Server Running'),
        ],
      ),
    );
  }
}