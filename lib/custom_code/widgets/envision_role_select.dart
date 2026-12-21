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

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

/* Coach or Client: the branch before either onboarding. Saves role, onboardingStep and onboardingComplete on the user, as before. */
const _rsOrange = Color(0xFFFF6500);
const _rsInk = Color(0xFF0B0B0B);
const _rsGray = Color(0xFF6B6B73);
const _rsRed = Color(0xFFB93A32);
const _rsPaper = Color(0xFFFFFDFA);
const _rsAssets =
    'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/envision-8wd5is/assets';

class EnvisionRoleSelect extends StatefulWidget {
  const EnvisionRoleSelect({super.key, this.width, this.height});
  final double? width;
  final double? height;
  @override
  State<EnvisionRoleSelect> createState() => _EnvisionRoleSelectState();
}

class _EnvisionRoleSelectState extends State<EnvisionRoleSelect> {
  String? _role;
  bool _busy = false;
  String? _error;

  Duration get _ms => MediaQuery.of(context).disableAnimations
      ? Duration.zero
      : const Duration(milliseconds: 220);

  TextStyle _sans(double size, Color color,
          [FontWeight weight = FontWeight.w400]) =>
      TextStyle(
          fontFamily: 'Geist',
          fontSize: size,
          color: color,
          fontWeight: weight,
          height: 1.35);

  TextStyle _serif(double size, Color color) => GoogleFonts.playfairDisplay(
      fontSize: size,
      fontWeight: FontWeight.w600,
      color: color,
      height: 1.14,
      letterSpacing: -0.3);

  void _pick(String role) {
    if (_busy || _role == role) return;
    HapticFeedback.selectionClick();
    setState(() {
      _role = role;
      _error = null;
    });
  }

