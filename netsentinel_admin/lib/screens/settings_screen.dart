import 'package:flutter/material.dart';

class SettingsScreen
    extends StatelessWidget {

  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {

    return Container(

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

          const Text(

            'Settings',

            style: TextStyle(

              fontSize: 28,

              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(height: 30),

          const Text(
              'Server Port'),

          const SizedBox(height: 10),

          TextField(

            decoration:
                InputDecoration(

              filled: true,

              fillColor:
                  Colors.black26,

              border:
                  OutlineInputBorder(

                borderRadius:
                    BorderRadius.circular(
                        12),
              ),

              hintText: '20197',
            ),
          ),

          const SizedBox(height: 20),

          ElevatedButton(

            onPressed: () {

              // Save Settings
            },

            child:
                const Text(
                    'Save Settings'),
          )
        ],
      ),
    );
  }
}