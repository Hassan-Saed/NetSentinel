import 'package:flutter/material.dart';

// Reusable Dashboard Card Widget
class DashboardCard
    extends StatelessWidget {

  // Card Title
  final String title;

  // Card Value
  final String value;

  // Card Icon
  final IconData icon;

  // Card Color
  final Color color;

  const DashboardCard({

    super.key,

    required this.title,

    required this.value,

    required this.icon,

    required this.color,
  });

  @override
  Widget build(BuildContext context) {

    return Container(

      width: 230,

      height: 130,

      padding:
          const EdgeInsets.all(20),

      decoration: BoxDecoration(

        color:
            const Color(0xFF1E293B),

        borderRadius:
            BorderRadius.circular(20),

        boxShadow: [

          BoxShadow(

            color:
                color.withOpacity(0.2),

            blurRadius: 10,
          )
        ],
      ),

      child: Column(

        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          // Top Row
          Row(

            mainAxisAlignment:
                MainAxisAlignment
                    .spaceBetween,

            children: [

              // Card Title
              Text(

                title,

                style: const TextStyle(

                  fontSize: 16,

                  color:
                      Colors.white70,
                ),
              ),

              // Card Icon
              Icon(

                icon,

                color: color,

                size: 28,
              )
            ],
          ),

          const Spacer(),

          // Card Value
          Text(

            value,

            style: const TextStyle(

              fontSize: 32,

              fontWeight:
                  FontWeight.bold,
            ),
          )
        ],
      ),
    );
  }
}