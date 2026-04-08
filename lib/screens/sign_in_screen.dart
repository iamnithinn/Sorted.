import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import 'sign_up_screen.dart';
import 'welcome_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  final _emailController    = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe      = false;
  bool _loading         = false;

  static const Color kRed = Color(0xFFCD4B4B);

  // ── Stagger helpers ────────────────────────────────────────────────────────
  // Each UI group gets its own fade + micro-drift, offset in time.
  // Controller runs for 1100 ms total.
  Animation<double> _fade(double s, double e) =>
      Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
            parent: _ctrl,
            curve: Interval(s, e, curve: Curves.easeOut)));

  Animation<Offset> _drift(double s, double e) =>
      Tween<Offset>(begin: const Offset(0, 0.055), end: Offset.zero).animate(
        CurvedAnimation(
            parent: _ctrl,
            curve: Interval(s, e, curve: Curves.easeOutCubic)));

  // Stagger map  (start, end) — 7 groups, each 60 % of total, offset by ~8 %
  late final _f0 = _fade(0.00, 0.50);  // logo + tagline
  late final _s0 = _drift(0.00, 0.50);
  late final _f1 = _fade(0.08, 0.55);  // "Sign in"
  late final _s1 = _drift(0.08, 0.55);
  late final _f2 = _fade(0.18, 0.62);  // email
  late final _s2 = _drift(0.18, 0.62);
  late final _f3 = _fade(0.26, 0.70);  // password
  late final _s3 = _drift(0.26, 0.70);
  late final _f4 = _fade(0.34, 0.76);  // remember / forgot
  late final _s4 = _drift(0.34, 0.76);
  late final _f5 = _fade(0.42, 0.82);  // login + social buttons
  late final _s5 = _drift(0.42, 0.82);
  late final _f6 = _fade(0.52, 0.90);  // sign up link
  late final _s6 = _drift(0.52, 0.90);

  Widget _wrap(Widget child, Animation<double> f, Animation<Offset> s) =>
      FadeTransition(opacity: f, child: SlideTransition(position: s, child: child));

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onLogin() async {
    final email    = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      _showError('Please enter your email and password.');
      return;
    }
    setState(() => _loading = true);
    try {
      await AuthService.instance.signIn(email, password);
      if (!mounted) return;
      final name = AuthService.instance.displayName;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 600),
          pageBuilder: (_, __, ___) => WelcomeScreen(userName: name),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    } catch (e) {
      if (mounted) _showError(_friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg,
            style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1A1A1A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  String _friendlyError(Object e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('email not confirmed'))   return 'Please confirm your email before signing in.';
    if (msg.contains('invalid login') || msg.contains('invalid credentials')) {
      return 'Incorrect email or password.';
    }
    if (msg.contains('network'))               return 'Network error. Check your connection.';
    // Surface the raw message in debug so you know exactly what Supabase returned
    assert(() {
      debugPrint('Auth error: $e');
      return true;
    }());
    return 'Sign-in failed: ${e.toString().split(']').last.trim()}';
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
      backgroundColor: kRed,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) => Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 48),

                // ── Logo + tagline ──────────────────────────────────────
                _wrap(
                  Column(children: [
                    Text('sorted.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 44, fontWeight: FontWeight.w700,
                          color: Colors.white, letterSpacing: -1.5,
                        )),
                    const SizedBox(height: 6),
                    Text('Say it, we\'ll remember',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14, fontWeight: FontWeight.w400,
                          color: Colors.white.withValues(alpha: 0.8),
                        )),
                  ]),
                  _f0, _s0,
                ),

                const SizedBox(height: 40),

                // ── "Sign in" title ─────────────────────────────────────
                _wrap(
                  Text('Sign in',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 26, fontWeight: FontWeight.w600,
                        color: Colors.white,
                      )),
                  _f1, _s1,
                ),

                const SizedBox(height: 28),

                // ── Email field ─────────────────────────────────────────
                _wrap(
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const _FieldLabel(label: 'Email'),
                    const SizedBox(height: 8),
                    _InputField(
                      controller: _emailController,
                      hint: 'example@email.com',
                      icon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                    ),
                  ]),
                  _f2, _s2,
                ),

                const SizedBox(height: 20),

                // ── Password field ──────────────────────────────────────
                _wrap(
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const _FieldLabel(label: 'Password'),
                    const SizedBox(height: 8),
                    _InputField(
                      controller: _passwordController,
                      hint: 'enter your password',
                      icon: Icons.lock_outline_rounded,
                      obscureText: _obscurePassword,
                      suffixIcon: GestureDetector(
                        onTap: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                        child: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: Colors.white54, size: 20,
                        ),
                      ),
                    ),
                  ]),
                  _f3, _s3,
                ),

                const SizedBox(height: 14),

                // ── Remember me + Forgot ────────────────────────────────
                _wrap(
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () =>
                            setState(() => _rememberMe = !_rememberMe),
                        child: Row(children: [
                          SizedBox(
                            width: 18, height: 18,
                            child: Checkbox(
                              value: _rememberMe,
                              onChanged: (v) =>
                                  setState(() => _rememberMe = v ?? false),
                              activeColor: Colors.white,
                              checkColor: kRed,
                              side: const BorderSide(
                                  color: Colors.white60, width: 1.5),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(3)),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text('Remember Me',
                              style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12, color: Colors.white70)),
                        ]),
                      ),
                      Text('Forgot Password?',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12, color: Colors.white70,
                            decoration: TextDecoration.underline,
                            decorationColor: Colors.white70,
                          )),
                    ],
                  ),
                  _f4, _s4,
                ),

                const SizedBox(height: 32),

                // ── Login + social buttons ──────────────────────────────
                _wrap(
                  Column(children: [
                    SizedBox(
                      width: double.infinity, height: 52,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _onLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1A1A1A),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30)),
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 20, height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor:
                                      AlwaysStoppedAnimation(Colors.white),
                                ))
                            : Text('Login',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16, fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                )),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SocialButton(
                        label: 'Sign in with Apple',
                        icon: Icons.apple_rounded,
                        onTap: () {}),
                    const SizedBox(height: 12),
                    _SocialButton(
                        label: 'Sign in with Google',
                        customIcon: const _GoogleIcon(),
                        onTap: () {}),
                  ]),
                  _f5, _s5,
                ),

                const SizedBox(height: 36),

                // ── Sign up link ────────────────────────────────────────
                _wrap(
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Don\'t have an account? ',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 13, color: Colors.white60)),
                      GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          PageRouteBuilder(
                            transitionDuration:
                                const Duration(milliseconds: 400),
                            pageBuilder: (_, __, ___) => const SignUpScreen(),
                            transitionsBuilder: (_, anim, __, child) =>
                                FadeTransition(opacity: anim, child: child),
                          ),
                        ),
                        child: Text('Sign up',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13, color: Colors.white,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                              decorationColor: Colors.white,
                            )),
                      ),
                    ],
                  ),
                  _f6, _s6,
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    ), // Scaffold
    ); // AnnotatedRegion
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  const _FieldLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final Widget? suffixIcon;

  const _InputField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: GoogleFonts.plusJakartaSans(
        color: Colors.white,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.plusJakartaSans(
          color: Colors.white38,
          fontSize: 14,
        ),
        prefixIcon: Icon(icon, color: Colors.white54, size: 18),
        suffixIcon: suffixIcon,
        filled: false,
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.white38, width: 1),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.white, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Widget? customIcon;
  final VoidCallback onTap;

  const _SocialButton({
    required this.label,
    this.icon,
    this.customIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF1A1A1A),
          backgroundColor: Colors.white,
          side: const BorderSide(color: Colors.white, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (customIcon != null)
              customIcon!
            else if (icon != null)
              Icon(icon, size: 20, color: const Color(0xFF1A1A1A)),
            const SizedBox(width: 10),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Google G icon — stroked arcs with the characteristic horizontal tab
class _GoogleIcon extends StatelessWidget {
  const _GoogleIcon();
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 20,
      child: CustomPaint(painter: _GooglePainter()),
    );
  }
}

