// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/enums/enums.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:google_fonts/google_fonts.dart';

const _kWelcomePainting =
    'https://envision-coach.vercel.app/images/welcome-painting.jpg';
const _kWelcomeLogo =
    'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/envision-8wd5is/assets/wb945eu7k2ly/Three_Orange_Slashes_Logo.png';

/// Welcome / sign-in landing: painting background, serif headline, Apple +
/// Google buttons, and a small email circle (top right) for testing.
///
/// Auth itself is done by the three action parameters.
class EnvisionWelcome extends StatefulWidget {
  const EnvisionWelcome({
    super.key,
    this.width,
    this.height,
    this.onApple,
    this.onGoogle,
    this.onEmail,
  });

  final double? width;
  final double? height;
  final Future Function()? onApple;
  final Future Function()? onGoogle;
  final Future Function()? onEmail;

  @override
  State<EnvisionWelcome> createState() => _EnvisionWelcomeState();
}

class _EnvisionWelcomeState extends State<EnvisionWelcome> {
  String? _busy;

  Future<void> _run(String key, Future Function()? f) async {
    if (_busy != null || f == null) return;
    setState(() => _busy = key);
    try {
      await f();
    } catch (_) {}
    if (mounted) setState(() => _busy = null);
  }

  Widget _backdrop() {
    const fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1B4FB8), Color(0xFF0B1F52)]),
      ),
    );
    return Image.network(
      _kWelcomePainting,
      fit: BoxFit.fill,
      gaplessPlayback: true,
      loadingBuilder: (c, child, p) => p == null ? child : fallback,
      errorBuilder: (_, __, ___) => fallback,
    );
  }

  Widget _emailCircle() {
    return Semantics(
      button: true,
      label: 'Sign in with email',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _run('email', widget.onEmail),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0x33FFFFFF),
            border: Border.all(color: const Color(0x80FFFFFF)),
          ),
          child: _busy == 'email'
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.mail_outline, color: Colors.white, size: 21),
        ),
      ),
    );
  }

  Widget _button(
      {required String label,
      required Widget icon,
      required VoidCallback onTap,
      required bool filled,
      required bool busy}) {
    final fg = filled ? const Color(0xFF0B0B0B) : Colors.white;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            color: filled ? const Color(0xFFF4F4F6) : const Color(0x2E000000),
            borderRadius: BorderRadius.circular(29),
            border: filled ? null : Border.all(color: Colors.white, width: 1.3),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (busy)
              SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: fg))
            else
              icon,
            const SizedBox(width: 12),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                      fontSize: 18, fontWeight: FontWeight.w600, color: fg)),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    final serif = GoogleFonts.playfairDisplay(
        fontSize: 54,
        height: 1.02,
        fontWeight: FontWeight.w500,
        color: Colors.white,
        letterSpacing: -0.5);
    return SizedBox(
      width: widget.width ?? double.infinity,
      height: widget.height ?? double.infinity,
      child: Stack(fit: StackFit.expand, children: [
        _backdrop(),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x00000000),
                Color(0x00000000),
                Color(0x66061436),
                Color(0xD9061436)
              ],
              stops: [0.0, 0.52, 0.78, 1.0],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(24, pad.top + 14, 24, pad.bottom + 22),
          child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: IntrinsicHeight(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Row(children: [
                              Image.network(_kWelcomeLogo,
                                  height: 52,
                                  errorBuilder: (_, __, ___) => const Icon(
                                      Icons.bolt,
                                      color: Color(0xFFFF6500),
                                      size: 40)),
                              const Spacer(),
                              _emailCircle(),
                            ]),
                            const Spacer(),
                            Text.rich(TextSpan(style: serif, children: [
                              const TextSpan(text: 'Become who\nyou '),
                              TextSpan(
                                  text: 'envision',
                                  style: serif.copyWith(
                                      fontStyle: FontStyle.italic)),
                              const TextSpan(text: '.'),
                            ])),
                            const SizedBox(height: 14),
                            Text(
                                'Train, fuel, and progress with\nyour coach \u2014 all in one place.',
                                style: GoogleFonts.inter(
                                    fontSize: 18,
                                    height: 1.3,
                                    color: const Color(0xF2FFFFFF))),
                            const SizedBox(height: 26),
                            _button(
                              label: 'Continue with Apple',
                              icon: const Icon(Icons.apple,
                                  color: Color(0xFF0B0B0B), size: 28),
                              onTap: () => _run('apple', widget.onApple),
                              filled: true,
                              busy: _busy == 'apple',
                            ),
                            const SizedBox(height: 14),
                            _button(
                              label: 'Continue with Google',
                              icon: const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child:
                                      CustomPaint(painter: _GoogleGPainter())),
                              onTap: () => _run('google', widget.onGoogle),
                              filled: false,
                              busy: _busy == 'google',
                            ),
                          ])),
                    ),
                  )),
        ),
      ]),
    );
  }
}