  Future<void> _continue() async {
    final role = _role;
    if (role == null || _busy) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _error = "You're signed out. Go back and log in again.");
      return;
    }
    final coach = role == 'coach';
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
        'role': role,
        'onboardingStep': coach ? 'CoachSetup' : 'ClientJoin',
        'onboardingComplete': false,
      }).timeout(const Duration(seconds: 15));
      if (!mounted) return;
      if (coach) {
        unawaited(context.pushNamed('EnvisionCoachPro'));
      } else {
        context.goNamed('ClientJoin');
      }
    } catch (e) {
      final code = e is FirebaseException ? e.code : '';
      debugPrint('Account type could not be saved: $code');
      if (!mounted) return;
      setState(() => _error = e is TimeoutException ||
              code == 'unavailable' ||
              code == 'deadline-exceeded'
          ? "We couldn't save your choice. Check your connection and try again."
          : code == 'permission-denied' || code == 'unauthenticated'
              ? "We couldn't save your choice because your sign-in has expired. Go back and log in again."
              : "We couldn't save your choice. Try again, and contact support if it keeps happening.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /* Back leaves sign-up: the account is kept, so logging in again returns here. */
  Future<void> _back() async {
    if (_busy) return;
    final router = GoRouter.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      router.prepareAuthEvent();
      await FirebaseAuth.instance.signOut();
      router.clearRedirectLocation();
      router.goNamed('BEnvisionWelcomePro');
    } catch (e) {
      debugPrint('Sign out from the role screen failed: ${e.runtimeType}');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error =
            "We couldn't sign you out, so you're still signed in. Close the app, open it again, then tap Back.";
      });
    }
  }

  Widget _header() => SizedBox(
        height: 52,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Semantics(
              label: 'Envision',
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    /* The logo file has wide clear margins, so it is scaled past its box. */
                    child: OverflowBox(
                      minWidth: 0,
                      minHeight: 0,
                      maxWidth: 120,
                      maxHeight: 58,
                      child: Image.asset(
                        'assets/images/Three_Orange_Slashes_Logo.png',
                        height: 58,
                        errorBuilder: (_, __, ___) => Image.network(
                            '$_rsAssets/wb945eu7k2ly/Three_Orange_Slashes_Logo.png',
                            height: 58,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('Envision',
                      style: GoogleFonts.manrope(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: _rsInk)),
                ],
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Transform.translate(
                offset: const Offset(-12, 0),
                child: IconButton(
                  onPressed: _busy ? null : _back,
                  tooltip: 'Back to the welcome page',
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: _rsInk, size: 21),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _card(
      String role, String title, String text, String image, double minHeight) {
    final on = _role == role;
    return Semantics(
      button: true,
      selected: on,
      inMutuallyExclusiveGroup: true,
      label: '$title. $text',
      excludeSemantics: true,
      onTap: _busy ? null : () => _pick(role),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _pick(role),
        child: AnimatedContainer(
          duration: _ms,
          curve: Curves.easeOut,
          constraints: BoxConstraints(minHeight: minHeight),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
              color: const Color(0xFF2A2725),
              borderRadius: BorderRadius.circular(22)),
          foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                  width: 2.5,
                  color: on ? _rsOrange : _rsOrange.withOpacity(0))),
          child: Stack(
            alignment: Alignment.bottomLeft,
            children: [
              Positioned.fill(
                child: Image.network(image,
                    fit: BoxFit.cover,
                    cacheWidth: 1200,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0, 0.4, 1],
                      colors: [
                        Color(0x1F000000),
                        Color(0x33000000),
                        Color(0xC7000000)
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 16,
                right: 16,
                child: AnimatedContainer(
                  duration: _ms,
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: on ? _rsOrange : _rsOrange.withOpacity(0),
                      border: Border.all(
                          width: 1.8, color: on ? _rsOrange : Colors.white)),
                  child: AnimatedOpacity(
                    duration: _ms,
                    opacity: on ? 1 : 0,
                    child: const Icon(Icons.check_rounded,
                        color: Colors.white, size: 18),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 56, 18, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: _serif(28, Colors.white)),
                    const SizedBox(height: 4),
                    Text(text, style: _sans(15, Colors.white)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _button() {
    final ready = _role != null;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: ready && !_busy ? _continue : null,
        style: ButtonStyle(
          elevation: WidgetStateProperty.all(0),
          animationDuration: _ms,
          backgroundColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.pressed)
                  ? const Color(0xFFE25900)
                  : ready
                      ? _rsOrange
                      : const Color(0xFFFFB37F)),
          foregroundColor: WidgetStateProperty.all(Colors.white),
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          shape: WidgetStateProperty.all(const StadiumBorder()),
        ),
        child: _busy
            ? Semantics(
                label: 'Please wait',
                child: const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.2, color: Colors.white)))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Continue',
                      style: _sans(17, Colors.white, FontWeight.w600)),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded,
                      size: 19, color: Colors.white),
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: Container(
        width: widget.width,
        height: widget.height,
        color: _rsPaper,
        child: SafeArea(
          minimum: const EdgeInsets.only(bottom: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(),
                    Expanded(
                      child: LayoutBuilder(builder: (context, box) {
                        final tall =
                            ((box.maxHeight - 190) / 2).clamp(168.0, 300.0);
                        return SingleChildScrollView(
                          padding: const EdgeInsets.only(top: 22, bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Semantics(
                                header: true,
                                child: Text('How will you use Envision?',
                                    style: _serif(34, _rsInk)),
                              ),
                              const SizedBox(height: 12),
                              Text('Choose the account that best fits you.',
                                  style: _sans(16, _rsGray)),
                              const SizedBox(height: 24),
                              _card(
                                  'coach',
                                  'Coach',
                                  'Train clients, build programs, and track their progress.',
                                  '$_rsAssets/hx8mo1egxhny/jonathan-borba-R0y_bEUjiOM-unsplash.jpg',
                                  tall),
                              const SizedBox(height: 16),
                              _card(
                                  'client',
                                  'Client',
                                  'Join a coach, log workouts and nutrition, and track your progress.',
                                  '$_rsAssets/1i8uphw1mft8/mathias-reding-MiRyAuFhepg-unsplash.jpg',
                                  tall),
                            ],
                          ),
                        );
                      }),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Semantics(
                            liveRegion: true,
                            child: Text(_error!, style: _sans(14.5, _rsRed))),
                      ),
                    const SizedBox(height: 10),
                    _button(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
