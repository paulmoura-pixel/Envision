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
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

/* Envision email login, sign-up and password reset. One widget, so switching keeps the email. */ const _auOrange =
    Color(0xFFFF6500);
const _auInk = Color(0xFF0B0B0B);
const _auGray = Color(0xFF6B6B73);
const _auLine = Color(0xFFDEDBD6);
const _auRed = Color(0xFFB93A32);
const _auGreen = Color(0xFF15803D);
const _auPaper = Color(0xFFFFFDFA);
/* Add the real web addresses to show the legal line on sign-up. */ const _auTermsUrl =
    '';
const _auPrivacyUrl = '';
/* Sign-up password rules. Keep these in step with the Firebase password policy. */ final _auRules =
    <(String, bool Function(String))>[
  ('At least 8 characters', (p) => p.length >= 8),
];
String? _auEmailProblem(String raw) {
  final v = raw.trim();
  if (v.isEmpty) return 'Enter your email address.';
  return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v)
      ? null
      : 'Enter a valid email address.';
}

String _auMessage(Object e) {
  switch (e is FirebaseException ? e.code : '') {
    case 'invalid-email':
      return 'Enter a valid email address.';
    case 'invalid-credential':
    case 'invalid-login-credentials':
    case 'INVALID_LOGIN_CREDENTIALS':
    case 'wrong-password':
    case 'user-not-found':
      return 'Your email or password is incorrect.';
    case 'weak-password':
    case 'password-does-not-meet-requirements':
      return 'Your password does not meet the requirements.';
    case 'email-already-in-use':
      return 'Unable to create an account. Try logging in or resetting your password.';
    case 'network-request-failed':
    case 'unavailable':
    case 'deadline-exceeded':
      return 'Check your connection and try again.';
    case 'too-many-requests':
      return 'Too many attempts. Please try again later.';
    case 'user-disabled':
      return 'Unable to access your account. Please contact support.';
    case 'operation-not-allowed':
      return 'This sign-in method is currently unavailable.';
    default:
      return 'Something went wrong. Please try again.';
  }
}

enum _AuMode { login, signup, reset }

class EnvisionAuth extends StatefulWidget {
  const EnvisionAuth({super.key, this.width, this.height});
  final double? width;
  final double? height;
  @override
  State<EnvisionAuth> createState() => _EnvisionAuthState();
}

