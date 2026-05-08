import 'package:flutter/material.dart';

class ClientsScreen
    extends StatelessWidget {

  const ClientsScreen({super.key});

  @override
  Widget build(BuildContext context) {

    return Column(

      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [

        // Page Title
        const Text(

          'Connected Clients',

          style: TextStyle(

            fontSize: 28,

            fontWeight:
                FontWeight.bold,
          ),
        ),

        const SizedBox(height: 20),

        // Clients Table
        Expanded(

          child: Container(

            padding:
                const EdgeInsets.all(20),

            decoration: BoxDecoration(

              color:
                  const Color(0xFF1E293B),

              borderRadius:
                  BorderRadius.circular(
                      20),
            ),

            child: SingleChildScrollView(

              child: DataTable(

                headingRowColor:
                    WidgetStateProperty
                        .all(
                            Colors.black26),

                columns: const [

                  DataColumn(
                      label: Text(
                          'Username')),

                  DataColumn(
                      label: Text(
                          'IP Address')),

                  DataColumn(
                      label:
                          Text('Status')),

                  DataColumn(
                      label:
                          Text('Actions')),
                ],

                rows: [

                  buildClientRow(
                      'Ahmed',
                      '127.0.0.1',
                      'Online'),

                  buildClientRow(
                      'Mona',
                      '127.0.0.1',
                      'Online'),

                  buildClientRow(
                      'Omar',
                      '127.0.0.1',
                      'Blocked'),
                ],
              ),
            ),
          ),
        )
      ],
    );
  }

  // Client Table Row
  DataRow buildClientRow(

      String username,
      String ip,
      String status) {

    return DataRow(

      cells: [

        // Username
        DataCell(
            Text(username)),

        // IP Address
        DataCell(
            Text(ip)),

        // Status
        DataCell(

          Text(

            status,

            style: TextStyle(

              color:
                  status == 'Online'
                      ? Colors.green
                      : Colors.red,

              fontWeight:
                  FontWeight.bold,
            ),
          ),
        ),

        // Actions
        DataCell(

          Row(

            children: [

              // Kick Button
              ElevatedButton(

                onPressed: () {

                  // Kick Logic
                },

                style:
                    ElevatedButton
                        .styleFrom(

                  backgroundColor:
                      Colors.orange,
                ),

                child:
                    const Text(
                        'Kick'),
              ),

              const SizedBox(
                  width: 10),

              // Block Button
              ElevatedButton(

                onPressed: () {

                  // Block Logic
                },

                style:
                    ElevatedButton
                        .styleFrom(

                  backgroundColor:
                      Colors.red,
                ),

                child:
                    const Text(
                        'Block'),
              ),
            ],
          ),
        )
      ],
    );
  }
}