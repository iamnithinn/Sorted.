import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../data/app_data.dart';
import 'home_screen.dart' show TaskCard;

class CalendarScreen extends StatefulWidget {
  final List<SortedTask> tasks;
  final ValueChanged<String> onToggle;
  const CalendarScreen({
    super.key,
    required this.tasks,
    required this.onToggle,
  });

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  // Build a date label matching sampleTasks format e.g. 'Apr 7'
  static const _monthAbbr = [
    'Jan','Feb','Mar','Apr','May','Jun',
    'Jul','Aug','Sep','Oct','Nov','Dec'
  ];

  String _label(DateTime d) => '${_monthAbbr[d.month - 1]} ${d.day}';

  List<SortedTask> _tasksFor(DateTime d) =>
      widget.tasks.where((t) => t.date == _label(d)).toList();

  // Days in focused month
  List<DateTime> get _daysInMonth {
    final first = DateTime(_focusedDay.year, _focusedDay.month, 1);
    final last  = DateTime(_focusedDay.year, _focusedDay.month + 1, 0);
    return List.generate(last.day, (i) => first.add(Duration(days: i)));
  }

  int _startWeekday() =>
      DateTime(_focusedDay.year, _focusedDay.month, 1).weekday % 7;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _prevMonth() =>
      setState(() => _focusedDay =
          DateTime(_focusedDay.year, _focusedDay.month - 1, 1));

  void _nextMonth() =>
      setState(() => _focusedDay =
          DateTime(_focusedDay.year, _focusedDay.month + 1, 1));

  @override
  Widget build(BuildContext context) {
    final selectedTasks = _tasksFor(_selectedDay);
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // ── Header ──────────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 0),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Calendar',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: kW,
                          letterSpacing: -0.8,
                        )),
                    Text(
                      '${_monthAbbr[_focusedDay.month - 1]} ${_focusedDay.year}',
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 14, color: Colors.white38),
                    ),
                  ],
                ),
                const Spacer(),
                _NavBtn(icon: Icons.chevron_left_rounded, onTap: _prevMonth),
                const SizedBox(width: 8),
                _NavBtn(icon: Icons.chevron_right_rounded, onTap: _nextMonth),
              ],
            ),
          ),
        ),

        // ── Month grid ───────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: kCard,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: kBorder, width: 1),
              ),
              child: Column(
                children: [
                  // Weekday headers
                  Row(
                    children: ['Su','Mo','Tu','We','Th','Fr','Sa']
                        .map((d) => Expanded(
                              child: Center(
                                child: Text(d,
                                    style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white30)),
                              ),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  // Grid
                  _buildGrid(),
                ],
              ),
            ),
          ),
        ),

        // ── Selected day tasks ───────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 14),
            child: Row(
              children: [
                Text(
                  _isSameDay(_selectedDay, DateTime.now())
                      ? 'Today'
                      : _label(_selectedDay),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: kW,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: kRed.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('${selectedTasks.length}',
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: kRed)),
                ),
              ],
            ),
          ),
        ),

        if (selectedTasks.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  const Icon(Icons.event_available_rounded,
                      size: 40, color: Colors.white12),
                  const SizedBox(height: 10),
                  Text('Nothing scheduled',
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 15, color: Colors.white24)),
                ],
              ),
            ),
          )
        else
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, i) {
                if (i >= selectedTasks.length) return null;
                return TaskCard(
                  task: selectedTasks[i],
                  index: i,
                  onToggle: () {
                    final id = selectedTasks[i].id;
                    if (id != null) widget.onToggle(id);
                  },
                  animate: false,
                );
              },
              childCount: selectedTasks.length,
            ),
          ),

        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }

  Widget _buildGrid() {
    final days   = _daysInMonth;
    final offset = _startWeekday();
    final cells  = offset + days.length;
    final rows   = (cells / 7).ceil();

    return Column(
      children: List.generate(rows, (row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: List.generate(7, (col) {
              final idx = row * 7 + col - offset;
              if (idx < 0 || idx >= days.length) {
                return const Expanded(child: SizedBox(height: 36));
              }
              final day = days[idx];
              final taskCount = _tasksFor(day).length;
              final isSelected = _isSameDay(day, _selectedDay);
              final isToday = _isSameDay(day, DateTime.now());

              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedDay = day),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 36,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? kRed
                          : isToday
                              ? kRed.withValues(alpha: 0.15)
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${day.day}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: isSelected || isToday
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: isSelected
                                ? Colors.white
                                : isToday
                                    ? kRed
                                    : Colors.white70,
                          ),
                        ),
                        if (taskCount > 0 && !isSelected)
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.white
                                  : kRed.withValues(alpha: 0.7),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }
}

class _NavBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _NavBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: kBorder, width: 1),
        ),
        child: Icon(icon, color: Colors.white60, size: 20),
      ),
    );
  }
}