class _GooglePainter extends CustomPainter {
  static const double _d = 3.14159265358979 / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final c    = Offset(size.width / 2, size.height / 2);
    final r    = size.width * 0.41;
    final sw   = size.width * 0.22;
    final rect = Rect.fromCircle(center: c, radius: r);

    final paint = Paint()
      ..style     = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.butt;

    // Four arc segments (clockwise). Gap is ≈ 40° centred on 0° (right).
    // Start: 20°, total arcs: 320°, gap: 40° (from 340° back to 20°).
    const segs = [
      (20.0,  165.0, Color(0xFF4285F4)),  // Blue
      (185.0,  82.0, Color(0xFF34A853)),  // Green
      (267.0,  50.0, Color(0xFFFBBC05)),  // Yellow
      (317.0,  23.0, Color(0xFFEA4335)),  // Red
    ];

    for (final (start, sweep, color) in segs) {
      paint.color = color;
      canvas.drawArc(rect, start * _d, sweep * _d, false, paint);
    }

    // Horizontal G-tab: blue bar at cy, from outer edge inward to ~50 %
    paint
      ..color     = const Color(0xFF4285F4)
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(
      Offset(c.dx + r * 0.08, c.dy),
      Offset(c.dx + r + sw * 0.5, c.dy),
      paint,
    );
  }

  @override
  bool shouldRepaint(_) => false;
}
