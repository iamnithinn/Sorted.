import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../constants.dart';
import '../data/app_data.dart';
import '../services/task_service.dart';
import 'tasks_screen.dart';
import 'calendar_screen.dart';
import 'profile_screen.dart';
import 'category_detail_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Shell — owns nav state and the shared task list
// ─────────────────────────────────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  final String userName;
  const HomeScreen({super.key, this.userName = 'Nithin'});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _navIndex = 0;
  List<SortedTask> _tasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchTasks();
  }

  Future<void> _fetchTasks() async {
    try {
      final tasks = await TaskService.instance.fetchTasks();
      if (mounted) setState(() { _tasks = tasks; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toggleTask(String taskId) {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final newDone = !_tasks[idx].done;
    setState(() => _tasks[idx].done = newDone);
    TaskService.instance.toggleDone(taskId, newDone);
  }

  Future<void> _addTask(SortedTask t) async {
    try {
      final saved = await TaskService.instance.createTask(t);
      if (mounted) setState(() => _tasks.insert(0, saved));
    } catch (_) {
      // optimistic fallback
      if (mounted) setState(() => _tasks.insert(0, t));
    }
  }

  void _deleteTask(String id) {
    setState(() => _tasks.removeWhere((t) => t.id == id));
    TaskService.instance.deleteTask(id);
  }

  Future<void> _openCategory(SortedCat cat) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CategoryDetailScreen(cat: cat),
      ),
    );
    _fetchTasks();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: kBg,
        body: Stack(
          children: [
            // Content: push below status bar, leave room for floating nav
            SafeArea(
              bottom: false,
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: kRed,
                        strokeWidth: 2,
                      ),
                    )
                  : IndexedStack(
                      index: _navIndex,
                      children: [
                        _HomeTab(
                          userName: widget.userName,
                          tasks: _tasks,
                          onToggle: _toggleTask,
                          onDelete: _deleteTask,
                          onAdd: _addTask,
                          onSeeAll: () => setState(() => _navIndex = 1),
                          onCategoryTap: _openCategory,
                        ),
                        TasksScreen(
                          tasks: _tasks,
                          onToggle: _toggleTask,
                          onDelete: _deleteTask,
                          onAdd: _addTask,
                        ),
                        CalendarScreen(
                          tasks: _tasks,
                          onToggle: _toggleTask,
                        ),
                        ProfileScreen(
                          userName: widget.userName,
                          tasks: _tasks,
                        ),
                      ],
                    ),
            ),
            // Floating nav bar — respects home indicator
            Positioned(
              bottom: bottomInset + 16,
              left: 20,
              right: 20,
              child: _FloatingNavBar(
                currentIndex: _navIndex,
                onTap: (i) => setState(() => _navIndex = i),
                onMicTap: () => _showVoiceSheet(context),
              ),
            ),
          ],
        ),
      ), // Scaffold
    ); // AnnotatedRegion
  }

  void _showVoiceSheet(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _VoiceSheet(onTaskAdded: (t) => _addTask(t)),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Floating nav bar with animated active indicator
// ─────────────────────────────────────────────────────────────────────────────
class _FloatingNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onMicTap;
  const _FloatingNavBar({
    required this.currentIndex,
    required this.onTap,
    required this.onMicTap,
  });

  @override
  State<_FloatingNavBar> createState() => _FloatingNavBarState();
}

class _FloatingNavBarState extends State<_FloatingNavBar> {
  static const _items = [
    (Icons.home_rounded,            Icons.home_outlined,          'Home'),
    (Icons.check_circle_rounded,    Icons.check_circle_outline,   'Tasks'),
    (Icons.calendar_month_rounded,  Icons.calendar_month_outlined,'Calendar'),
    (Icons.person_rounded,          Icons.person_outline_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 66,
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: kBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 28,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // Left two items
          ...[0, 1].map((i) => _NavItem(
                iconFilled:  _items[i].$1,
                iconOutline: _items[i].$2,
                active: widget.currentIndex == i,
                onTap:  () => widget.onTap(i),
              )),

          // Centre mic button
          Expanded(
            child: Center(
              child: GestureDetector(
                onTap: widget.onMicTap,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: kRed,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: kRed.withValues(alpha: 0.40),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.mic_rounded,
                      color: Colors.white, size: 22),
                ),
              ),
            ),
          ),

