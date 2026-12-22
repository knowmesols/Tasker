import 'dart:async';
import 'package:flutter/material.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/common.dart';

bool _validEmail(String e) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e.trim());

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 64});
  @override
  Widget build(BuildContext context) => Image.asset('assets/app_logo.png', width: size, height: size);
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashState();
}

class _SplashState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  Timer? t;
  @override
  void initState() {
    super.initState();
    t = Timer(const Duration(milliseconds: 2000), () {
      if (!mounted) return;
      final next = store.loggedIn ? '/home' : (store.onboarded ? '/login' : '/welcome');
      Navigator.of(context).pushReplacementNamed(next);
    });
  }

  @override
  void dispose() {
    t?.cancel();
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: ctl, curve: Curves.easeOutBack);
    return Scaffold(
      backgroundColor: C.primary,
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: Center(
              child: FadeTransition(
                opacity: CurvedAnimation(parent: ctl, curve: Curves.easeIn),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.6, end: 1).animate(a),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const AppLogo(size: 120),
                    const SizedBox(height: 20),
                    Text('Tasker', style: ts(32, w: FontWeight.w700, color: Colors.white)),
                    const SizedBox(height: 6),
                    Text('Task Management & To-Do List', style: ts(13, color: Colors.white70)),
                  ]),
                ),
              ),
            ),
          ),
          Padding(padding: const EdgeInsets.only(bottom: 28), child: Text('KnowMe Sols', style: ts(13, w: FontWeight.w500, color: Colors.white70))),
        ]),
      ),
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Screen(
      back: false,
      scroll: false,
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
      body: Column(children: [
        const SizedBox(height: 16),
        Expanded(flex: 5, child: Image.asset('assets/illustration.jpg', fit: BoxFit.contain, color: Colors.white, colorBlendMode: BlendMode.multiply)),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const AppLogo(size: 28),
          const SizedBox(width: 8),
          Text('Tasker', style: ts(18, w: FontWeight.w700, color: C.primary)),
        ]),
        gap12,
        Text('Task Management &\nTo-Do List', textAlign: TextAlign.center, style: ts(22, w: FontWeight.w600, h: 1.3)),
        gap8,
        Text('This productive tool is designed to help you better manage your task project-wise conveniently!',
            textAlign: TextAlign.center, style: ts(13, color: C.grey, h: 1.5)),
        const Spacer(),
        PrimaryBtn("Let's Start", onTap: () => go(context, '/onboarding')),
        gap16,
        Text('KnowMe Sols', style: ts(12, w: FontWeight.w500, color: C.grey)),
      ]),
    );
  }
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingState();
}

class _OnboardingState extends State<OnboardingScreen> {
  int i = 0;
  static const slides = [
    ['Plan your projects', 'Create projects, group tasks and set dates in one place.', 'check'],
    ['Share files with your team', 'Upload documents and choose who can view or edit them.', 'upload'],
    ['Stay on track', "Get reminders and see today's progress at a glance.", 'clock'],
  ];
  IconData _icon(String k) => k == 'check' ? Icons.check_rounded : k == 'upload' ? Icons.upload_rounded : Icons.access_time_rounded;

