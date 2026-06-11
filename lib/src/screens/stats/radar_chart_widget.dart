import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RadarChartWidget extends StatelessWidget {
  const RadarChartWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user?.uid)
          .collection('affinities')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 300,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        double fuerza = 1.0;
        double cardio = 1.0;
        double flex = 1.0;

        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          for (var doc in snapshot.data!.docs) {
            var data = doc.data() as Map<String, dynamic>;
            double nivel =
                double.tryParse(data['nivel_maestria']?.toString() ?? '1') ??
                1.0;
            if (doc.id == 'saitama') fuerza = nivel;
            if (doc.id == 'sonic') cardio = nivel;
            if (doc.id == 'luffy') flex = nivel;
          }
        }

        return SizedBox(
          height: 300, // <-- AUMENTADO PARA QUE QUEPAN LOS TÍTULOS
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: RadarChart(
              RadarChartData(
                titlePositionPercentageOffset:
                    0.15, // <-- SEPARA LOS TÍTULOS DEL GRÁFICO
                dataSets: [
                  RadarDataSet(
                    fillColor: Colors.blue.withOpacity(0.4),
                    borderColor: Colors.blue,
                    entryRadius: 4,
                    dataEntries: [
                      RadarEntry(value: flex),
                      RadarEntry(value: fuerza),
                      RadarEntry(value: cardio),
                    ],
                  ),
                ],
                radarBackgroundColor: Colors.transparent,
                borderData: FlBorderData(show: false),
                radarBorderData: const BorderSide(
                  color: Colors.grey,
                  width: 1.5,
                ),
                tickCount: 4,
                ticksTextStyle: const TextStyle(color: Colors.transparent),
                tickBorderData: const BorderSide(
                  color: Colors.grey,
                  width: 0.5,
                ),
                gridBorderData: const BorderSide(
                  color: Colors.grey,
                  width: 1.5,
                ),
                getTitle: (index, angle) {
                  switch (index) {
                    case 0:
                      return const RadarChartTitle(
                        text: 'FLEXIBILIDAD\n(Luffy)',
                      );
                    case 1:
                      return const RadarChartTitle(text: 'FUERZA\n(Saitama)');
                    case 2:
                      return const RadarChartTitle(text: 'CARDIO\n(Sonic)');
                    default:
                      return const RadarChartTitle(text: '');
                  }
                },
                titleTextStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.blueGrey,
                ),
              ),
              swapAnimationDuration: const Duration(milliseconds: 800),
            ),
          ),
        );
      },
    );
  }
}
