import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HeatmapCalendarWidget extends StatelessWidget {
  const HeatmapCalendarWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('workout_logs')
          .where('id_usuario', isEqualTo: user?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 300,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final Map<DateTime, int> dataset = {};
        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          for (var doc in snapshot.data!.docs) {
            var data = doc.data() as Map<String, dynamic>;
            if (data['fecha_hora'] != null) {
              final Timestamp timestamp = data['fecha_hora'];
              final DateTime date = timestamp.toDate();
              final DateTime normalizedDate = DateTime(
                date.year,
                date.month,
                date.day,
              );
              dataset[normalizedDate] = (dataset[normalizedDate] ?? 0) + 1;
            }
          }
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: _MondayHeatmapCalendar(
            datasets: dataset,
            onDayTap: (day, count) {
              final formatted =
                  '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}/${day.year}';
              final String texto;
              if (count == 0) {
                texto = 'Día de descanso · $formatted';
              } else if (count == 1) {
                texto = 'Entrenaste 1 vez · $formatted';
              } else {
                texto = 'Entrenaste $count veces · $formatted';
              }
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(texto),
                    duration: const Duration(seconds: 2),
                  ),
                );
            },
          ),
        );
      },
    );
  }
}


class _MondayHeatmapCalendar extends StatefulWidget {
  final Map<DateTime, int> datasets;
  final void Function(DateTime day, int count) onDayTap;

  const _MondayHeatmapCalendar({
    required this.datasets,
    required this.onDayTap,
  });

  @override
  State<_MondayHeatmapCalendar> createState() => _MondayHeatmapCalendarState();
}

class _MondayHeatmapCalendarState extends State<_MondayHeatmapCalendar> {
  late DateTime _focused;

  static const _monthLabels = [
    '',
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static const _weekdayLabels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focused = DateTime(now.year, now.month, 1);
  }

  void _changeMonth(int delta) {
    setState(() {
      _focused = DateTime(_focused.year, _focused.month + delta, 1);
    });
  }

  int _maxCount() {
    int m = 0;
    widget.datasets.forEach((d, c) {
      if (d.year == _focused.year && d.month == _focused.month && c > m) m = c;
    });
    return m;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final daysInMonth = DateTime(_focused.year, _focused.month + 1, 0).day;
    final firstWeekdayMonZero =
        DateTime(_focused.year, _focused.month, 1).weekday - 1;
    final totalCells = ((firstWeekdayMonZero + daysInMonth) / 7).ceil() * 7;
    final maxCount = _maxCount();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios, size: 16),
              onPressed: () => _changeMonth(-1),
              tooltip: 'Mes anterior',
            ),
            Text(
              '${_monthLabels[_focused.month]} ${_focused.year}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward_ios, size: 16),
              onPressed: () => _changeMonth(1),
              tooltip: 'Mes siguiente',
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (final label in _weekdayLabels)
              Expanded(
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final cellSize = (constraints.maxWidth - 6 * 4) / 7;
            return Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (int i = 0; i < totalCells; i++)
                  _buildCell(
                    index: i,
                    firstWeekdayMonZero: firstWeekdayMonZero,
                    daysInMonth: daysInMonth,
                    maxCount: maxCount,
                    cellSize: cellSize,
                    theme: theme,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildCell({
    required int index,
    required int firstWeekdayMonZero,
    required int daysInMonth,
    required int maxCount,
    required double cellSize,
    required ThemeData theme,
  }) {
    final dayOfMonth = index - firstWeekdayMonZero + 1;
    final isPad = dayOfMonth < 1 || dayOfMonth > daysInMonth;
    if (isPad) {
      return SizedBox(width: cellSize, height: cellSize);
    }

    final date = DateTime(_focused.year, _focused.month, dayOfMonth);
    final count = widget.datasets[date] ?? 0;
    final today = DateTime.now();
    final isToday =
        today.year == date.year &&
        today.month == date.month &&
        today.day == date.day;

    final double opacity = (count == 0 || maxCount == 0)
        ? 0.0
        : (0.25 + 0.75 * (count / maxCount)).clamp(0.0, 1.0);
    final Color fill = count == 0
        ? theme.colorScheme.surfaceContainerHighest
        : Colors.green.withOpacity(opacity);

    return InkWell(
      onTap: () => widget.onDayTap(date, count),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: cellSize,
        height: cellSize,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(6),
          border: isToday
              ? Border.all(color: theme.colorScheme.primary, width: 2)
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          '$dayOfMonth',
          style: TextStyle(
            fontSize: 12,
            fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
            color: count > 0
                ? Colors.white
                : theme.colorScheme.onSurface.withOpacity(0.7),
          ),
        ),
      ),
    );
  }
}