  void _finish() {
    store.update(() => store.onboarded = true);
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final s = slides[i];
    return Screen(
      back: false,
      scroll: false,
      body: Column(children: [
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 180, height: 180,
              decoration: const BoxDecoration(color: C.light, shape: BoxShape.circle),
              child: Center(
                child: Container(
                  width: 112, height: 112,
                  decoration: BoxDecoration(color: C.primary, borderRadius: BorderRadius.circular(36)),
                  child: Icon(_icon(s[2]), color: Colors.white, size: 56),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(s[0], textAlign: TextAlign.center, style: ts(24, w: FontWeight.w600, h: 1.3)),
            gap12,
            Text(s[1], textAlign: TextAlign.center, style: ts(14, color: C.grey, h: 1.5)),
            const SizedBox(height: 20),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var k = 0; k < slides.length; k++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: k == i ? 24 : 8, height: 8,
                  decoration: BoxDecoration(color: k == i ? C.primary : const Color(0xFF9FD3D8), borderRadius: BorderRadius.circular(4)),
                ),
            ]),
          ]),
        ),
        PrimaryBtn(i == 2 ? 'Get started' : 'Next', onTap: () => i == 2 ? _finish() : setState(() => i++)),
        TextButton(onPressed: _finish, child: Text('Skip', style: ts(13, w: FontWeight.w500, color: C.dark))),
      ]),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final email = TextEditingController();
  final pass = TextEditingController();
  String? error;
  bool busy = false;

  Future<void> _login() async {
    if (!_validEmail(email.text) || pass.text.length < 6) {
      setState(() => error = 'Enter a valid email and a password of at least 6 characters.');
      return;
    }
    setState(() { busy = true; error = null; });
    final err = await store.login(email.text, pass.text);
    if (!mounted) return;
    if (err != null) {
      setState(() { busy = false; error = err; });
      return;
    }
    Navigator.of(context).pushNamedAndRemoveUntil('/loading', (r) => false);
  }

  Future<void> _socialSignIn(String provider) async {
    if (provider != 'Google') {
      setState(() => error = 'Microsoft sign-in is not set up yet. Use Google or email.');
      return;
    }
    setState(() { busy = true; error = null; });
    final err = await store.googleSignIn();
    if (!mounted) return;
    if (err != null) {
      setState(() { busy = false; error = err == 'cancelled' ? null : err; });
      return;
    }
    Navigator.of(context).pushNamedAndRemoveUntil('/loading', (r) => false);
  }

  Widget _social(String label, Widget icon) => Expanded(
        child: SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: C.border),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => _socialSignIn(label),
            icon: icon,
            label: Text(label, style: ts(13, w: FontWeight.w500)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Screen(
      title: '',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 8),
        Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: C.primary, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.check_rounded, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Text('Tasker', style: ts(24, w: FontWeight.w700, color: C.dark)),
        ]),
        gap20,
        const AppLogo(size: 48),
        gap12,
        Text('Welcome back', style: ts(26, w: FontWeight.w600)),
        const SizedBox(height: 6),
        Text("Log in to see today's tasks and your team's files.", style: ts(14, color: C.grey, h: 1.5)),
        gap20,
        Field('Email', email, hint: 'you@example.com', keyboard: TextInputType.emailAddress),
        gap16,
        PwField('Password', pass, hint: 'Enter your password', password: true),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(onPressed: () => go(context, '/forgot'), child: Text('Forgot password?', style: ts(13, w: FontWeight.w500, color: C.dark))),
        ),
        if (error != null) ...[ErrorBanner(error!), gap12],
        PrimaryBtn(busy ? 'Please wait...' : 'Log in', onTap: busy ? null : _login),
        gap20,
        Row(children: [
          const Expanded(child: Divider(color: C.border)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('or continue with', style: ts(12, color: C.grey))),
          const Expanded(child: Divider(color: C.border)),
        ]),
        gap16,
        Row(children: [
          _social('Google', const _GoogleG()),
          const SizedBox(width: 12),
          _social('Microsoft', const _MsLogo()),
        ]),
        gap20,
        Center(
          child: GestureDetector(
            onTap: () => go(context, '/register'),
            child: Text.rich(TextSpan(text: 'New to Tasker? ', style: ts(13, color: C.grey), children: [
              TextSpan(text: 'Create an account', style: ts(13, w: FontWeight.w600, color: C.dark)),
            ])),
          ),
        ),
      ]),
    );
  }
}

class _GoogleG extends StatelessWidget {
  const _GoogleG();
  @override
  Widget build(BuildContext context) => SizedBox(width: 20, height: 20, child: CustomPaint(painter: _GPainter()));
}

