import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/models/inspection.dart';

class InspectionCalendar extends StatefulWidget {
  final List<Inspection> inspections;
  final DateTime selectedDay;
  final ValueChanged<DateTime> onDaySelected;

  const InspectionCalendar({
    super.key,
    required this.inspections,
    required this.selectedDay,
    required this.onDaySelected,
  });

  @override
  State<InspectionCalendar> createState() => _InspectionCalendarState();
}

class _InspectionCalendarState extends State<InspectionCalendar> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  late DateTime _focusedDay;

  @override
  void initState() {
    super.initState();
    _focusedDay = widget.selectedDay;
  }

  List<Inspection> _getInspectionsForDay(DateTime day) {
    return widget.inspections.where((i) {
      final date = i.scheduledAt;
      return date.year == day.year && date.month == day.month && date.day == day.day;
    }).toList();
  }

  Color _getStatusColor(InspectionStatus status) {
    switch (status) {
      case InspectionStatus.pending:
        return Colors.blue;
      case InspectionStatus.confirmed:
        return AppColors.success;
      case InspectionStatus.completed:
        return Colors.grey;
      case InspectionStatus.cancelled:
        return AppColors.error;
      case InspectionStatus.noShow:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: TableCalendar<Inspection>(
        firstDay: DateTime.utc(2024, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        calendarFormat: _calendarFormat,
        selectedDayPredicate: (day) => isSameDay(widget.selectedDay, day),
        eventLoader: _getInspectionsForDay,
        startingDayOfWeek: StartingDayOfWeek.monday,
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        calendarStyle: const CalendarStyle(
          todayDecoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            shape: BoxShape.circle,
          ),
          todayTextStyle: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold),
          selectedDecoration: BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
          ),
          selectedTextStyle: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          markerMargin: EdgeInsets.symmetric(horizontal: 1.5),
        ),
        calendarBuilders: CalendarBuilders(
          markerBuilder: (context, date, events) {
            if (events.isEmpty) return null;

            return Positioned(
              bottom: 4,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: events.take(4).map((inspection) {
                  final color = _getStatusColor(inspection.status);
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _focusedDay = focusedDay;
          });
          widget.onDaySelected(selectedDay);
        },
        onFormatChanged: (format) {
          if (_calendarFormat != format) {
            setState(() {
              _calendarFormat = format;
            });
          }
        },
        onPageChanged: (focusedDay) {
          _focusedDay = focusedDay;
        },
      ),
    );
  }
}
