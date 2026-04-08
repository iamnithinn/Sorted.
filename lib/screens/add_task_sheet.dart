import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../data/app_data.dart';

class AddTaskSheet extends StatefulWidget {
  final String? defaultCategory;
  final Future<void> Function(SortedTask) onAdd;

  const AddTaskSheet({super.key, this.defaultCategory, required this.onAdd});

  static Future<void> show(
    BuildContext context, {
    String? defaultCategory,
    required Future<void> Function(SortedTask) onAdd,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => AddTaskSheet(
        defaultCategory: defaultCategory,
        onAdd: onAdd,
      ),
    );
  }

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  final _titleCtrl = TextEditingController();
  final _timeCtrl  = TextEditingController();

  late String _category;
  String _priority = 'medium';
  late DateTime _date;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _category = widget.defaultCategory ?? cats[0].name;
    _date     = DateTime.now();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _timeCtrl.dispose();
    super.dispose();
  }

  String get _dateLabel =>
      '${_months[_date.month - 1]} ${_date.day}';

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate:  DateTime.now().add(const Duration(days: 365 * 2)),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: kRed,
            surface: kCard,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;

    setState(() => _loading = true);
    final task = SortedTask(
      title:    title,
      category: _category,
      time:     _timeCtrl.text.trim().isEmpty ? '' : _timeCtrl.text.trim(),
      date:     _dateLabel,
      priority: _priority,
      progress: 0,
    );
    try {
      await widget.onAdd(task);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Title
            Text('New Task',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: kW,
                )),
            const SizedBox(height: 20),

            // Title field
            TextField(
              controller: _titleCtrl,
              style: GoogleFonts.plusJakartaSans(color: kW, fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Task title',
                hintStyle: GoogleFonts.plusJakartaSans(
                    color: Colors.white38, fontSize: 15),
                enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.white24)),
                focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: kW)),
              ),
            ),
            const SizedBox(height: 22),

            // Category label
            Text('Category',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white38)),
            const SizedBox(height: 10),

            // Category chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cats.map((c) {
                final active = _category == c.name;
                return GestureDetector(
                  onTap: () => setState(() => _category = c.name),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: active ? kRed : kCard2,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(c.name,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: active ? kW : Colors.white54,
                        )),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),

            // Priority label
            Text('Priority',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white38)),
            const SizedBox(height: 10),

            // Priority chips
            Row(
              children: ['low', 'medium', 'high'].map((p) {
                final active = _priority == p;
                final pc     = priorityColor(p);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _priority = p),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 7),
                      decoration: BoxDecoration(
                        color: active
                            ? pc.withValues(alpha: 0.2)
                            : kCard2,
                        borderRadius: BorderRadius.circular(20),
                        border: active
                            ? Border.all(color: pc, width: 1)
                            : null,
                      ),
                      child: Text(
                        p[0].toUpperCase() + p.substring(1),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: active ? pc : Colors.white54,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),

            // Date + time row
            Row(
              children: [
                // Date picker
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: kCard2,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.calendar_today_rounded,
                            size: 14, color: Colors.white54),
                        const SizedBox(width: 8),
                        Text(_dateLabel,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: kW,
                            )),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Time field
                Expanded(
                  child: TextField(
                    controller: _timeCtrl,
                    style: GoogleFonts.plusJakartaSans(
                        color: kW, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: '9:00 AM – 5:00 PM',
                      hintStyle: GoogleFonts.plusJakartaSans(
                          color: Colors.white38, fontSize: 13),
                      enabledBorder: const UnderlineInputBorder(
                          borderSide:
                              BorderSide(color: Colors.white24)),
                      focusedBorder: const UnderlineInputBorder(
                          borderSide: BorderSide(color: kW)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Submit button
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: _loading ? null : _submit,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: BoxDecoration(
                    color: _loading
                        ? const Color(0xFF1A1A1A)
                        : const Color(0xFF1A1A1A),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: _loading ? Colors.white12 : kRed,
                        width: 1),
                  ),
                  child: Center(
                    child: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: kRed, strokeWidth: 2),
                          )
                        : Text('Add Task',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: kRed,
                            )),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