class _GPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(2, 2, size.width - 4, size.height - 4);
    Paint p(Color c) => Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = 3.4;
    canvas.drawArc(r, -0.78, 1.57, false, p(const Color(0xFFEA4335)));
    canvas.drawArc(r, 0.79, 1.57, false, p(const Color(0xFF34A853)));
    canvas.drawArc(r, 2.36, 0.8, false, p(const Color(0xFFFBBC05)));
    canvas.drawArc(r, -2.3, 1.6, false, p(const Color(0xFFEA4335)));
    canvas.drawArc(r, 0.0, 0.8, false, p(const Color(0xFF4285F4)));
    canvas.drawLine(Offset(size.width / 2, size.height / 2), Offset(size.width - 1, size.height / 2), Paint()..color = const Color(0xFF4285F4)..strokeWidth = 3.4);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MsLogo extends StatelessWidget {
  const _MsLogo();
  @override
  Widget build(BuildContext context) {
    Widget sq(Color c) => Container(width: 9, height: 9, color: c);
    return SizedBox(
      width: 20, height: 20,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [sq(const Color(0xFFF25022)), const SizedBox(width: 2), sq(const Color(0xFF7FBA00))]),
        const SizedBox(height: 2),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [sq(const Color(0xFF00A4EF)), const SizedBox(width: 2), sq(const Color(0xFFFFB900))]),
      ]),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterState();
}

class _RegisterState extends State<RegisterScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final pass = TextEditingController();
  bool agree = false;
  String? error;

  String get strength {
    final p = pass.text;
    if (p.isEmpty) return '';
    if (p.length < 8) return 'Weak';
    return RegExp(r'[0-9]').hasMatch(p) && RegExp(r'[A-Z]').hasMatch(p) ? 'Strong' : 'Fair';
  }

  bool busy = false;

  Future<void> _submit() async {
    String? err;
    if (name.text.trim().length < 2) {
      err = 'Enter your full name.';
    } else if (!_validEmail(email.text)) {
      err = 'Enter a valid email address.';
    } else if (pass.text.length < 8) {
      err = 'Password must be at least 8 characters.';
    } else if (!agree) {
      err = 'Accept the terms to continue.';
    }
    if (err != null) {
      setState(() => error = err);
      return;
    }
    setState(() { busy = true; error = null; });
    final regErr = await store.register(name.text, email.text, pass.text);
    if (!mounted) return;
    if (regErr != null) {
      setState(() { busy = false; error = regErr; });
      return;
    }
    Navigator.of(context).pushNamedAndRemoveUntil('/loading', (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final s = strength;
    final bars = s == 'Strong' ? 3 : s == 'Fair' ? 2 : s == 'Weak' ? 1 : 0;
    return Screen(
      title: '',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const AppLogo(size: 48),
        gap12,
        Text('Create account', style: ts(26, w: FontWeight.w600)),
        const SizedBox(height: 6),
        Text('Plan projects and share files with your team.', style: ts(14, color: C.grey, h: 1.5)),
        gap20,
        Field('Full name', name, hint: 'Livia Vaccaro'),
        gap16,
        Field('Email', email, hint: 'you@example.com', keyboard: TextInputType.emailAddress),
        gap16,
        PwField('Password', pass, hint: 'At least 8 characters', password: true, onChanged: (_) => setState(() {})),
        gap8,
        Row(children: [
          for (var k = 0; k < 3; k++)
            Expanded(child: Container(height: 4, margin: const EdgeInsets.only(right: 6), decoration: BoxDecoration(color: k < bars ? C.icon : const Color(0xFFD6E8EA), borderRadius: BorderRadius.circular(2)))),
          SizedBox(width: 50, child: Text(s, textAlign: TextAlign.right, style: ts(11, color: C.grey))),
        ]),
        gap12,
        InkWell(
          onTap: () => setState(() => agree = !agree),
          child: Row(children: [
            Container(
              width: 22, height: 22,
              decoration: BoxDecoration(color: agree ? C.primary : Colors.white, border: Border.all(color: C.primary, width: 2), borderRadius: BorderRadius.circular(7)),
              child: agree ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : null,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text('I agree to the Terms of Service and Privacy Policy', style: ts(12, color: C.text2, h: 1.4))),
          ]),
        ),
        gap16,
        if (error != null) ...[ErrorBanner(error!), gap12],
        PrimaryBtn(busy ? 'Please wait...' : 'Sign up', onTap: busy ? null : _submit),
        gap16,
        Center(
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Text.rich(TextSpan(text: 'Already have an account? ', style: ts(13, color: C.grey), children: [
              TextSpan(text: 'Log in', style: ts(13, w: FontWeight.w600, color: C.dark)),
            ])),
          ),
        ),
      ]),
    );
  }
}

