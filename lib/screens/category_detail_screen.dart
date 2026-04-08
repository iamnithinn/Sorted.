import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../data/app_data.dart';
import '../services/task_service.dart';
import 'add_task_sheet.dart';
import 'home_screen.dart' show TaskCard;

class CategoryDetailScreen extends StatefulWidget {
  final SortedCat cat;
  const CategoryDetailScreen({super.key, required this.cat});

  @override
  State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  List<SortedTask> _tasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchTasks();
  }

  Future<void> _fetchTasks() async {
    try {
      final all = await TaskService.instance.fetchTasks();
      if (mounted) {
        setState(() {
          _tasks = all.where((t) => t.category == widget.cat.name).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  int get _total => _tasks.length;
  int get _done  => _tasks.where((t) => t.done).length;
  double get _pct => _total == 0 ? 0.0 : _done / _total;

  void _toggleTask(String id) {
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx == -1) return;
    final newDone = !_tasks[idx].done;
    setState(() => _tasks[idx].done = newDone);
    TaskService.instance.toggleDone(id, newDone);
  }

  void _deleteTask(String id) {
    setState(() => _tasks.removeWhere((t) => t.id == id));
    TaskService.instance.deleteTask(id);
  }

  Future<void> _addTask(SortedTask t) async {
    try {
      final saved = await TaskService.instance.createTask(t);
      if (mounted) setState(() => _tasks.insert(0, saved));
    } catch (_) {
      if (mounted) setState(() => _tasks.insert(0, t));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: kBg,
        body: SafeArea(
          bottom: false,
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(
                      color: kRed, strokeWidth: 2))
              : CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    // Header
                    SliverToBoxAdapter(
                      child: Padding(
                        padding:
                            const EdgeInsets.fromLTRB(16, 8, 22, 0),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.of(context).pop(),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: kCard,
                                  borderRadius:
                                      BorderRadius.circular(12),
                                  border: Border.all(
                                      color: kBorder, width: 1),
                                ),
                                child: const Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    color: kW,
                                    size: 16),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Category name + icon
                    SliverToBoxAdapter(
                      child: Padding(
                        padding:
                            const EdgeInsets.fromLTRB(22, 20, 22, 0),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.white
                                    .withValues(alpha: 0.06),
                                borderRadius:
                                    BorderRadius.circular(14),
                              ),
                              child: Icon(widget.cat.icon,
                                  size: 22, color: Colors.white70),
                            ),
                            const SizedBox(width: 14),
                            Text(
                              widget.cat.name,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: kW,
                                letterSpacing: -0.7,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Stats row
                    SliverToBoxAdapter(
                      child: Padding(
                        padding:
                            const EdgeInsets.fromLTRB(22, 16, 22, 0),
                        child: Row(
                          children: [
                            _StatChip(
                                label: '$_total tasks',
                                icon: Icons
                                    .format_list_bulleted_rounded),
                            const SizedBox(width: 8),
                            _StatChip(
                                label: '$_done done',
                                icon: Icons
                                    .check_circle_outline_rounded),
                            const SizedBox(width: 8),
                            _StatChip(
                                label:
                                    '${(_pct * 100).round()}%',
                                icon: Icons.trending_up_rounded,
                                highlight: true),
                          ],
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(
                        child: SizedBox(height: 24)),

                    // Empty state
                    if (_tasks.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding:
                              const EdgeInsets.symmetric(vertical: 60),
                          child: Column(
                            children: [
                              const Icon(
                                  Icons.inbox_outlined,
                                  size: 48,
                                  color: Colors.white12),
                              const SizedBox(height: 12),
                              Text('No tasks yet',
                                  style: GoogleFonts.plusJakartaSans(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white24)),
                            ],
                          ),
                        ),
                      ),

                    // Task list
                    if (_tasks.isNotEmpty)
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (_, i) {
                            if (i >= _tasks.length) return null;
                            final task = _tasks[i];
                            return Dismissible(
                              key: Key(
                                  task.id ?? task.title),
                              direction:
                                  DismissDirection.endToStart,
                              onDismissed: (_) {
                                final id = task.id;
                                if (id != null) _deleteTask(id);
                              },
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(
                                    right: 24),
                                margin: const EdgeInsets.fromLTRB(
                                    22, 0, 22, 12),
                                decoration: BoxDecoration(
                                  color:
                                      const Color(0xFF8B2020),
                                  borderRadius:
                                      BorderRadius.circular(20),
                                ),
                                child: const Icon(
                                    Icons
                                        .delete_outline_rounded,
                                    color: Colors.white,
                                    size: 22),
                              ),
                              child: TaskCard(
                                task: task,
                                index: i,
                                onToggle: () {
                                  final id = task.id;
                                  if (id != null) { _toggleTask(id); }
                                },
                                animate: false,
                                onDelete: () {
                                  final id = task.id;
                                  if (id != null) { _deleteTask(id); }
                                },
                              ),
                            );
                          },
                          childCount: _tasks.length,
                        ),
                      ),

                    const SliverToBoxAdapter(
                        child: SizedBox(height: 100)),
                  ],
                ),
        ),
        floatingActionButton: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: GestureDetector(
            onTap: () => AddTaskSheet.show(
              context,
              defaultCategory: widget.cat.name,
              onAdd: _addTask,
            ),
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(
                color: kRed,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: kRed.withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add_rounded,
                      color: kW, size: 20),
                  const SizedBox(width: 8),
                  Text('Add Task',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: kW,
                      )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool highlight;
  const _StatChip(
      {required this.label,
      required this.icon,
      this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: highlight
            ? kRed.withValues(alpha: 0.15)
            : kCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: highlight ? kRed.withValues(alpha: 0.3) : kBorder,
            width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 13,
              color: highlight ? kRed : Colors.white38),
          const SizedBox(width: 6),
          Text(label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: highlight ? kRed : Colors.white54,
              )),
        ],
      ),
    );
  }
}