class _EnvisionAuthState extends State<EnvisionAuth> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  final _emailF = FocusNode();
  final _passF = FocusNode();
  final _confirmF = FocusNode();
  _AuMode _mode = _AuMode.login;
  bool _emailTouched = false;
  bool _passTouched = false;
  bool _confirmTouched = false;
  bool _submitted = false;
  bool _showPass = false;
  bool _showConfirm = false;
  bool _busy = false;
  bool _emailTaken = false;
  /* Signed in, but the profile could not be saved: the next try only repeats the profile step. */ bool
      _needsProfile = false;
  bool _resetSent = false;
  int _wait = 0;
  Timer? _timer;
  String? _error;
  bool get _signup => _mode == _AuMode.signup;
  bool get _reset => _mode == _AuMode.reset;
  @override
  void initState() {
    super.initState();
    _emailF.addListener(
        () => _focusMoved(_emailF, _email, () => _emailTouched = true));
    _passF.addListener(
        () => _focusMoved(_passF, _pass, () => _passTouched = true));
    _confirmF.addListener(
        () => _focusMoved(_confirmF, _confirm, () => _confirmTouched = true));
    for (final c in [_email, _pass, _confirm]) {
      c.addListener(_typed);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [_email, _pass, _confirm]) {
      c.dispose();
    }
    for (final f in [_emailF, _passF, _confirmF]) {
      f.dispose();
    }
    super.dispose();
  }

  /* A field only counts as touched once it has text and loses focus. */ void
      _focusMoved(FocusNode f, TextEditingController c, VoidCallback touched) {
    if (!mounted) return;
    setState(() {
      if (!f.hasFocus && c.text.isNotEmpty) touched();
    });
  }

  String _last = '';
  void _typed() {
    final now = '${_email.text}\n${_pass.text}\n${_confirm.text}';
    if (!mounted || now == _last) return;
    _last = now;
    setState(() {
      _error = null;
      _emailTaken = false;
    });
  }

  Duration get _ms => MediaQuery.of(context).disableAnimations
      ? Duration.zero
      : const Duration(milliseconds: 200);
  String? get _emailBad => _auEmailProblem(_email.text);
  String? get _passBad {
    if (_pass.text.isEmpty) return 'Enter your password.';
    return _signup && _auRules.any((r) => !r.$2(_pass.text))
        ? 'Your password does not meet the requirements.'
        : null;
  }

  String? get _confirmBad => _confirm.text.isEmpty
      ? 'Enter your password again.'
      : _confirm.text == _pass.text
          ? null
          : "Your passwords don't match.";
  bool get _ready =>
      _emailBad == null &&
      (_reset || _passBad == null) &&
      (!_signup || _confirmBad == null);
  void _switchTo(_AuMode m) {
    if (_busy || m == _mode) return;
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.selectionClick();
    _pass.clear();
    _confirm.clear();
    setState(() {
      _mode = m;
      _emailTouched = _passTouched = _confirmTouched = _submitted = false;
      _showPass = _showConfirm = false;
      _resetSent = _emailTaken = false;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _submitted = true);
    if (!_ready) {
      (_emailBad != null
              ? _emailF
              : !_reset && _passBad != null
                  ? _passF
                  : _confirmF)
          .requestFocus();
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _emailTaken = false;
    });
    try {
      await (_reset ? _sendReset() : _enter());
    } catch (e) {
      debugPrint(
          'Auth failed: ${e is FirebaseException ? e.code : e.runtimeType}');
      if (mounted) {
        HapticFeedback.mediumImpact();
        setState(() => _error = _needsProfile
            ? "You're signed in, but we couldn't finish setting up your account. Check your connection, then try again."
            : _auMessage(e));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _enter() async {
    final auth = FirebaseAuth.instance;
    final mail = _email.text.trim();
    final pass = _pass.text;
    final router = GoRouter.of(context);
    User? user;
    if (_needsProfile &&
        auth.currentUser?.email?.toLowerCase() == mail.toLowerCase()) {
      user = auth.currentUser;
    }
    if (user == null) {
      _needsProfile = false;
      router.prepareAuthEvent();
      if (_signup) {
        try {
          user = (await auth.createUserWithEmailAndPassword(
                  email: mail, password: pass))
              .user;
        } on FirebaseAuthException catch (e) {
          if (e.code != 'email-already-in-use') rethrow;
          /* A cancelled sign-up leaves its account behind. The same email and password picks it back up. */ try {
            user = (await auth.signInWithEmailAndPassword(
                    email: mail, password: pass))
                .user;
          } on FirebaseAuthException catch (again) {
            if (again.code == 'network-request-failed' ||
                again.code == 'too-many-requests' ||
                again.code == 'user-disabled') rethrow;
            if (mounted) setState(() => _emailTaken = true);
            throw e;
          }
        }
      } else {
        user =
            (await auth.signInWithEmailAndPassword(email: mail, password: pass))
                .user;
      }
    }
    _needsProfile = true;
    /* Creates the profile only when it is missing, so nothing already saved is overwritten. */ try {
      await maybeCreateUser(user!);
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
      await user!.getIdToken(true);
      await maybeCreateUser(user);
    }
    _needsProfile = false;
    TextInput.finishAutofillContext();
    HapticFeedback.lightImpact();
    /* Sends them to role choice, their saved step, the client app or the coach app. */ if (mounted)
      await obResumeSignup(context);
  }

  Future<void> _sendReset() async {
    try {
      await FirebaseAuth.instance
          .sendPasswordResetEmail(email: _email.text.trim());
    } on FirebaseAuthException catch (e) {
      if (e.code != 'user-not-found') rethrow;
    }
    if (!mounted) return;
    _timer?.cancel();
    setState(() {
      _resetSent = true;
      _wait = 30;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _wait <= 1) t.cancel();
      if (mounted) setState(() => _wait--);
    });
  }

  TextStyle _sans(double size, Color color, [FontWeight w = FontWeight.w400]) =>
      TextStyle(
          fontFamily: 'Geist',
          fontSize: size,
          color: color,
          fontWeight: w,
          height: 1.4);
  Widget _field({
    required TextEditingController controller,
    required FocusNode focus,
    required String label,
    required IconData icon,
    required TextInputAction action,
    required VoidCallback onDone,
    required List<String> hints,
    String? error,
    bool? shown,
    VoidCallback? onEye,
  }) {
    final secret = onEye != null;
    UnderlineInputBorder line(Color c, double w) =>
        UnderlineInputBorder(borderSide: BorderSide(color: c, width: w));
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        focusNode: focus,
        readOnly: _busy,
        obscureText: secret && shown != true,
        keyboardType:
            secret ? TextInputType.visiblePassword : TextInputType.emailAddress,
        textInputAction: action,
        textCapitalization: TextCapitalization.none,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: hints,
        onEditingComplete: onDone,
        cursorColor: _auOrange,
        scrollPadding: const EdgeInsets.only(top: 40, bottom: 140),
        style: _sans(17, _auInk),
        decoration: InputDecoration(
          icon: Icon(icon, color: _auInk, size: 24),
          labelText: label,
          labelStyle: _sans(17, _auGray),
          floatingLabelStyle: _sans(
              16,
              error != null
                  ? _auRed
                  : focus.hasFocus
                      ? _auOrange
                      : _auGray),
          errorText: error,
          errorMaxLines: 3,
          errorStyle: _sans(13.5, _auRed),
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          enabledBorder: line(_auLine, 1),
          focusedBorder: line(_auOrange, 1.6),
          errorBorder: line(_auRed, 1),
          focusedErrorBorder: line(_auRed, 1.6),
          suffixIcon: !secret
              ? null
              : IconButton(
                  onPressed: onEye,
                  tooltip: shown == true ? 'Hide password' : 'Show password',
                  icon: Icon(
                      shown == true
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: _auGray,
                      size: 22)),
        ),
      ),
    );
  }

  Widget _tab(String label, _AuMode m) {
    final on = _mode == m;
    return Expanded(
      child: Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _switchTo(m),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: _ms,
                style: _sans(17, on ? _auInk : _auGray, FontWeight.w600),
                child: Text(label),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rules() {
    final show = _signup &&
        (_passF.hasFocus ||
            ((_passTouched || _submitted) &&
                _pass.text.isNotEmpty &&
                _passBad != null));
    return AnimatedSize(
      duration: _ms,
      alignment: Alignment.topLeft,
      child: !show
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(left: 40, bottom: 12),
              child: Column(children: [
                for (final r in _auRules)
                  Semantics(
                    label: r.$2(_pass.text) ? 'Done' : 'Still needed',
                    child: Row(children: [
                      Icon(
                          r.$2(_pass.text)
                              ? Icons.check_rounded
                              : Icons.circle_outlined,
                          size: r.$2(_pass.text) ? 17 : 13,
                          color: r.$2(_pass.text) ? _auGreen : _auGray),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(r.$1,
                              style: _sans(13.5,
                                  r.$2(_pass.text) ? _auGreen : _auGray))),
                    ]),
                  ),
              ]),
            ),
    );
  }

  Widget _button(String label, String busyLabel, VoidCallback onTap) {
    final strong = _ready || _resetSent || _busy;
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        onPressed: _busy ? null : onTap,
        style: ButtonStyle(
          elevation: WidgetStateProperty.all(0),
          animationDuration: _ms,
          backgroundColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.pressed)
                  ? const Color(0xFFE25900)
                  : strong
                      ? _auOrange
                      : const Color(0xFFFFB37F)),
          foregroundColor: WidgetStateProperty.all(Colors.white),
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          shape: WidgetStateProperty.all(const StadiumBorder()),
        ),
        child: AnimatedSwitcher(
          duration: _ms,
          child: Row(
            key: ValueKey('$_busy$label'),
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_busy) ...[
                const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.2, color: Colors.white)),
                const SizedBox(width: 10),
              ],
              Flexible(
                  child: Text(_busy ? busyLabel : label,
                      overflow: TextOverflow.ellipsis,
                      style: _sans(17, Colors.white, FontWeight.w600))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _link(String label, VoidCallback? onTap, {Color color = _auGray}) =>
      TextButton(
        onPressed: _busy ? null : onTap,
        style: TextButton.styleFrom(
            minimumSize: const Size(44, 44), foregroundColor: color),
        child: Text(label, style: _sans(15.5, color, FontWeight.w500)),
      );
  Widget _problem() => AnimatedSize(
        duration: _ms,
        child: _error == null
            ? const SizedBox(width: double.infinity)
            : Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(Icons.error_outline,
                                size: 19, color: _auRed)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(_error!, style: _sans(14.5, _auRed))),
                      ]),
                ),
              ),
      );
  Widget _emailField(TextInputAction action, VoidCallback onDone) => _field(
      controller: _email,
      focus: _emailF,
      label: 'Email',
      icon: Icons.mail_outline_rounded,
      action: action,
      onDone: onDone,
      hints: const [AutofillHints.username, AutofillHints.email],
      error: _emailTouched || _submitted ? _emailBad : null);
  List<Widget> _entry() => [
        Row(children: [
          _tab('Login', _AuMode.login),
          _tab('Sign up', _AuMode.signup),
        ]),
        AnimatedAlign(
          duration: _ms,
          curve: Curves.easeOutCubic,
          alignment: _signup ? Alignment.centerRight : Alignment.centerLeft,
          child: FractionallySizedBox(
              widthFactor: 0.5,
              child: Center(
                  child: Container(
                      width: 92,
                      height: 2.5,
                      decoration: BoxDecoration(
                          color: _auOrange,
                          borderRadius: BorderRadius.circular(2))))),
        ),
        const SizedBox(height: 26),
        AutofillGroup(
          child: Column(children: [
            _emailField(TextInputAction.next, () => _passF.requestFocus()),
            _field(
                controller: _pass,
                focus: _passF,
                label: 'Password',
                icon: Icons.lock_outline_rounded,
                action: _signup ? TextInputAction.next : TextInputAction.go,
                onDone: _signup ? () => _confirmF.requestFocus() : _submit,
                hints: [
                  _signup ? AutofillHints.newPassword : AutofillHints.password
                ],
                shown: _showPass,
                onEye: () => setState(() => _showPass = !_showPass),
                error:
                    _submitted || (_passTouched && _signup && !_passF.hasFocus)
                        ? _passBad
                        : null),
            _rules(),
            AnimatedSize(
              duration: _ms,
              alignment: Alignment.topCenter,
              child: !_signup
                  ? const SizedBox(width: double.infinity)
                  : _field(
                      controller: _confirm,
                      focus: _confirmF,
                      label: 'Confirm password',
                      icon: Icons.lock_outline_rounded,
                      action: TextInputAction.done,
                      onDone: _submit,
                      hints: const [AutofillHints.newPassword],
                      shown: _showConfirm,
                      onEye: () => setState(() => _showConfirm = !_showConfirm),
                      error:
                          _confirmTouched || _submitted ? _confirmBad : null),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        _problem(),
        _button(_signup ? 'Sign up' : 'Log in',
            _signup ? 'Creating account…' : 'Logging in…', _submit),
        const SizedBox(height: 10),
        if (_emailTaken)
          Center(
              child: Wrap(alignment: WrapAlignment.center, children: [
            _link('Log in', () => _switchTo(_AuMode.login), color: _auInk),
            _link('Reset password', () => _switchTo(_AuMode.reset),
                color: _auInk),
          ])),
        if (!_signup)
          Center(
              child: _link(
                  'Forgot your password?', () => _switchTo(_AuMode.reset))),
        if (_signup && _auTermsUrl.isNotEmpty && _auPrivacyUrl.isNotEmpty)
          Center(
              child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                Text('By signing up, you agree to our',
                    style: _sans(13, _auGray)),
                _link('Terms of Service', () => launchURL(_auTermsUrl)),
                _link('Privacy Policy', () => launchURL(_auPrivacyUrl)),
              ])),
      ];
  List<Widget> _recover() => _resetSent
      ? [
          _problem(),
          _button('Back to log in', 'Sending…', () => _switchTo(_AuMode.login)),
          const SizedBox(height: 10),
          Center(
              child: _link(_wait > 0 ? 'Send again in ${_wait}s' : 'Send again',
                  _wait > 0 ? null : _submit)),
        ]
      : [
          _emailField(TextInputAction.go, _submit),
          const SizedBox(height: 18),
          _problem(),
          _button('Send reset link', 'Sending…', _submit),
        ];
  @override
  Widget build(BuildContext context) {
    final title = _reset
        ? (_resetSent ? 'Check your email' : 'Reset your password')
        : (_signup ? 'Create your account' : 'Welcome back');
    final sub = _reset
        ? (_resetSent
            ? "If an account exists for this email address, you'll receive a link to reset your password."
            : "Enter your email and we'll send you a link to choose a new password.")
        : (_signup
            ? 'Join Envision and start your journey.'
            : 'Log in to your Envision account.');
    return PopScope(
      canPop: !_busy && !_reset,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _reset) _switchTo(_AuMode.login);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Container(
          width: widget.width,
          height: widget.height,
          color: _auPaper,
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_reset)
                        IconButton(
                            onPressed:
                                _busy ? null : () => _switchTo(_AuMode.login),
                            tooltip: 'Back to log in',
                            padding: EdgeInsets.zero,
                            alignment: Alignment.centerLeft,
                            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                                color: _auInk, size: 22))
                      else
                        Semantics(
                          button: true,
                          label: 'Back to the welcome page',
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _busy
                                ? null
                                : () => context.canPop()
                                    ? context.pop()
                                    : context.goNamed('BEnvisionWelcomePro'),
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                /* The logo file has wide clear margins: scale past the box and shift so the mark lines up with the heading. */ child:
                                    OverflowBox(
                                        minWidth: 0,
                                        maxWidth: 160,
                                        minHeight: 0,
                                        maxHeight: 77,
                                        alignment: Alignment.centerLeft,
                                        child: Transform.translate(
                                            offset: const Offset(-42, 0),
                                            child: Image.asset(
                                                'assets/images/Three_Orange_Slashes_Logo.png',
                                                height: 77,
                                                fit: BoxFit.contain,
                                                errorBuilder: (_, __, ___) =>
                                                    Image.network(
                                                        'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/envision-8wd5is/assets/wb945eu7k2ly/Three_Orange_Slashes_Logo.png',
                                                        height: 77,
                                                        errorBuilder: (_, __,
                                                                ___) =>
                                                            const SizedBox
                                                                .shrink())))),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 44),
                      AnimatedSwitcher(
                        duration: _ms,
                        layoutBuilder: (now, old) => Stack(
                            alignment: Alignment.topLeft,
                            children: [...old, if (now != null) now]),
                        child: Column(
                          key: ValueKey(title),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(title,
                                  style: GoogleFonts.playfairDisplay(
                                      fontSize: 38,
                                      fontWeight: FontWeight.w600,
                                      color: _auInk,
                                      height: 1.12,
                                      letterSpacing: -0.3)),
                            ),
                            const SizedBox(height: 10),
                            Text(sub, style: _sans(16.5, _auGray)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 34),
                      ...(_reset ? _recover() : _entry()),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
