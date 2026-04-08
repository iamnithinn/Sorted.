import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../data/app_data.dart';
import 'home_screen.dart' show TaskCard;
import 'add_task_sheet.dart';

class TasksScreen extends StatefulWidget {
  final List<SortedTask> tasks;
  final ValueChanged<String> onToggle;
  final ValueChanged<String> onDelete;
  final Future<void> Function(SortedTask) onAdd;
  const TasksScreen({
    super.key,
    required this.tasks,
    required this.onToggle,
    required this.onDelete,
    required this.onAdd,
  });

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  String _filter = 'All';     // All | High | Medium | Low
  String _catFilter = 'All';

  static const _priorities = ['All', 'High', 'Medium', 'Low'];

  List<SortedTask> get _filtered {
    return widget.tasks.where((t) {
      final matchPri = _filter == 'All' ||
          t.priority.toLowerCase() == _filter.toLowerCase();
      final matchCat = _catFilter == 'All' || t.category == _catFilter;
      return matchPri && matchCat;
    }).toList();
  }

  int get _doneCount => widget.tasks.where((t) => t.done).length;

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // ── Header ──────────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Tasks',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: kW,
                          letterSpacing: -0.8,
                        )),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => AddTaskSheet.show(
                        context,
                        onAdd: widget.onAdd,
                      ),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: kRed,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.add_rounded,
                            color: kW, size: 22),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('$_doneCount of ${widget.tasks.length} completed',
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 14, color: Colors.white38)),
              ],
            ),
          ),
        ),

        // ── Priority filter chips ────────────────────────────────────────
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              itemCount: _priorities.length,
              itemBuilder: (_, i) {
                final p = _priorities[i];
                final active = _filter == p;
                return GestureDetector(
                  onTap: () => setState(() => _filter = p),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 5),
                    decoration: BoxDecoration(
                      color: active ? kRed : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: active ? kRed : kBorder,
                        width: 1.5,
                      ),
                    ),
                    child: Text(p,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: active ? kW : Colors.white38,
                        )),
                  ),
                );
              },
            ),
          ),
        ),

        // ── Category filter row ──────────────────────────────────────────
        const SliverToBoxAdapter(child: SizedBox(height: 10)),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              itemCount: cats.length + 1,
              itemBuilder: (_, i) {
                final label = i == 0 ? 'All' : cats[i - 1].name;
                final active = _catFilter == label;
                return GestureDetector(
                  onTap: () => setState(() => _catFilter = label),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: active
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: active ? Colors.white30 : kBorder,
                          width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (i > 0) ...[
                          Icon(cats[i - 1].icon,
                              size: 13,
                              color: active
                                  ? Colors.white70
                                  : Colors.white30),
                          const SizedBox(width: 5),
                        ],
                        Text(label,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: active
                                  ? Colors.white70
                                  : Colors.white30,
                            )),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // ── Divider + count ──────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
            child: Row(
              children: [
                Text('${filtered.length} task${filtered.length == 1 ? '' : 's'}',
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 13, color: Colors.white30)),
                const Spacer(),
              ],
            ),
          ),
        ),

        // ── Task list ────────────────────────────────────────────────────
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (_, i) {
              if (i >= filtered.length) return null;
              final task = filtered[i];
              return TaskCard(
                task: task,
                index: i,
                onToggle: () {
                  final id = task.id;
                  if (id != null) widget.onToggle(id);
                },
                onDelete: () {
                  final id = task.id;
                  if (id != null) widget.onDelete(id);
                },
                animate: false,
              );
            },
            childCount: filtered.length,
          ),
        ),

        if (filtered.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 60),
              child: Column(
                children: [
                  const Icon(Icons.check_circle_outline_rounded,
                      size: 48, color: Colors.white12),
                  const SizedBox(height: 12),
                  Text('All clear',
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white24)),
                ],
              ),
            ),
          ),

        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }
}