/// The official four-colour Google "G", drawn in code so it never depends on a network image (gstatic sends no CORS header, so it fails on web).
class _GoogleGPainter extends CustomPainter {
  const _GoogleGPainter();

  static const _paths = <List<Object>>[
    [
      0xFFEA4335,
      'M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z'
    ],
    [
      0xFF4285F4,
      'M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z'
    ],
    [
      0xFFFBBC05,
      'M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z'
    ],
    [
      0xFF34A853,
      'M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z'
    ],
  ];

  static Path _parse(String d) {
    final path = Path();
    final tokens = RegExp(r'[a-zA-Z]|-?(?:\d+\.?\d*|\.\d+)')
        .allMatches(d)
        .map((m) => m.group(0)!)
        .toList();
    var i = 0;
    var cmd = 'M';
    double x = 0, y = 0, cx = 0, cy = 0;
    double n() => double.parse(tokens[i++]);
    bool isCmd(String t) => RegExp(r'[a-zA-Z]').hasMatch(t);
    while (i < tokens.length) {
      if (isCmd(tokens[i])) cmd = tokens[i++];
      final rel = cmd == cmd.toLowerCase();
      switch (cmd.toUpperCase()) {
        case 'M':
          final nx = n() + (rel ? x : 0), ny = n() + (rel ? y : 0);
          path.moveTo(nx, ny);
          x = nx;
          y = ny;
          cmd = rel ? 'l' : 'L';
          break;
        case 'L':
          final nx = n() + (rel ? x : 0), ny = n() + (rel ? y : 0);
          path.lineTo(nx, ny);
          x = nx;
          y = ny;
          break;
        case 'H':
          x = n() + (rel ? x : 0);
          path.lineTo(x, y);
          break;
        case 'V':
          y = n() + (rel ? y : 0);
          path.lineTo(x, y);
          break;
        case 'C':
          final x1 = n() + (rel ? x : 0), y1 = n() + (rel ? y : 0);
          final x2 = n() + (rel ? x : 0), y2 = n() + (rel ? y : 0);
          final nx = n() + (rel ? x : 0), ny = n() + (rel ? y : 0);
          path.cubicTo(x1, y1, x2, y2, nx, ny);
          cx = x2;
          cy = y2;
          x = nx;
          y = ny;
          break;
        case 'S':
          final x1 = 2 * x - cx, y1 = 2 * y - cy;
          final x2 = n() + (rel ? x : 0), y2 = n() + (rel ? y : 0);
          final nx = n() + (rel ? x : 0), ny = n() + (rel ? y : 0);
          path.cubicTo(x1, y1, x2, y2, nx, ny);
          cx = x2;
          cy = y2;
          x = nx;
          y = ny;
          break;
        case 'Z':
          path.close();
          break;
        default:
          return path;
      }
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 48, size.height / 48);
    for (final p in _paths) {
      canvas.drawPath(
          _parse(p[1] as String),
          Paint()
            ..color = Color(p[0] as int)
            ..style = PaintingStyle.fill
            ..isAntiAlias = true);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