          // Right two items
          ...[2, 3].map((i) => _NavItem(
                iconFilled:  _items[i].$1,
                iconOutline: _items[i].$2,
                active: widget.currentIndex == i,
                onTap:  () => widget.onTap(i),
              )),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData iconFilled;
  final IconData iconOutline;
  final bool active;
  final VoidCallback onTap;
  const _NavItem({
    required this.iconFilled,
    required this.iconOutline,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) =>
                  FadeTransition(opacity: anim, child: child),
              child: Icon(
                active ? iconFilled : iconOutline,
                key: ValueKey(active),
                size: 24,
                color: active ? kRed : Colors.white30,
              ),
            ),
            const SizedBox(height: 6),
            // Indicator pill — expands from 0 to 16 px when active
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              height: 3,
              width: active ? 16 : 0,
              decoration: BoxDecoration(
                color: kRed,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Home tab
// ─────────────────────────────────────────────────────────────────────────────
class _HomeTab extends StatefulWidget {
  final String userName;
  final List<SortedTask> tasks;
  final ValueChanged<String> onToggle;
  final ValueChanged<String> onDelete;
  final Future<void> Function(SortedTask) onAdd;
  final VoidCallback onSeeAll;
  final ValueChanged<SortedCat> onCategoryTap;
  const _HomeTab({
    required this.userName,
    required this.tasks,
    required this.onToggle,
    required this.onDelete,
    required this.onAdd,
    required this.onSeeAll,
    required this.onCategoryTap,
  });

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entry;

  @override
  void initState() {
    super.initState();
    _entry = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  Animation<double> _f(double a, double b) =>
      Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _entry, curve: Interval(a, b, curve: Curves.easeOut)),
      );

  Animation<Offset> _r(double a, double b) =>
      Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(
        CurvedAnimation(parent: _entry, curve: Interval(a, b, curve: Curves.easeOutCubic)),
      );

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  static String _todayLabel() {
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    final now = DateTime.now();
    return '${months[now.month - 1]} ${now.day}';
  }

  List<SortedTask> get _todayTasks =>
      widget.tasks.where((t) => t.date == _todayLabel()).toList();

  int get _done  => _todayTasks.where((t) => t.done).length;
  int get _total => _todayTasks.length;
  double get _pct => _total == 0 ? 0 : _done / _total;

  @override
  Widget build(BuildContext context) {
    final today = _todayTasks;
    return AnimatedBuilder(
      animation: _entry,
      builder: (_, __) => CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Header
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _f(0.0, 0.45),
              child: SlideTransition(
                position: _r(0.0, 0.45),
                child: _Header(
                  greeting: _greeting,
                  name: widget.userName,
                ),
              ),
            ),
          ),

          // Completion card
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _f(0.1, 0.5),
              child: SlideTransition(
                position: _r(0.1, 0.5),
                child: _CompletionCard(pct: _pct, done: _done, total: _total),
              ),
            ),
          ),

          // Categories
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _f(0.25, 0.65),
              child: SlideTransition(
                position: _r(0.25, 0.65),
                child: _CategoriesSection(
                  tasks: widget.tasks,
                  onTap: widget.onCategoryTap,
                ),
              ),
            ),
          ),

          // Ongoing label
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _f(0.40, 0.80),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 28, 22, 14),
                child: Row(
                  children: [
                    Text('Ongoing',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: kW,
                          letterSpacing: -0.3,
                        )),
                    const Spacer(),
                    GestureDetector(
                      onTap: widget.onSeeAll,
                      child: Text('See All',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            color: kRed,
                            fontWeight: FontWeight.w500,
                          )),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Empty state for today
          if (today.isEmpty)
            SliverToBoxAdapter(
              child: FadeTransition(
                opacity: _f(0.45, 1.0),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    children: [
                      const Icon(Icons.check_circle_outline_rounded,
                          size: 40, color: Colors.white12),
                      const SizedBox(height: 10),
                      Text('Nothing for today',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 15,
                              color: Colors.white24)),
                    ],
                  ),
                ),
              ),
            ),

          // Task cards
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, i) {
                if (i >= today.length) return null;
                return FadeTransition(
                  opacity: _f(0.45, 1.0),
                  child: TaskCard(
                    task: today[i],
                    index: i,
                    onToggle: () {
                      final id = today[i].id;
                      if (id != null) widget.onToggle(id);
                    },
                    onDelete: () {
                      final id = today[i].id;
                      if (id != null) widget.onDelete(id);
                    },
                  ),
                );
              },
              childCount: today.length,
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Header
// ─────────────────────────────────────────────────────────────────────────────
class _Header extends StatelessWidget {
  final String greeting;
  final String name;
  const _Header({required this.greeting, required this.name});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    const wdays  = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    final day  = wdays[now.weekday - 1];
    final date = '${months[now.month - 1]} ${now.day}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Top row: greeting + bell ───────────────────────────────
          Row(
            children: [
              Text('$greeting, $name',
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 14, color: Colors.white38)),
              const Spacer(),
              _Bell(),
            ],
          ),
          const SizedBox(height: 10),
          // ── Main row: hero text left, weather card right ───────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: kW,
                      letterSpacing: -0.7,
                      height: 1.15,
                    ),
                    children: [
                      const TextSpan(text: "Let's get\n"),
                      const TextSpan(text: 'productive'),
                      TextSpan(
                        text: '.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: kRed,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              _WeatherCard(day: day, date: date),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bell extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: kCard,
            shape: BoxShape.circle,
            border: Border.all(color: kBorder, width: 1),
          ),
          child: const Icon(Icons.notifications_none_rounded,
              color: Colors.white54, size: 18),
        ),
        Positioned(
          top: 5,
          right: 5,
          child: Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
                color: kRed, shape: BoxShape.circle),
          ),
        ),
      ],
    );
  }
}