class ForgotScreen extends StatefulWidget {
  const ForgotScreen({super.key});
  @override
  State<ForgotScreen> createState() => _ForgotState();
}

class _ForgotState extends State<ForgotScreen> {
  final email = TextEditingController();
  bool sent = false;
  String? error;

  @override
  Widget build(BuildContext context) {
    return Screen(
      title: '',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(color: C.light, borderRadius: BorderRadius.circular(24)),
          child: const Icon(Icons.mail_outline_rounded, color: C.primary, size: 34),
        ),
        gap20,
        Text(sent ? 'Check your email' : 'Forgot password?', style: ts(26, w: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(
          sent ? 'We sent a reset link to ${email.text.trim()}. Check your spam folder if you do not see it.' : 'Enter the email you signed up with and we will send you a link to reset it.',
          style: ts(14, color: C.grey, h: 1.5),
        ),
        gap20,
        if (!sent) ...[
          Field('Email', email, hint: 'you@example.com', keyboard: TextInputType.emailAddress),
          gap16,
          if (error != null) ...[ErrorBanner(error!), gap12],
          PrimaryBtn('Send reset link', onTap: () async {
            if (email.text.trim().isEmpty) {
              setState(() => error = 'Enter your email address.');
            } else if (!_validEmail(email.text)) {
              setState(() => error = 'That does not look like a valid email.');
            } else {
              final err = await store.sendReset(email.text);
              if (!mounted) return;
              setState(() { sent = err == null; error = err; });
            }
          }),
        ] else ...[
          PrimaryBtn('Back to log in', onTap: () => Navigator.of(context).pop()),
          Center(child: TextButton(onPressed: () => setState(() => sent = false), child: Text('Use a different email', style: ts(13, w: FontWeight.w500, color: C.dark)))),
        ],
      ]),
    );
  }
}

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});
  @override
  State<LoadingScreen> createState() => _LoadingState();
}

class _LoadingState extends State<LoadingScreen> {
  Timer? t, slow;
  bool slowShown = false;
  @override
  void initState() {
    super.initState();
    t = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) Navigator.of(context).pushNamedAndRemoveUntil('/home', (r) => false);
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  Widget _sk(double w, double h) => Container(width: w, height: h, decoration: BoxDecoration(color: C.light, borderRadius: BorderRadius.circular(10)));

  @override
  Widget build(BuildContext context) {
    return Screen(
      back: false,
      scroll: false,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 46, height: 46, decoration: const BoxDecoration(color: C.light, shape: BoxShape.circle)),
          const SizedBox(width: 14),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_sk(70, 11), const SizedBox(height: 6), _sk(130, 16)]),
        ]),
        gap20,
        Container(height: 146, decoration: BoxDecoration(color: C.light, borderRadius: BorderRadius.circular(24))),
        gap20,
        _sk(110, 17),
        gap16,
        for (var i = 0; i < 3; i++) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: softShadow()),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_sk(120, 11), const SizedBox(height: 10), _sk(220, 15), const SizedBox(height: 10), _sk(80, 11)]),
          ),
          gap12,
        ],
        const Spacer(),
        Center(child: Text('Loading your tasks…', style: ts(12, color: C.grey))),
        Center(child: TextButton(onPressed: () => go(context, '/offline'), child: Text('Taking too long? See connection error', style: ts(12, w: FontWeight.w500, color: C.dark)))),
      ]),
    );
  }
}
