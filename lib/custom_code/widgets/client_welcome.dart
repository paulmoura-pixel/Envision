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

// Set your widget name, define your parameter, and then add the
// boilerplate code using the `</>` button on the right!
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Client onboarding complete: full-bleed photo, "You're in." and one button into the app.
/// The page's action on onContinue navigates to EnvisionDashboard.
class ClientWelcome extends StatefulWidget {
  const ClientWelcome({
    super.key,
    this.width,
    this.height,
    this.imageUrl,
    this.onContinue,
  });

  final double? width;
  final double? height;

  /// The background photo. Empty shows the dark backdrop only.
  final String? imageUrl;
  final Future Function()? onContinue;

  @override
  State<ClientWelcome> createState() => _ClientWelcomeState();
}

const Color _wOrange = Color(0xFFFF6500);
const String _wLogo =
    'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/envision-8wd5is/assets/wb945eu7k2ly/Three_Orange_Slashes_Logo.png';

class _ClientWelcomeState extends State<ClientWelcome>
    with SingleTickerProviderStateMixin {
  late final AnimationController _in = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..forward();
  bool _busy = false;

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (_busy) return;
    HapticFeedback.mediumImpact();
    setState(() => _busy = true);
    try {
      await widget.onContinue?.call();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  TextStyle _serif(double size, {double height = 1.02}) =>
      GoogleFonts.playfairDisplay(
          fontSize: size,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w500,
          color: Colors.white,
          height: height,
          letterSpacing: -0.8,
          fontFeatures: const [FontFeature.liningFigures()]);

  Widget _fade(double from, Widget child) {
    final a = CurvedAnimation(
        parent: _in,
        curve:
            Interval(from, (from + 0.55).clamp(0, 1), curve: Curves.easeOut));
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
          position:
              Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(a),
          child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final url = (widget.imageUrl ?? '').trim();
    final w = widget.width ?? mq.size.width;
    // Headline scales with the screen width (the mockup is 390 pt wide) and stays inside narrow phones.
    final k = (w / 390).clamp(0.82, 1.15) * (mq.size.height < 640 ? 0.9 : 1.0);
    final short = mq.size.height < 640;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: SizedBox(
        width: widget.width ?? double.infinity,
        height: widget.height ?? double.infinity,
        child: ColoredBox(
          color: const Color(0xFF0E0F0E),
          child: Stack(fit: StackFit.expand, children: [
            if (url.startsWith('http'))
              Image.network(url,
                  fit: BoxFit.cover,
                  alignment: const Alignment(-0.2, 0),
                  gaplessPlayback: true,
                  frameBuilder: (_, child, frame, sync) => sync
                      ? child
                      : AnimatedOpacity(
                          opacity: frame == null ? 0 : 1,
                          duration: const Duration(milliseconds: 400),
                          child: child),
                  errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            // Darkens the lower half so the copy always reads, whatever the photo.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.42, 0.72, 1],
                  colors: [
                    Color(0x14000000),
                    Color(0x1F000000),
                    Color(0xB3000000),
                    Color(0xF20B0C0B),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Semantics(
                        label: 'Envision',
                        image: true,
                        child: Image.network(_wLogo,
                            height: 40,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox(height: 40)),
                      ),
                    ),
                    const Spacer(),
                    _fade(
                      0,
                      Semantics(
                        header: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('You’re in.', style: _serif(62 * k)),
                            const SizedBox(height: 2),
                            Text('Time to CHANGE\nyour life.',
                                style: _serif(42 * k, height: 1.04)),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: short ? 10 : 16),
                    _fade(
                      0.2,
                      const Text(
                        'Your profile is complete. Your coach is ready, and your plan is set. Let’s get to work.',
                        style: TextStyle(
                            fontFamily: 'Geist',
                            fontSize: 17,
                            height: 1.45,
                            color: Colors.white),
                      ),
                    ),
                    SizedBox(height: short ? 18 : 28),
                    _fade(
                      0.35,
                      Semantics(
                        button: true,
                        label: 'Go to Envision',
                        excludeSemantics: true,
                        onTap: _busy ? null : _go,
                        child: GestureDetector(
                          onTap: _busy ? null : _go,
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 150),
                            opacity: _busy ? 0.7 : 1,
                            child: Container(
                              height: 56,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  color: _wOrange,
                                  borderRadius: BorderRadius.circular(28)),
                              child: _busy
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                          color: Colors.white))
                                  : const Text('Go to Envision',
                                      style: TextStyle(
                                          fontFamily: 'Geist',
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: short ? 2 : 8),
                  ],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