class _WeatherCard extends StatelessWidget {
  final String day;
  final String date;
  const _WeatherCard({required this.day, required this.date});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Weather row
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wb_sunny_rounded,
                  size: 15, color: Color(0xFFE8C84A)),
              const SizedBox(width: 5),
              Text('24°',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: kW,
                  )),
            ],
          ),
          const SizedBox(height: 5),
          Text(day,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white60,
              )),
          Text(date,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: Colors.white38,
              )),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Completion card
// ─────────────────────────────────────────────────────────────────────────────
class _CompletionCard extends StatefulWidget {
  final double pct;
  final int done;
  final int total;
  const _CompletionCard({required this.pct, required this.done, required this.total});

  @override
  State<_CompletionCard> createState() => _CompletionCardState();
}

class _CompletionCardState extends State<_CompletionCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
    _anim = Tween<double>(begin: 0, end: widget.pct).animate(
        CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));
    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          decoration: BoxDecoration(
              color: kRed, borderRadius: BorderRadius.circular(22)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${(_anim.value * 100).round()}%',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 46,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1,
                        letterSpacing: -2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('of today complete',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.7))),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _anim.value,
                        minHeight: 4,
                        backgroundColor:
                            Colors.white.withValues(alpha: 0.2),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.white),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('${widget.done} of ${widget.total} tasks done',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.55))),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 68,
                height: 68,
                child: CustomPaint(
                  painter: _RingPainter(progress: _anim.value),
                  child: Center(
                    child: Text(
                      '${widget.total - widget.done}\nleft',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  const _RingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    final r  = (size.width - 8) / 2;
    final p  = Paint()
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    p.color = Colors.white.withValues(alpha: 0.2);
    canvas.drawCircle(Offset(cx, cy), r, p);

    if (progress > 0) {
      p.color = Colors.white;
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        -3.14159 / 2, 2 * 3.14159 * progress, false, p,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.progress != progress;
}

// ─────────────────────────────────────────────────────────────────────────────
// Categories
// ─────────────────────────────────────────────────────────────────────────────
class _CategoriesSection extends StatelessWidget {
  final List<SortedTask> tasks;
  final ValueChanged<SortedCat> onTap;
  const _CategoriesSection({required this.tasks, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 16),
          child: Row(
            children: [
              Text('Categories',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: kW,
                    letterSpacing: -0.3,
                  )),
              const Spacer(),
              Text('${cats.length} spaces',
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 13, color: Colors.white30)),
            ],
          ),
        ),
        // Bento: cream tall left + 2 dark right
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: _buildFeatured(cats[0]),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 5,
                child: Column(
                  children: [
                    _buildDark(cats[1]),
                    const SizedBox(height: 10),
                    _buildDark(cats[2]),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Bottom compact row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Row(
            children: [
              for (int i = 3; i < cats.length; i++) ...[
                Expanded(child: _buildDark(cats[i], compact: true)),
                if (i < cats.length - 1) const SizedBox(width: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeatured(SortedCat cat) {
    final ts    = tasks.where((t) => t.category == cat.name).toList();
    final total = ts.length;
    final done  = ts.where((t) => t.done).length;
    final pct   = total == 0 ? 0.0 : done / total;
    return GestureDetector(
      onTap: () => onTap(cat),
      child: _FeaturedCatCard(
        name: cat.name,
        icon: cat.icon,
        total: total,
        done: done,
        pct: pct,
      ),
    );
  }

  Widget _buildDark(SortedCat cat, {bool compact = false}) {
    final ts    = tasks.where((t) => t.category == cat.name).toList();
    final total = ts.length;
    final done  = ts.where((t) => t.done).length;
    final pct   = total == 0 ? 0.0 : done / total;
    return GestureDetector(
      onTap: () => onTap(cat),
      child: _DarkCatCard(
        name: cat.name,
        icon: cat.icon,
        total: total,
        done: done,
        pct: pct,
        compact: compact,
      ),
    );
  }
}

class _FeaturedCatCard extends StatelessWidget {
  final String name;
  final IconData icon;
  final int total;
  final int done;
  final double pct;
  const _FeaturedCatCard({
    required this.name,
    required this.icon,
    required this.total,
    required this.done,
    required this.pct,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 175,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: kCream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: kBg),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: kBg,
                    letterSpacing: -0.3,
                  )),
              Text('$done of $total done',
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 12, color: Colors.black45)),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 4,
                  backgroundColor: Colors.black.withValues(alpha: 0.1),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(kRed),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DarkCatCard extends StatelessWidget {
  final String name;
  final IconData icon;
  final int total;
  final int done;
  final double pct;
  final bool compact;
  const _DarkCatCard({
    required this.name,
    required this.icon,
    required this.total,
    required this.done,
    required this.pct,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: compact ? 72 : 82,
      padding: EdgeInsets.symmetric(
          horizontal: 14, vertical: compact ? 12 : 14),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBorder, width: 1),
      ),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 15, color: Colors.white54),
                    const Spacer(),
                    Text('${(pct * 100).round()}%',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: kRed)),
                  ],
                ),
                Text(name,
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: kW)),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 3,
                    backgroundColor:
                        Colors.white.withValues(alpha: 0.07),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(kRed),
                  ),
                ),
              ],
            )
          : Row(
              children: [
                Icon(icon, size: 18, color: Colors.white54),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(name,
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: kW)),
                      Text('$total tasks',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 11, color: Colors.white38)),
                    ],
                  ),
                ),
                Text('${(pct * 100).round()}%',
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: kRed)),
              ],
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared task card (used on Home and Tasks screens)
// ─────────────────────────────────────────────────────────────────────────────
class TaskCard extends StatefulWidget {
  final SortedTask task;
  final int index;
  final VoidCallback onToggle;
  final bool animate;
  final VoidCallback? onDelete;
  const TaskCard({
    super.key,
    required this.task,
    required this.index,
    required this.onToggle,
    this.animate = true,
    this.onDelete,
  });

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _f;
  late final Animation<Offset> _s;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 380));
    _f = CurvedAnimation(parent: _c, curve: Curves.easeOut);
    _s = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));
    if (widget.animate) {
      Future.delayed(Duration(milliseconds: 60 + widget.index * 65),
          () { if (mounted) _c.forward(); });
    } else {
      _c.value = 1.0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Color get _pc => priorityColor(widget.task.priority);

  Widget _buildCard() {
    final t = widget.task;
    return GestureDetector(
      onTap: widget.onToggle,
      child: Container(
        margin: const EdgeInsets.fromLTRB(22, 0, 22, 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kBorder, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _pc.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    t.priority[0].toUpperCase() +
                        t.priority.substring(1),
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _pc),
                  ),
                ),
                const Spacer(),
                Text('${t.progress}%',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: t.done
                          ? Colors.white24
                          : Colors.white60,
                    )),
              ],
            ),
            const SizedBox(height: 10),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: t.done ? Colors.white30 : kW,
                letterSpacing: -0.3,
                decoration: t.done
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
                decorationColor: Colors.white30,
              ),
              child: Text(t.title),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.access_time_rounded,
                    size: 12, color: Colors.white30),
                const SizedBox(width: 5),
                Text(t.time,
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 12, color: Colors.white30)),
                const Spacer(),
                GestureDetector(
                  onTap: widget.onToggle,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: t.done ? kRed : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: t.done ? kRed : Colors.white.withValues(alpha: 0.20),
                        width: 1.5,
                      ),
                    ),
                    child: t.done
                        ? const Icon(Icons.check_rounded,
                            size: 14, color: kW)
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: t.progress / 100,
                minHeight: 4,
                backgroundColor:
                    Colors.white.withValues(alpha: 0.07),
                valueColor: AlwaysStoppedAnimation<Color>(
                    t.done ? Colors.white.withValues(alpha: 0.20) : _pc),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = FadeTransition(
      opacity: _f,
      child: SlideTransition(
        position: _s,
        child: _buildCard(),
      ),
    );

    if (widget.onDelete != null) {
      return Dismissible(
        key: Key(widget.task.id ?? widget.task.title),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => widget.onDelete!(),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          margin: const EdgeInsets.fromLTRB(22, 0, 22, 12),
          decoration: BoxDecoration(
            color: const Color(0xFF8B2020),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.delete_outline_rounded,
              color: Colors.white, size: 22),
        ),
        child: card,
      );
    }

    return card;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Voice sheet
