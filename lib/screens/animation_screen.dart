import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'sign_in_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Exact animation as designed:
//
//   1. Cream screen with red "sorted." (inherited from splash via fade)
//   2. Two red panels slide in from top + bottom             [0.00 – 0.35]
//      → stop leaving a cream horizontal strip in the centre
//   3. Hold so the user reads the cream strip                [0.35 – 0.52]
//   4. Panels merge (gap closes) while text colour           [0.52 – 0.74]
//      morphs red → white  (text stays centred the whole time)
//   5. Hold on full-red screen with white logo               [0.74 – 0.88]
//   6. Sign-in slides up from below                          navigate
//
// Single AnimationController — no phase gaps, no hard switches.
// ─────────────────────────────────────────────────────────────────────────────
class AnimationScreen extends StatefulWidget {
  const AnimationScreen({super.key});

  @override
  State<AnimationScreen> createState() => _AnimationScreenState();
}

class _AnimationScreenState extends State<AnimationScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  // Phase 1 — panels slide in
  late final Animation<double> _slideIn;
  // Phase 2 — panels close the gap
  late final Animation<double> _merge;
  // Simultaneous with merge — text colour red → white
  late final Animation<double> _textMorph;

  static const Color kCream = Color(0xFFF0E8DE);
  static const Color kRed   = Color(0xFFCC4B4B);

  // 17 % of screen height = cream strip height
  static const double _gap = 0.17;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );

    _slideIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.00, 0.35, curve: Curves.easeOutCubic),
      ),
    );

    _merge = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.52, 0.74, curve: Curves.easeInOutCubic),
      ),
    );

    // Text morphs from red → white over exactly the same window as merge
    _textMorph = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.52, 0.74, curve: Curves.easeInOut),
      ),
    );

    _run();
  }

  Future<void> _run() async {
    await _ctrl.forward();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        // Both screens are the same red — crossfade is visually seamless.
        // All the "enter" motion happens inside SignInScreen itself.
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) => const SignInScreen(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;

    // Each panel fills (1 − gap) / 2 of the screen when fully slid in
    final panelH  = h * (1 - _gap) / 2;
    final halfGap = h * _gap / 2;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: kCream,
        body: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final s = _slideIn.value;   // 0 → 1  panels travel in
            final m = _merge.value;     // 0 → 1  gap closes
            final t = _textMorph.value; // 0 → 1  red → white

            // ── Panel edges ───────────────────────────────────────────
            // Top panel bottom edge: grows from 0 → panelH, then
            // continues to h/2 during merge
            final topEdge = panelH * s + halfGap * m;

            // Bottom panel top edge: shrinks from h → h-panelH, then
            // back to h/2 during merge
            final botEdge = h - panelH * s - halfGap * m;

            // Current text colour: interpolate red → white
            final textColor = Color.lerp(kRed, Colors.white, t)!;

            return Stack(
              children: [
                // ── Cream background (always underneath) ─────────────
                Container(color: kCream),

                // ── "sorted." — stays perfectly centred, never moves ──
                // Rendered between the background and the panels so it
                // shows through the gap and stays visible after merge.
                Center(
                  child: Text(
                    'sorted.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 52,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                      letterSpacing: -1.5,
                    ),
                  ),
                ),

                // ── Top red panel ─────────────────────────────────────
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: topEdge.clamp(0.0, h),
                  child: Container(color: kRed),
                ),

                // ── Bottom red panel ──────────────────────────────────
                Positioned(
                  top: botEdge.clamp(0.0, h),
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(color: kRed),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
