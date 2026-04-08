import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../data/app_data.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import 'sign_in_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String userName;
  final List<SortedTask> tasks;
  const ProfileScreen(
      {super.key, required this.userName, required this.tasks});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _streak = 0;
  bool _loadingProfile = true;

  int get _total     => widget.tasks.length;
  int get _completed => widget.tasks.where((t) => t.done).length;
  double get _rate   => _total == 0 ? 0 : _completed / _total;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await ProfileService.instance.fetchProfile();
      if (mounted) {
        setState(() {
          _streak         = (profile?['streak'] as int?) ?? 0;
          _loadingProfile = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  Future<void> _signOut(BuildContext context) async {
    await AuthService.instance.signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const SignInScreen(),
        transitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // ── Header ──────────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 0),
            child: Row(
              children: [
                Text('Profile',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: kW,
                      letterSpacing: -0.8,
                    )),
              ],
            ),
          ),
        ),

        // ── Avatar + name ────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 0),
            child: Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: kRed,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      widget.userName[0].toUpperCase(),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.userName,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: kW,
                          letterSpacing: -0.5,
                        )),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF4CAF82),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text('Active',
                            style: GoogleFonts.plusJakartaSans(
                                fontSize: 13, color: Colors.white38)),
                      ],
                    ),
                  ],
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {},
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: kBorder, width: 1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('Edit',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white60)),
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── Stats bento ──────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 0),
            child: Row(
              children: [
                Expanded(
                    child: _StatCard(
                        value: _loadingProfile ? '…' : '$_streak',
                        label: 'Day Streak',
                        icon: Icons.local_fire_department_rounded,
                        highlight: true)),
                const SizedBox(width: 10),
                Expanded(
                    child: _StatCard(
                        value: '$_completed',
                        label: 'Completed',
                        icon: Icons.check_circle_outline_rounded)),
                const SizedBox(width: 10),
                Expanded(
                    child: _StatCard(
                        value: '${(_rate * 100).round()}%',
                        label: 'Rate',
                        icon: Icons.trending_up_rounded)),
              ],
            ),
          ),
        ),

        // ── Category breakdown ───────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 14),
            child: Text('Breakdown',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: kW,
                  letterSpacing: -0.3,
                )),
          ),
        ),

        SliverList(
          delegate: SliverChildBuilderDelegate(
            (_, i) {
              if (i >= cats.length) return null;
              final cat  = cats[i];
              final ts   = widget.tasks.where((t) => t.category == cat.name).toList();
              final total = ts.length;
              final done  = ts.where((t) => t.done).length;
              final pct   = total == 0 ? 0.0 : done / total;
              return Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: kCard,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: kBorder, width: 1),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(cat.icon,
                            size: 18, color: Colors.white60),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(cat.name,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: kW,
                                    )),
                                const Spacer(),
                                Text('$done/$total',
                                    style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        color: Colors.white38)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: pct,
                                minHeight: 4,
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.07),
                                valueColor:
                                    const AlwaysStoppedAnimation<Color>(
                                        kRed),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text('${(pct * 100).round()}%',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: kRed,
                          )),
                    ],
                  ),
                ),
              );
            },
            childCount: cats.length,
          ),
        ),

        // ── Settings ─────────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 14),
            child: Text('Settings',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: kW,
                  letterSpacing: -0.3,
                )),
          ),
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Container(
              decoration: BoxDecoration(
                color: kCard,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kBorder, width: 1),
              ),
              child: Column(
                children: [
                  const _SettingsRow(
                      icon: Icons.notifications_none_rounded,
                      label: 'Notifications'),
                  _Divider(),
                  const _SettingsRow(
                      icon: Icons.lock_outline_rounded,
                      label: 'Privacy'),
                  _Divider(),
                  const _SettingsRow(
                      icon: Icons.palette_outlined,
                      label: 'Appearance'),
                  _Divider(),
                  const _SettingsRow(
                      icon: Icons.help_outline_rounded,
                      label: 'Help & Support'),
                  _Divider(),
                  _SettingsRow(
                      icon: Icons.logout_rounded,
                      label: 'Sign Out',
                      destructive: true,
                      onTap: () => _signOut(context)),
                ],
              ),
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final bool highlight;
  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight ? kRed : kCard,
        borderRadius: BorderRadius.circular(18),
        border: highlight
            ? null
            : Border.all(color: kBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon,
              size: 18,
              color: highlight ? Colors.white70 : Colors.white38),
          const SizedBox(height: 10),
          Text(value,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: kW,
                height: 1,
                letterSpacing: -0.5,
              )),
          const SizedBox(height: 3),
          Text(label,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: highlight
                      ? Colors.white70
                      : Colors.white38)),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool destructive;
  final VoidCallback? onTap;
  const _SettingsRow({
    required this.icon,
    required this.label,
    this.destructive = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = destructive ? kRed : Colors.white70;
    return GestureDetector(
      onTap: onTap ?? () {},
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 14),
            Text(label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: color,
                )),
            const Spacer(),
            if (!destructive)
              const Icon(Icons.chevron_right_rounded,
                  size: 18, color: Colors.white24),
          ],
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, color: Color(0xFF252525), indent: 48);
}