// ─────────────────────────────────────────────────────────────────────────────
class _VoiceSheet extends StatefulWidget {
  final ValueChanged<SortedTask> onTaskAdded;
  const _VoiceSheet({required this.onTaskAdded});

  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<_VoiceSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  final SpeechToText _speech = SpeechToText();
  final TextEditingController _textCtrl = TextEditingController();

  bool _speechAvailable = false;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      final ok = await _speech.initialize(
        onError: (_) { if (mounted) setState(() => _listening = false); },
        onStatus: (s) {
          if ((s == 'done' || s == 'notListening') && mounted) {
            setState(() => _listening = false);
          }
        },
      );
      if (mounted) setState(() => _speechAvailable = ok);
    } catch (_) {}
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
    } else if (_speechAvailable) {
      final started = await _speech.listen(
        onResult: (r) {
          if (!mounted) return;
          setState(() {
            _textCtrl.text = r.recognizedWords;
            _textCtrl.selection =
                TextSelection.collapsed(offset: _textCtrl.text.length);
          });
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        listenOptions: SpeechListenOptions(cancelOnError: true),
      );
      if (mounted) setState(() => _listening = started);
    }
  }

  void _submit() {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    if (_listening) _speech.stop();
    final now = DateTime.now();
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    widget.onTaskAdded(SortedTask(
      title: text,
      category: 'Personal',
      time: 'Now',
      date: '${months[now.month - 1]} ${now.day}',
      priority: 'medium',
      progress: 0,
    ));
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _pulse.dispose();
    _speech.stop();
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 28),
            Text('Voice Input',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 18, fontWeight: FontWeight.w700, color: kW)),
            const SizedBox(height: 5),
            Text(
              _speechAvailable
                  ? 'Tap the mic and say your task.'
                  : 'Speech unavailable — type your task below.',
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 13, color: Colors.white38),
            ),
            const SizedBox(height: 32),

            // Pulsing mic button
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, __) => Container(
                width: 80 + (_listening ? _pulse.value * 14 : 0),
                height: 80 + (_listening ? _pulse.value * 14 : 0),
                decoration: BoxDecoration(
                  color: kRed.withValues(
                      alpha: _listening
                          ? 0.12 + _pulse.value * 0.08
                          : 0.08),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: GestureDetector(
                    onTap: _speechAvailable ? _toggleListening : null,
                    child: Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(
                        color: _listening
                            ? kRed
                            : (_speechAvailable ? kCard2 : Colors.white12),
                        shape: BoxShape.circle,
                        boxShadow: _listening
                            ? [BoxShadow(
                                color: kRed.withValues(alpha: 0.4),
                                blurRadius: 20,
                                spreadRadius: 2)]
                            : [],
                      ),
                      child: Icon(
                        _listening
                            ? Icons.mic_rounded
                            : (_speechAvailable
                                ? Icons.mic_none_rounded
                                : Icons.mic_off_rounded),
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _listening ? 'Listening… tap to stop' : 'Tap to speak',
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 13, color: Colors.white38),
            ),
            const SizedBox(height: 24),

            // Text field — auto-fills from speech, editable
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textCtrl,
                    style: GoogleFonts.plusJakartaSans(
                        color: kW, fontSize: 14),
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: 'e.g. Buy groceries at 5pm',
                      hintStyle: GoogleFonts.plusJakartaSans(
                          color: Colors.white30, fontSize: 14),
                      filled: true,
                      fillColor: kCard2,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _submit,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: kRed,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.arrow_upward_rounded,
                        color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
