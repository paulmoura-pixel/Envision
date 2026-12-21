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
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

// Envision client onboarding — 6 steps (Your starting point is one step with 5 screens), one widget so state, autosave and resume live in one place.
// Backend: validateInvite / checkUsername (via existing ob* actions) and finalizeOnboarding (payload.fitness).

const _obOrange = Color(0xFFFF6500);
const _obInk = Color(0xFF0B0B0B);
const _obGray = Color(0xFF85858D);
const _obSubtle = Color(0xFFF7F7F8);
const _obLine = Color(0xFFEEEEF0);
const _obTint = Color(0xFFFFF1E6);
const _obGreen = Color(0xFF16A34A);
const _obRed = Color(0xFFDC2626);

const _obSteps = [
  'coach_connection',
  'profile',
  'starting_point', // goal, date of birth, height, weight, measurements (_spSubs)
  'training_setup',
  'fitness_data',
  'review',
];

const _obLevels = [
  ['beginner', 'Beginner'],
  ['intermediate', 'Intermediate'],
  ['advanced', 'Advanced'],
];
const _obPlaces = [
  ['full_gym', 'Full gym', Icons.fitness_center],
  ['home_gym', 'Home gym', Icons.home_outlined],
  ['minimal', 'Minimal equipment', Icons.sports_handball_outlined],
  ['none', 'No equipment', Icons.self_improvement],
];
const _obGear = [
  ['barbells', 'Barbells'],
  ['dumbbells', 'Dumbbells'],
  ['machines', 'Machines'],
  ['bands', 'Resistance bands'],
  ['cardio', 'Cardio equipment'],
];
const _obData = [
  ['workouts', 'Workouts', Icons.fitness_center],
  ['steps', 'Steps', Icons.directions_walk],
  ['heart_rate', 'Heart rate', Icons.monitor_heart_outlined],
  ['sleep', 'Sleep', Icons.bedtime_outlined],
  ['weight', 'Weight', Icons.monitor_weight_outlined],
];

/* TEMPORARY (class demo): lets a client finish onboarding without a coach code. Set to false to hide it. */ const _obAllowNoCoach =
    true;

const _obServerText = <String, String>{
  'That coach code is not valid.':
      "We can't find a coach with that code. Check it for typos, or ask your coach to send it again.",
  'The coach code is invalid.':
      "We can't find a coach with that code. Check it for typos, or ask your coach to send it again.",
  'This invitation is not active.':
      'This code is no longer active. Ask your coach for a new one.',
  'This invitation has expired.':
      'This code has expired. Ask your coach for a new one.',
  'Invitation has no valid coach.':
      "This code isn't linked to a coach. Ask your coach for a new one.",
  'This invitation has no valid coach.':
      "This code isn't linked to a coach. Ask your coach for a new one.",
  'This invitation has reached its limit.':
      'This code has already been used the maximum number of times. Ask your coach for a new one.',
  'You cannot join your own training space.':
      'This is your own coach code. Enter a code from a different coach.',
  'You cannot join yourself as a coach.':
      'This is your own coach code. Enter a code from a different coach.',
  'Invalid profile photo path.':
      "We couldn't use your profile photo. Go back to step 2 and add it again.",
  'Invalid onboarding information.':
      "Your answers didn't reach us. Go back, check each step, then finish again.",
  'Invalid training information.':
      "Your training answers didn't reach us. Go back, check each step, then finish again."
};

class EnvisionClientOnboarding extends StatefulWidget {
  const EnvisionClientOnboarding({
    super.key,
    this.width,
    this.height,
    this.inviteCode,
  });

  final double? width;
  final double? height;
  final String? inviteCode;

  @override
  State<EnvisionClientOnboarding> createState() =>
      _EnvisionClientOnboardingState();
}

class _EnvisionClientOnboardingState extends State<EnvisionClientOnboarding> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  int _step = 0;
  int _dir = 1; // 1 = forward, -1 = back (drives the slide direction)

  // Step 1 — coach
  final _codeCtrl = TextEditingController();
  Map<String, dynamic>? _invite; // validated invite preview
  String? _inviteError;

  // Step 2 — profile
  final _nameCtrl = TextEditingController();
  final _userCtrl = TextEditingController();
  String _photoPath = '';
  String _photoUrl = '';
  bool? _userAvailable; // null = unchecked
  bool _checkingUser = false;
  String? _userCheckError;
  Timer? _userDebounce;

  // Your starting point (goal, date of birth, height, weight, measurements)
  final _ObSp _sp = _ObSp();
  int _sub = 0; // screen within the phase (_spSubs)
  Timer? _saveDebounce;

  // Training experience (asked in training setup)
  String _level = '';
  int _days = 0;

  // Step 5 — setup
  String _place = '';
  final Set<String> _gear = {};
  final Map<String, String> _limits = {
    'description': '',
    'bodyArea': '',
    'avoid': '',
    'notes': '',
  };

  // Step 6 — health
  final Set<String> _healthData = {'workouts', 'steps', 'weight'};
  String _healthStatus = 'skipped';

  // Step 7 — notifications
  bool _coachMsgs = true;
  bool _reminders = true;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';
  DocumentReference<Map<String, dynamic>> get _userRef =>
      FirebaseFirestore.instance.collection('users').doc(_uid);
  DocumentReference<Map<String, dynamic>> get _draftRef =>
      FirebaseFirestore.instance.collection('onboarding_drafts').doc(_uid);

  String get _healthProvider {
    if (kIsWeb) return 'none';
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'apple_health';
    if (defaultTargetPlatform == TargetPlatform.android)
      return 'health_connect';
    return 'none';
  }

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void dispose() {
    _userDebounce?.cancel();
    _saveDebounce?.cancel();
    for (final c in [
      _codeCtrl,
      _nameCtrl,
      _userCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ---------------------------------------------------------------- load / resume
  Future<void> _boot() async {
    if (_uid.isEmpty) {
      setState(() {
        _loading = false;
        _error =
            "You're signed out. Tap Cancel to go to the welcome page, then sign in again.";
      });
      return;
    }
    try {
      final user = (await _userRef.get()).data() ?? {};
      if (user['onboardingComplete'] == true ||
          user['onboarding_status'] == 'complete') {
        if (mounted) context.goNamed('EnvisionDashboard');
        return;
      }
      if (user['role'] == 'coach') {
        // Never send a coach through client questions.
        if (mounted) context.goNamed('CoachSetup');
        return;
      }
      // Choosing Client: save the role and mark onboarding as in progress.
      await _userRef.set({
        'role': 'client',
        'onboardingComplete': false,
      }, SetOptions(merge: true));

      _nameCtrl.text = (user['display_name'] ?? '').toString();
      _userCtrl.text = (user['username'] ?? '').toString();
      _photoUrl = (user['photo_url'] ?? '').toString();

      Map<String, dynamic>? draft;
      try {
        draft = (await _draftRef.get()).data();
      } on FirebaseException catch (e) {
        debugPrint('Onboarding draft could not be read: ${e.code}');
      }
      if (draft != null) _restore(draft);

      final linkCode = (widget.inviteCode ?? '').trim();
      if (!_noCoach && linkCode.isNotEmpty && _codeCtrl.text.isEmpty) {
        _codeCtrl.text = linkCode.toUpperCase();
      }
      if (_codeCtrl.text.length >= 4 && _invite == null) {
        unawaited(_checkInvite(silent: true));
      }
      if (_userCtrl.text.isNotEmpty) _checkUsername(_userCtrl.text);
      unawaited(_save()); // record the resumed step as onboardingStep
    } catch (e) {
      _error = _why(e, "We couldn't load your saved progress");
    }
    if (mounted) setState(() => _loading = false);
  }

  void _restore(Map<String, dynamic> d) {
    // Drafts from the old flow saved body_basics / goals: both are now part of starting_point.
    final saved = (d['clientStep'] ?? '').toString();
    final step = _obSteps.indexOf(
        saved == 'body_basics' || saved == 'goals' ? 'starting_point' : saved);
    final v = Map<String, dynamic>.from(d['clientData'] ?? {});
    String s(String k) => (v[k] ?? '').toString();
    if (s('inviteCode').isNotEmpty) _codeCtrl.text = s('inviteCode');
    if (v['invite'] is Map) _invite = Map<String, dynamic>.from(v['invite']);
    _noCoach = _obAllowNoCoach && _invite == null && v['noCoach'] == true;
    if (s('fullName').isNotEmpty) _nameCtrl.text = s('fullName');
    if (s('username').isNotEmpty) _userCtrl.text = s('username');
    if (s('photoPath').isNotEmpty) _photoPath = s('photoPath');
    _sp.fromDraft(v);
    _level = s('experience');
    if (v['daysPerWeek'] is num) _days = (v['daysPerWeek'] as num).toInt();
    _place = s('trainingLocation');
    if (v['equipment'] is List)
      _gear
        ..clear()
        ..addAll((v['equipment'] as List).map((e) => e.toString()));
    if (v['limitations'] is Map) {
      (v['limitations'] as Map)
          .forEach((k, val) => _limits[k.toString()] = val.toString());
    }
    if (v['healthData'] is List)
      _healthData
        ..clear()
        ..addAll((v['healthData'] as List).map((e) => e.toString()));
    if (s('healthStatus').isNotEmpty) _healthStatus = s('healthStatus');
    if (v['coachMessages'] is bool) _coachMsgs = v['coachMessages'];
    if (v['workoutReminders'] is bool) _reminders = v['workoutReminders'];
    if (step >= 0) _step = step;
    final sub = _spSubs.indexOf((d['clientSubstep'] ?? '').toString());
    _sub = sub >= 0 ? sub : 0;
    // Past the starting point with an answer missing (e.g. an older draft): resume on that screen.
    final spAt = _obSteps.indexOf('starting_point');
    if (_step > spAt && _sp.firstMissing() >= 0) {
      _step = spAt;
      _sub = _sp.firstMissing();
    }
    // A restored step past coach connection needs a confirmed coach.
    if (_invite == null && !_noCoach && _step > 0) _step = 0;
  }

  Map<String, dynamic> _draftData() => {
        'inviteCode': _codeCtrl.text.trim().toUpperCase(),
        /* null clears a coach picked earlier */ 'invite': _invite,
        'noCoach': _noCoach,
        'fullName': _nameCtrl.text.trim(),
        'username': _cleanUser(_userCtrl.text),
        'photoPath': _photoPath,
        ..._sp.toDraft(),
        'experience': _level,
        'daysPerWeek': _days,
        'trainingLocation': _place,
        'equipment': _gear.toList(),
        'limitations': _limits,
        'healthData': _healthData.toList(),
        'healthStatus': _healthStatus,
        'coachMessages': _coachMsgs,
        'workoutReminders': _reminders,
      };

  // Autosave: draft data + current step. Never blocks the user.
  Future<void> _save({int? step}) async {
    final key = _obSteps[step ?? _step];
    try {
      await Future.wait([
        _draftRef.set({
          'clientStep': key,
          'clientSubstep': _spSubs[_sub.clamp(0, _spSubs.length - 1)],
          'clientData': _draftData(),
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)),
        _userRef.set({'onboardingStep': key}, SetOptions(merge: true)),
      ]);
    } catch (_) {}
  }

  // Wheels change many times a second: save once things settle.
  void _saveSoon() {
    _saveDebounce?.cancel();
    _saveDebounce =
        Timer(const Duration(milliseconds: 700), () => unawaited(_save()));
  }

  Future<void> _go(int step) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _dir = step >= _step ? 1 : -1;
      // Entering Your starting point from a later step lands on its last screen.
      if (_obSteps[step] == 'starting_point' && step != _step) {
        _sub = step < _step ? _spSubs.length - 1 : 0;
      }
      _step = step;
      _error = null;
    });
    unawaited(_save(step: step));
  }

  // ---------------------------------------------------------------- helpers
  String _cleanUser(String u) =>
      u.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
  String _plain(Object? s) => '$s'.replaceFirst(RegExp(r'\s*\[\d+\]$'), '');
  String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
  // ---------------------------------------------------------------- backend calls
  Future<void> _checkInvite({bool silent = false}) async {
    final code = _codeCtrl.text
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (code.length < 4) {
      setState(() {
        _invite = null;
        _inviteError = silent ? null : 'Enter the code your coach sent you.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _inviteError = null;
    });
    final res = await obValidateInvite(code);
    final m = res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
    if (m['error'] != null) m['error'] = _plain(m['error']);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (m['error'] != null || m['coachId'] == null) {
        _invite = null;
        _inviteError = silent
            ? null
            : (_obServerText[m['error']] ??
                    m['error'] ??
                    "This code isn't linked to a coach. Ask your coach for a new one.")
                .toString();
      } else {
        _invite = {
          'code': (m['code'] ?? code).toString(),
          'coachName': (m['coachName'] ?? '').toString(),
          'coachPhoto': (m['coachPhoto'] ?? '').toString(),
          'gymName': (m['gymName'] ?? '').toString(),
          'coachRole': (m['coachRole'] ?? '').toString(),
        };
        _noCoach = false;
        _codeCtrl.text = _invite!['code'];
      }
    });
  }

  bool _noCoach = false;
  /* Cancel on step 1: sign out to the welcome page. The draft is kept, so signing in again resumes. */ Future<
      void> _cancelSignup() async {
    final router = GoRouter.of(context);
    _saveDebounce?.cancel();
    setState(() => _busy = true);
    try {
      router.prepareAuthEvent();
      await FirebaseAuth.instance.signOut();
      router.clearRedirectLocation();
      router.goNamed('BEnvisionWelcomePro');
    } catch (e) {
      debugPrint('Cancel signup error: $e');
      if (!mounted) return;
      setState(() => _busy = false);
      _toast(
          "We couldn't sign you out, so you're still signed in. Close the app, open it again, then tap Cancel.");
    }
  }

  /* The role page resumes from onboardingStep, so record 'role' first or it sends the user straight back here. */ Future<
      void> _backToRole() async {
    setState(() => _busy = true);
    try {
      await _userRef.set({'onboardingStep': 'role'},
          SetOptions(merge: true)).timeout(const Duration(seconds: 4));
    } catch (e) {
      debugPrint('Role step could not be saved: $e');
    }
    if (!mounted) return;
    setState(() => _busy = false);
    context.goNamed('CEnvisionRolePro');
  }

  void _enterWithoutCoach() {
    if (_busy) return;
    setState(() {
      _noCoach = true;
      _invite = null;
      _inviteError = null;
      _codeCtrl.clear();
    });
    _go(1);
  }

  /* Full gym means all equipment; leaving Full gym (or choosing none) clears it. */ void
      _pickPlace(String place) {
    setState(() {
      if (place == 'full_gym') {
        _gear.addAll(_obGear.map((g) => g[0]));
      } else if (place == 'none' || _place == 'full_gym') {
        _gear.clear();
      }
      _place = place;
    });
  }

  /* Ticking every piece of equipment selects Full gym. */ void _syncPlace() {
    if (_obGear.every((g) => _gear.contains(g[0]))) {
      setState(() => _place = 'full_gym');
    }
  }

  void _checkUsername(String raw) {
    _userDebounce?.cancel();
    final u = _cleanUser(raw);
    if (!RegExp(r'^[a-z0-9_.]{3,24}$').hasMatch(u) || u.contains('..')) {
      setState(() {
        _userAvailable = null;
        _checkingUser = false;
      });
      return;
    }
    setState(() {
      _checkingUser = true;
      _userCheckError = null;
    });
    _userDebounce = Timer(const Duration(milliseconds: 450), () async {
      bool? ok;
      String? problem;
      try {
        final r = await FirebaseFunctions.instance
            .httpsCallable('checkUsername')
            .call({'username': u});
        ok = (r.data as Map)['available'] == true;
      } catch (e) {
        problem = _why(e, "We couldn't check that username");
      }
      if (!mounted || _cleanUser(_userCtrl.text) != u) return;
      setState(() {
        _userAvailable = ok;
        _userCheckError = problem;
        _checkingUser = false;
      });
    });
  }

  Future<void> _pickPhoto() async {
    // Photo-library permission is requested only here, after the user taps Add Photo.
    setState(() => _busy = true);
    try {
      final path = await obPickAndUploadPhoto('profile');
      if (path.isNotEmpty) {
        final url = await FirebaseStorage.instance.ref(path).getDownloadURL();
        setState(() {
          _photoPath = path;
          _photoUrl = url;
        });
        unawaited(_userRef.set({'photo_url': url}, SetOptions(merge: true)));
        unawaited(_save());
      }
    } catch (e) {
      _toast(_why(e, "We couldn't upload that photo"));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _connectHealth() async {
    // Native Apple Health / Health Connect isn't configured in this build yet, so we
    // record the choice honestly instead of faking a connection.
    setState(() => _healthStatus = 'setup_required');
    unawaited(_save());
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: _obLine, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            const Icon(Icons.schedule, color: _obOrange, size: 36),
            const SizedBox(height: 12),
            Text(
              '${_healthProvider == 'apple_health' ? 'Apple Health' : 'Health Connect'} is almost ready',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w700, color: _obInk),
            ),
            const SizedBox(height: 8),
            const Text(
              "We saved the data you chose to share. You'll be able to finish connecting from Settings after an upcoming app update. Nothing is shared until you allow it.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.4, color: _obGray),
            ),
            const SizedBox(height: 20),
            _primary('Got it', () => Navigator.pop(c)),
          ]),
        ),
      ),
    );
  }

  /* The first calorie target. A goal that is already there, for example from a coach, is kept. */ Future<
      void> _saveCalorieTarget() async {
    final t = _sp.target;
    if (t == null || t.blocked.isNotEmpty) return;
    try {
      const wait = Duration(seconds: 8);
      final goals = FirebaseFirestore.instance.collection('nutrition_goals');
      final old = await goals
          .where('client', isEqualTo: _userRef)
          .limit(1)
          .get()
          .timeout(wait);
      if (old.docs.isNotEmpty) return;
      final n = DateTime.now();
      await goals.doc('self_${_uid}_${_isoDate(n)}').set({
        ...t.row,
        'client': _userRef,
        'created_by': _userRef,
        'updated_by': _userRef,
        'effective_date': Timestamp.fromDate(DateTime(n.year, n.month, n.day)),
        'updated_at': FieldValue.serverTimestamp()
      }).timeout(wait);
    } catch (e) {
      debugPrint('Calorie target was not saved: $e');
    }
  }

  Future<void> _finish() async {
    final missing = <String>[];
    if (_invite == null && !_noCoach) missing.add('coach');
    if (_nameCtrl.text.trim().length < 2) missing.add('name');
    if (_userAvailable != true) missing.add('username');
    final spMissing = _sp.firstMissing();
    if (spMissing >= 0) {
      // Take them straight to the unanswered screen.
      _go(_obSteps.indexOf('starting_point'));
      setState(() => _sub = spMissing);
      return;
    }
    if (_level.isEmpty || _days == 0 || _place.isEmpty) {
      missing.add('training setup');
    }
    if (missing.isNotEmpty) {
      setState(() => _error = missing.length == 1 &&
              missing.first == 'username' &&
              _userCheckError != null
          ? _userCheckError
          : 'Please finish: ${missing.join(', ')}.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final payload = {
      'inviteCode': _invite?['code'] ?? '',
      'fullName': _nameCtrl.text.trim(),
      'username': _cleanUser(_userCtrl.text),
      if (_sp.dob != null) 'dob': _isoDate(_sp.dob!),
      if (_photoPath.isNotEmpty) 'profilePhotoPath': _photoPath,
      'fitness': {
        ..._sp.toPayload(),
        'experience': _level,
        'daysPerWeek': _days,
        'trainingLocation': _place,
        'equipment': _gear.toList(),
        'limitations': _limits,
        'health': {
          'provider': _healthProvider,
          'status': _healthStatus,
          'categories': _healthData.toList(),
        },
        'notifications': {
          'coachMessages': _coachMsgs,
          'workoutReminders': _reminders,
        },
      },
    };
    try {
      await FirebaseFunctions.instance
          .httpsCallable('finalizeOnboarding')
          .call({'payload': payload});
      try {
        await _userRef.set({
          'onboardingComplete': true,
          'onboardingStep': 'complete',
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Completion flags were already saved by the server: $e');
      }
      await _saveCalorieTarget();
      if (mounted) context.goNamed('ClientComplete');
    } on FirebaseFunctionsException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _applyFinishProblem(e);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _why(e, "We couldn't finish setting up your account");
      });
    }
  }

  bool _isServerReason(Object e) {
    if (e is! FirebaseFunctionsException) return false;
    final said = e.message ?? '';
    return const [
          'invalid-argument',
          'not-found',
          'failed-precondition',
          'already-exists',
          'resource-exhausted'
        ].contains(e.code) &&
        said.contains(' ') &&
        said != said.toUpperCase();
  }

  String _why(Object e, String what) {
    debugPrint('$what: $e');
    if (_isServerReason(e)) {
      final said = _plain((e as FirebaseFunctionsException).message);
      return _obServerText[said] ?? said;
    }
    final code = e is FirebaseException
        ? e.code
        : e is PlatformException
            ? e.code
            : e is TimeoutException
                ? 'unavailable'
                : '';
    switch (code) {
      case 'unavailable':
      case 'deadline-exceeded':
      case 'network-request-failed':
      case 'retry-limit-exceeded':
        return "$what because the connection dropped. Check your internet, then try again.";
      case 'unauthenticated':
        return "$what because your sign-in has expired. Go back to the welcome page and sign in again.";
      case 'permission-denied':
      case 'unauthorized':
        return "$what because your account doesn't have permission. This is a problem on our side, so please contact support.";
      case 'photo_access_denied':
        return "$what because Envision can't see your photos. Allow photo access for Envision in your phone's settings, then try again.";
      default:
        return "$what because we couldn't reach our server. Check your internet. If you're online, the problem is on our side, so wait a few minutes and try again.";
    }
  }

  void _applyFinishProblem(FirebaseFunctionsException e) {
    final reason = _why(e, "We couldn't finish setting up your account");
    final said = e.message ?? '';
    if (e.code == 'already-exists') {
      _userAvailable = false;
      _dir = -1;
      _step = 1;
    } else if (_invite != null &&
        _isServerReason(e) &&
        (e.code == 'not-found' ||
            e.code == 'resource-exhausted' ||
            said.startsWith('This invitation') ||
            said.startsWith('You cannot join'))) {
      _invite = null;
      _inviteError = reason;
      _dir = -1;
      _step = 0;
    } else {
      _error = reason;
    }
  }

  void _toast(String msg) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

  // ---------------------------------------------------------------- shared UI
  Widget _primary(String label, VoidCallback? onTap, {bool loading = false}) {
    final enabled = onTap != null && !loading;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: enabled ? onTap : null,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: _obOrange,
          disabledBackgroundColor: _obOrange.withOpacity(0.4),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.4, color: Colors.white))
            : Text(label),
      ),
    );
  }

  Widget _textLink(String label, VoidCallback onTap,
          {Color color = _obOrange}) =>
      TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
        child: Text(label,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: color)),
      );

  Widget _card(
          {required Widget child,
          EdgeInsets? padding,
          bool outlined = false}) =>
      Container(
        width: double.infinity,
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: outlined ? Colors.white : _obSubtle,
          borderRadius: BorderRadius.circular(18),
          border: outlined ? Border.all(color: _obLine) : null,
        ),
        child: child,
      );

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 6),
        child: Text(t,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.w700, color: _obInk)),
      );

  Widget _optionRow({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
    bool multi = false,
  }) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? _obTint : _obSubtle,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: selected ? _obOrange : Colors.transparent, width: 1.5),
          ),
          child: Row(children: [
            Icon(icon, color: _obInk, size: 26),
            const SizedBox(width: 14),
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: _obInk))),
            _check(selected, square: multi),
          ]),
        ),
      ),
    );
  }

  Widget _check(bool on, {bool square = false}) => Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: on ? _obOrange : Colors.transparent,
          shape: square ? BoxShape.rectangle : BoxShape.circle,
          borderRadius: square ? BorderRadius.circular(7) : null,
          border: Border.all(
              color: on ? _obOrange : const Color(0xFFC4C4CA), width: 2),
        ),
        child:
            on ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
      );

  Widget _segmented<T>(
      List<List<dynamic>> items, T value, ValueChanged<T> onPick) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: _obSubtle, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          for (final it in items)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: () => onPick(it[0] as T),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: it[0] == value ? _obTint : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                        color: it[0] == value ? _obOrange : Colors.transparent,
                        width: 1.5),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(it[1].toString(),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: it[0] == value
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: it[0] == value ? _obOrange : _obInk,
                          )),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stepper(
      {required String text,
      required VoidCallback onMinus,
      required VoidCallback onPlus,
      Widget? middle}) {
    Widget btn(IconData i, VoidCallback f) => Material(
          color: const Color(0xFFEDEDEF),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: f,
            child:
                SizedBox(width: 52, height: 46, child: Icon(i, color: _obInk)),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        btn(Icons.remove, onMinus),
        Expanded(
          child: middle ??
              Text(text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: _obInk)),
        ),
        btn(Icons.add, onPlus),
      ]),
    );
  }

  InputDecoration _field(String label, {String? hint, Widget? suffix}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: const TextStyle(color: _obGray, fontSize: 16),
        contentPadding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFDDDDE1))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _obOrange, width: 1.5)),
      );

  // Network avatar that also renders on Flutter web when the image host sends no CORS headers.
  Widget _avatar(String url, double radius, IconData fallback,
      {Color bg = const Color(0xFFE6E6E9)}) {
    final icon = Icon(fallback,
        color: fallback == Icons.photo_camera_outlined ? _obInk : _obGray,
        size: radius * 0.6);
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      child: url.isEmpty
          ? Center(child: icon)
          : Image.network(
              url,
              key: ValueKey(url),
              fit: BoxFit.cover,
              width: radius * 2,
              height: radius * 2,
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              loadingBuilder: (c, child, p) => p == null
                  ? child
                  : const Center(
                      child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: _obOrange))),
              errorBuilder: (c, e, st) => Center(child: icon),
            ),
    );
  }

  Widget _note(IconData icon, String text) => _card(
        outlined: true,
        child: Row(children: [
          Icon(icon, color: _obInk, size: 24),
          const SizedBox(width: 14),
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 15.5, height: 1.35, color: _obInk))),
        ]),
      );

  // ---------------------------------------------------------------- scaffold
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: _obOrange)),
      );
    }
    if (_obSteps[_step] == 'starting_point') {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FocusScope.of(context).unfocus(),
        child: _ObStartingPoint(
          sp: _sp,
          sub: _sub,
          busy: _busy,
          onSub: (s) {
            setState(() => _sub = s);
            unawaited(_save());
          },
          onChanged: _saveSoon,
          onExit: () => _go(_step - 1),
          onDone: () => _go(_step + 1),
          primary: (label, onTap) => _primary(label, onTap),
          segmented: (items, value, onPick) =>
              _segmented<String>(items, value, onPick),
        ),
      );
    }
    final titles = [
      ['Connect with your coach', 'Enter the invite code your coach sent you.'],
      [
        'Tell us about you',
        "This helps your coach know who they're working with."
      ],
      ['', ''], // Your starting point has its own layout (_ObStartingPoint)
      [
        'Set up your training',
        'A few details help your coach build workouts that fit your life.'
      ],
      [
        'Connect your fitness data',
        'Bring your activity, recovery, and workouts into one place.'
      ],
      [
        _readyTitle(),
        'Review your setup and choose how Envision can support you.'
      ],
    ];
    final body = [
      _coachStep,
      _profileStep,
      () => const SizedBox.shrink(),
      _setupStep,
      _healthStep,
      _reviewStep,
    ][_step]();
    final footer = [
      _coachFooter,
      _profileFooter,
      () => const SizedBox.shrink(),
      _setupFooter,
      _healthFooter,
      _reviewFooter,
    ][_step]();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: Colors.white,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            // Header: back + "Step X of 7" + progress bar
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 0),
              child: Row(children: [
                IconButton(
                  tooltip: 'Back',
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: const Icon(Icons.arrow_back_ios_new,
                      size: 22, color: _obInk),
                  onPressed: _busy
                      ? null
                      : () => _step == 0 ? _backToRole() : _go(_step - 1),
                ),
                const SizedBox(width: 4),
                Text('Step ${_step + 1} of ${_obSteps.length}',
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: _obInk)),
                const Spacer(),
                if (_step == 0)
                  TextButton(
                      onPressed: _busy ? null : _cancelSignup,
                      child: const Text('Cancel',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: _obGray))),
                Image.asset('assets/images/Three_Orange_Slashes_Logo.png',
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    height: 28,
                    fit: BoxFit.contain),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: (_step + 1) / _obSteps.length),
                  duration: const Duration(milliseconds: 300),
                  builder: (_, v, __) => LinearProgressIndicator(
                    value: v,
                    minHeight: 8,
                    color: _obOrange,
                    backgroundColor: const Color(0xFFEDEDEF),
                  ),
                ),
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 420),
                reverseDuration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.topCenter,
                  children: [...previous, if (current != null) current],
                ),
                transitionBuilder: (child, anim) {
                  final incoming = child.key == ValueKey(_step);
                  final dx = (incoming ? 0.12 : -0.12) * _dir;
                  return FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween(begin: Offset(dx, 0), end: Offset.zero)
                          .animate(anim),
                      child: child,
                    ),
                  );
                },
                child: ListView(
                  key: ValueKey(_step),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                  children: [
                    _ObRise(
                      delay: 60,
                      child: Text(titles[_step][0],
                          style: const TextStyle(
                              fontSize: 32,
                              height: 1.12,
                              fontWeight: FontWeight.w800,
                              color: _obInk,
                              letterSpacing: -0.6)),
                    ),
                    const SizedBox(height: 8),
                    _ObRise(
                      delay: 140,
                      child: Text(titles[_step][1],
                          style: const TextStyle(
                              fontSize: 16.5, height: 1.35, color: _obGray)),
                    ),
                    const SizedBox(height: 22),
                    _ObRise(delay: 220, child: body),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(_error!,
                          style: const TextStyle(color: _obRed, fontSize: 15)),
                    ],
                  ],
                ),
              ),
            ),
            // Footer stays above the keyboard and the home indicator.
            Container(
              color: Colors.white,
              padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  MediaQuery.of(context).viewInsets.bottom > 0
                      ? 10
                      : MediaQuery.of(context).padding.bottom + 12),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: KeyedSubtree(key: ValueKey('f$_step'), child: footer),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  String _readyTitle() {
    final first = _nameCtrl.text.trim().split(RegExp(r'\s+')).first;
    return first.isEmpty ? "You're ready" : "You're ready, $first";
  }

  // ---------------------------------------------------------------- step 1: coach
  Widget _coachStep() {
    final inv = _invite;
    return Column(children: [
      TextField(
        controller: _codeCtrl,
        textAlign: TextAlign.center,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        maxLength: 12,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _checkInvite(),
        onChanged: (_) {
          if (_invite != null || _inviteError != null) {
            setState(() {
              _invite = null;
              _inviteError = null;
            });
          } else {
            setState(() {});
          }
        },
        style: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            letterSpacing: 8,
            color: _obInk),
        decoration: InputDecoration(
          counterText: '',
          hintText: 'CODE',
          hintStyle:
              const TextStyle(color: Color(0xFFCDCDD2), letterSpacing: 8),
          contentPadding: const EdgeInsets.symmetric(vertical: 24),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(
                  color:
                      _inviteError != null ? _obRed : const Color(0xFFDDDDE1),
                  width: 1.5)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: _obOrange, width: 2)),
        ),
      ),
      if (_inviteError != null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(children: [
            const Icon(Icons.error_outline, color: _obRed, size: 20),
            const SizedBox(width: 6),
            Expanded(
                child: Text(_inviteError!,
                    style: const TextStyle(color: _obRed, fontSize: 15))),
          ]),
        ),
      const SizedBox(height: 20),
      if (inv != null) ...[
        _card(
          child: Row(children: [
            _avatar((inv['coachPhoto'] ?? '').toString(), 34, Icons.person),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        (inv['coachName'] ?? '').toString().isEmpty
                            ? 'Your coach'
                            : inv['coachName'],
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: _obInk)),
                    if ((inv['gymName'] ?? '').toString().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(inv['gymName'],
                            style:
                                const TextStyle(fontSize: 16, color: _obGray)),
                      ),
                  ]),
            ),
            Container(
              width: 34,
              height: 34,
              decoration:
                  const BoxDecoration(color: _obOrange, shape: BoxShape.circle),
              child: const Icon(Icons.check, color: Colors.white, size: 20),
            ),
          ]),
        ),
        const SizedBox(height: 16),
      ],
      _note(Icons.link,
          'This connects your workouts, notes, and progress to your coach.'),
      const SizedBox(height: 12),
      const Text(
        "Envision clients join through their coach. Don't have a code? Ask your coach to send you an invite.",
        style: TextStyle(fontSize: 14.5, height: 1.4, color: _obGray),
      ),
    ]);
  }

  Widget _coachFooter() => Column(mainAxisSize: MainAxisSize.min, children: [
        _coachButton(),
        if (_obAllowNoCoach && _invite == null)
          _textLink('Enter without a coach', _enterWithoutCoach)
      ]);
  Widget _coachButton() {
    if (_invite == null) {
      return _primary('Find My Coach',
          _codeCtrl.text.trim().length >= 4 ? () => _checkInvite() : null,
          loading: _busy);
    }
    final first = (_invite!['coachName'] ?? '').toString().split(' ').first;
    return _primary(
        first.isEmpty ? 'Connect with Coach' : 'Connect with $first',
        () => _go(1));
  }

  // ---------------------------------------------------------------- step 2: profile
  Widget _profileStep() {
    final u = _cleanUser(_userCtrl.text);
    final validShape =
        RegExp(r'^[a-z0-9_.]{3,24}$').hasMatch(u) && !u.contains('..');
    Widget? userIcon;
    if (_checkingUser) {
      userIcon = const Padding(
          padding: EdgeInsets.all(14),
          child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2)));
    } else if (_userAvailable == true) {
      userIcon = const Icon(Icons.check_circle, color: _obGreen);
    } else if (_userAvailable == false) {
      userIcon = const Icon(Icons.cancel, color: _obRed);
    }
    return Column(children: [
      GestureDetector(
        onTap: _busy ? null : _pickPhoto,
        child: _busy
            ? Container(
                width: 128,
                height: 128,
                decoration: const BoxDecoration(
                    color: _obSubtle, shape: BoxShape.circle),
                child: const Center(
                    child: CircularProgressIndicator(color: _obOrange)),
              )
            : _avatar(_photoUrl, 64, Icons.photo_camera_outlined,
                bg: _obSubtle),
      ),
      const SizedBox(height: 12),
      TextButton(
        onPressed: _busy ? null : _pickPhoto,
        style: TextButton.styleFrom(
          backgroundColor: _obSubtle,
          minimumSize: const Size(150, 44),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        ),
        child: Text(_photoUrl.isEmpty ? 'Add Photo' : 'Change Photo',
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: _obInk)),
      ),
      const Text('Optional', style: TextStyle(color: _obGray, fontSize: 14)),
      const SizedBox(height: 22),
      TextField(
        controller: _nameCtrl,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        onChanged: (_) => setState(() {}),
        decoration: _field('Full name'),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _userCtrl,
        autocorrect: false,
        textInputAction: TextInputAction.done,
        onChanged: (v) {
          setState(() {});
          _checkUsername(v);
        },
        decoration: _field('Username', hint: '@username', suffix: userIcon),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 8, left: 4),
        child: Row(children: [
          if (u.isEmpty)
            const Text('3–24 letters, numbers, _ or .',
                style: TextStyle(color: _obGray, fontSize: 14))
          else if (validShape && _userCheckError != null)
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(_userCheckError!,
                      style: const TextStyle(color: _obRed, fontSize: 14)),
                  _textLink('Check again', () => _checkUsername(_userCtrl.text))
                ]))
          else if (!validShape)
            const Text('Use 3–24 letters, numbers, _ or .',
                style: TextStyle(color: _obRed, fontSize: 14))
          else if (_userAvailable == true)
            const Text('✓  Username available',
                style: TextStyle(
                    color: _obGreen, fontSize: 14, fontWeight: FontWeight.w600))
          else if (_userAvailable == false)
            const Text('That username is taken',
                style: TextStyle(color: _obRed, fontSize: 14)),
        ]),
      ),
    ]);
  }

  Widget _profileFooter() => _primary(
        'Continue',
        _nameCtrl.text.trim().length >= 2 &&
                _userAvailable == true &&
                !_checkingUser
            ? () => _go(2)
            : null,
      );

  // ---------------------------------------------------------------- step 5: setup
  Widget _setupStep() {
    final hasLimits = _limits.values.any((v) => v.trim().isNotEmpty);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _label('Training experience'),
      _segmented<String>(_obLevels, _level, (v) {
        setState(() => _level = v);
        unawaited(_save());
      }),
      const SizedBox(height: 18),
      _label('Days per week'),
      _segmented<int>(const [
        [2, '2'],
        [3, '3'],
        [4, '4'],
        [5, '5+'],
      ], _days, (v) {
        setState(() => _days = v);
        unawaited(_save());
      }),
      const SizedBox(height: 22),
      _label('Where do you train?'),
      for (final p in _obPlaces) ...[
        _optionRow(
          label: p[1] as String,
          icon: p[2] as IconData,
          selected: _place == p[0],
          onTap: () {
            _pickPlace(p[0] as String);
            unawaited(_save());
          },
        ),
        const SizedBox(height: 10),
      ],
      const SizedBox(height: 12),
      _label('Equipment you have'),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final g in _obGear)
          Semantics(
            selected: _gear.contains(g[0]),
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                setState(() => _gear.contains(g[0])
                    ? _gear.remove(g[0])
                    : _gear.add(g[0]));
                _syncPlace();
                unawaited(_save());
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: _gear.contains(g[0]) ? _obTint : _obSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color:
                          _gear.contains(g[0]) ? _obOrange : Colors.transparent,
                      width: 1.5),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(g[1],
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: _obInk)),
                  const SizedBox(width: 10),
                  _check(_gear.contains(g[0]), square: true),
                ]),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 20),
      InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _editLimits,
        child: _card(
          outlined: true,
          child: Row(children: [
            const Icon(Icons.health_and_safety_outlined,
                color: _obInk, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Injuries or limitations',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: _obInk)),
                    const SizedBox(height: 3),
                    Text(
                      hasLimits
                          ? (_limits['description']!.isNotEmpty
                              ? _limits['description']!
                              : 'Added — tap to edit')
                          : 'Optional — tell your coach anything they should know',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14.5, color: _obGray),
                    ),
                  ]),
            ),
            const Icon(Icons.chevron_right, color: _obGray),
          ]),
        ),
      ),
    ]);
  }

  Future<void> _editLimits() async {
    final ctrls = {
      for (final k in _limits.keys) k: TextEditingController(text: _limits[k])
    };
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
        child: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => FocusScope.of(c).unfocus(),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Injuries or limitations',
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: _obInk)),
                    const SizedBox(height: 6),
                    const Text(
                      'Share anything your coach should keep in mind. This is just for planning. It is not a diagnosis or medical advice.',
                      style:
                          TextStyle(fontSize: 15, height: 1.4, color: _obGray),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                        controller: ctrls['description'],
                        maxLength: 500,
                        maxLines: 2,
                        minLines: 1,
                        decoration: _field('Short description',
                            hint: 'e.g. Old knee injury')),
                    const SizedBox(height: 8),
                    TextField(
                        controller: ctrls['bodyArea'],
                        maxLength: 80,
                        decoration: _field('Body area (optional)',
                            hint: 'e.g. Left knee')),
                    const SizedBox(height: 8),
                    TextField(
                        controller: ctrls['avoid'],
                        maxLength: 500,
                        maxLines: 2,
                        minLines: 1,
                        decoration: _field('Exercises or movements you avoid',
                            hint: 'e.g. Deep squats')),
                    const SizedBox(height: 8),
                    TextField(
                        controller: ctrls['notes'],
                        maxLength: 1000,
                        maxLines: 4,
                        minLines: 2,
                        decoration: _field('Notes for your coach')),
                    const SizedBox(height: 12),
                    _primary('Save', () => Navigator.pop(c, true)),
                  ]),
            ),
          ),
        ),
      ),
    );
    if (saved == true) {
      setState(() => ctrls.forEach((k, c) => _limits[k] = c.text.trim()));
      unawaited(_save());
    }
    for (final c in ctrls.values) {
      c.dispose();
    }
  }

  Widget _setupFooter() => _primary(
      'Continue',
      _place.isNotEmpty && _level.isNotEmpty && _days > 0
          ? () => _go(_step + 1)
          : null);

  // ---------------------------------------------------------------- step 6: health
  Widget _healthStep() {
    final p = _healthProvider;
    final isApple = p == 'apple_health';
    return Column(children: [
      if (p == 'none')
        _note(Icons.phone_iphone,
            'Connect Apple Health or Health Connect from the Envision app on your phone. You can skip this for now.')
      else
        _card(
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _obLine),
                ),
                child: Icon(isApple ? Icons.favorite : Icons.health_and_safety,
                    color: isApple
                        ? const Color(0xFFFF2D55)
                        : const Color(0xFF1A73E8),
                    size: 34),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isApple ? 'Apple Health' : 'Health Connect',
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: _obInk)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                            color: _obTint,
                            borderRadius: BorderRadius.circular(10)),
                        child: const Text('Recommended',
                            style: TextStyle(
                                color: _obOrange,
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isApple
                            ? 'Connects Apple Watch and compatible fitness apps.'
                            : 'Connects Android fitness apps and wearables.',
                        style: const TextStyle(
                            fontSize: 15, height: 1.35, color: _obGray),
                      ),
                    ]),
              ),
            ]),
            const SizedBox(height: 16),
            if (_healthStatus == 'setup_required')
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14)),
                child: const Row(children: [
                  Icon(Icons.schedule, color: _obOrange),
                  SizedBox(width: 10),
                  Expanded(
                      child: Text(
                          'Choices saved. Connection finishes in an upcoming update.',
                          style: TextStyle(fontSize: 15, color: _obInk))),
                ]),
              )
            else
              _primary(
                  isApple ? 'Connect Apple Health' : 'Connect Health Connect',
                  _healthData.isEmpty ? null : _connectHealth),
          ]),
        ),
      const SizedBox(height: 16),
      _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.lock_outline, color: _obInk),
            SizedBox(width: 10),
            Text('You choose what to share.',
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w700, color: _obInk)),
          ]),
          const SizedBox(height: 12),
          for (final d in _obData)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                Icon(d[2] as IconData, color: _obInk),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(d[1] as String,
                        style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w600,
                            color: _obInk))),
                Switch.adaptive(
                  value: _healthData.contains(d[0]),
                  activeColor: _obOrange,
                  onChanged: (on) {
                    setState(() => on
                        ? _healthData.add(d[0] as String)
                        : _healthData.remove(d[0]));
                    unawaited(_save());
                  },
                ),
              ]),
            ),
        ]),
      ),
    ]);
  }

  Widget _healthFooter() => Column(mainAxisSize: MainAxisSize.min, children: [
        if (_healthStatus == 'setup_required')
          _primary('Continue', () => _go(_step + 1))
        else
          _textLink('Skip for now', () {
            _healthStatus = 'skipped';
            _go(_step + 1);
          }),
        const Text('You can change this anytime in Settings.',
            style: TextStyle(color: _obGray, fontSize: 14)),
      ]);

  // ---------------------------------------------------------------- step 7: review
  Widget _reviewStep() {
    final goal = _spGoals.firstWhere((g) => g[0] == _sp.goal,
        orElse: () => ['', '—', '', Icons.flag])[1] as String;
    final w = _sp.weightValue;
    final coachName = (_invite?['coachName'] ?? '').toString();
    final healthName = _healthProvider == 'apple_health'
        ? 'Apple Health'
        : _healthProvider == 'health_connect'
            ? 'Health Connect'
            : 'Health data';
    final healthText = _healthStatus == 'connected'
        ? 'Connected'
        : _healthStatus == 'setup_required'
            ? 'Finishing setup'
            : 'Not connected';
    Widget row(IconData i, String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            Icon(i, color: _obInk, size: 26),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(k,
                        style: const TextStyle(fontSize: 13.5, color: _obGray)),
                    Text(v,
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: _obInk)),
                  ]),
            ),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _card(
        child: Column(children: [
          Row(children: [
            _avatar(_photoUrl, 30, Icons.person),
            const SizedBox(width: 16),
            Expanded(
              child: Text(_nameCtrl.text.trim(),
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: _obInk)),
            ),
          ]),
          const Divider(height: 24, color: _obLine),
          row(Icons.fitness_center, 'Goal', goal),
          row(Icons.monitor_weight_outlined, 'Starting weight',
              w == null ? '—' : '${_spNum(w)} ${_sp.wUnit}'),
          row(
              Icons.restaurant_outlined,
              'Daily calories',
              _sp.kcal.isEmpty
                  ? 'Not set'
                  : '${_sp.kcal} kcal starting target'),
          row(Icons.calendar_month_outlined, 'Training frequency',
              _days == 0 ? '—' : '${_days == 5 ? '5+' : _days} days per week'),
          row(Icons.person_outline, 'Connected coach',
              coachName.isEmpty ? 'No coach connected yet' : coachName),
        ]),
      ),
      const SizedBox(height: 12),
      _card(
        child: Row(children: [
          Icon(
              _healthProvider == 'apple_health'
                  ? Icons.favorite
                  : Icons.health_and_safety,
              color: _healthProvider == 'apple_health'
                  ? const Color(0xFFFF2D55)
                  : _obInk),
          const SizedBox(width: 14),
          Expanded(
              child: Text(healthName,
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: _obInk))),
          Text(healthText,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _healthStatus == 'connected' ? _obOrange : _obGray)),
        ]),
      ),
      const SizedBox(height: 18),
      _label('Stay on track'),
      _card(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(children: [
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.chat_bubble_outline, color: _obInk),
            title: const Text('Coach messages',
                style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                    color: _obInk)),
            value: _coachMsgs,
            activeColor: _obOrange,
            onChanged: (v) {
              setState(() => _coachMsgs = v);
              unawaited(_save());
            },
          ),
          const Divider(height: 1, color: _obLine),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.notifications_none, color: _obInk),
            title: const Text('Workout reminders',
                style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                    color: _obInk)),
            value: _reminders,
            activeColor: _obOrange,
            onChanged: (v) {
              setState(() => _reminders = v);
              unawaited(_save());
            },
          ),
        ]),
      ),
      const Padding(
        padding: EdgeInsets.only(top: 8, left: 4),
        child: Text('You can update notifications anytime.',
            style: TextStyle(color: _obGray, fontSize: 14)),
      ),
    ]);
  }

  Widget _reviewFooter() => Column(mainAxisSize: MainAxisSize.min, children: [
        _primary('Finish Setup', _finish, loading: _busy),
        _textLink('Review my answers', () => _go(0)),
      ]);
}

// Fades and lifts its child in after [delay] ms; replays whenever the step changes (new key).
class _ObRise extends StatelessWidget {
  const _ObRise({required this.delay, required this.child});
  final int delay;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const run = 480;
    final total = delay + run;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 18 * (1 - v)), child: c),
      ),
      child: child,
    );
  }
}

// ============================================================================ STEP 1 — YOUR STARTING POINT
// One onboarding phase with five screens: goal, date of birth, height, weight, optional body measurements.
// Lives in EnvisionClientOnboarding (2026-12-07). Uses the widget's own colours (_ob*), its Continue button and
// segmented control (passed in), and its logo asset. No new packages: wheels are CupertinoPicker.
//
// Data (_ObSp) is owned by the onboarding state, autosaved in onboarding_drafts with the current screen, and
// sent to finalizeOnboarding at the end. Nothing here writes Firestore.
// Values are only set when the person picks them: an untouched wheel never becomes their height or weight.

const List<String> _spSubs = [
  'goal',
  'dob',
  'height',
  'weight',
  'measurements',
  'calories'
];

const _spGoals = [
  [
    'lose_fat',
    'Lose body fat',
    'Lower body fat while keeping your strength.',
    Icons.local_fire_department_outlined
  ],
  [
    'build_muscle',
    'Build muscle',
    'Add size and shape with structured training.',
    Icons.fitness_center
  ],
  [
    'get_stronger',
    'Get stronger',
    'Lift more and build lasting strength.',
    Icons.sports_gymnastics
  ],
  [
    'improve_fitness',
    'Improve overall fitness',
    'Move better, feel better, build healthy habits.',
    Icons.favorite_border
  ],
];

/// Where a measurement is taken. [x],[y] place the hotspot on the figure (0..1, viewer's view: the person's
/// right side is on the left). [w] is the half-width of the tape band drawn across that spot.
class _SpSite {
  const _SpSite(this.key, this.label, this.how, this.x, this.y, this.w,
      {this.extra = false});
  final String key, label, how;
  final double x, y, w;
  final bool extra;
}

const _spSites = [
  _SpSite(
      'chest',
      'Chest',
      'Wrap the tape around the fullest part of your chest, under your arms. Breathe normally.',
      0.5,
      0.27,
      0.2),
  _SpSite(
      'waist',
      'Waist',
      'Wrap the tape around your natural waist, just above your belly button, without pulling it tight.',
      0.5,
      0.385,
      0.15),
  _SpSite(
      'hips',
      'Hips',
      'Stand with your feet together and measure around the widest part of your hips.',
      0.5,
      0.475,
      0.18),
  _SpSite(
      'upper_arm_right',
      'Right upper arm',
      'Let your arm hang relaxed and measure around the middle of your upper arm.',
      0.235,
      0.31,
      0.05),
  _SpSite(
      'upper_arm_left',
      'Left upper arm',
      'Let your arm hang relaxed and measure around the middle of your upper arm.',
      0.765,
      0.31,
      0.05),
  _SpSite(
      'thigh_right',
      'Right thigh',
      'Stand tall and measure around the fullest part of your thigh, just below your hips.',
      0.41,
      0.6,
      0.075),
  _SpSite(
      'thigh_left',
      'Left thigh',
      'Stand tall and measure around the fullest part of your thigh, just below your hips.',
      0.59,
      0.6,
      0.075),
  _SpSite(
      'neck',
      'Neck',
      'Measure around the middle of your neck, keeping the tape level.',
      0.5,
      0.145,
      0.05,
      extra: true),
  _SpSite(
      'shoulders',
      'Shoulders',
      'Measure around the widest part of your shoulders with your arms relaxed.',
      0.5,
      0.2,
      0.23,
      extra: true),
  _SpSite(
      'forearm_right',
      'Right forearm',
      'Measure around the widest part of your forearm with your hand relaxed.',
      0.185,
      0.43,
      0.04,
      extra: true),
  _SpSite(
      'forearm_left',
      'Left forearm',
      'Measure around the widest part of your forearm with your hand relaxed.',
      0.815,
      0.43,
      0.04,
      extra: true),
  _SpSite(
      'calf_right',
      'Right calf',
      'Stand with your weight even and measure around the widest part of your calf.',
      0.41,
      0.8,
      0.055,
      extra: true),
  _SpSite(
      'calf_left',
      'Left calf',
      'Stand with your weight even and measure around the widest part of your calf.',
      0.59,
      0.8,
      0.055,
      extra: true),
];

double _spR1(double v) => (v * 10).round() / 10;
String _spNum(double v) {
  final r = _spR1(v);
  return r == r.roundToDouble() ? r.toStringAsFixed(0) : r.toStringAsFixed(1);
}

const double _spLbPerKg = 2.20462262185;

/// Step 1 answers. Canonical units: centimetres and kilograms. Display units are kept separately.
class _ObSp {
  String goal = '';
  DateTime? dob;
  double? heightCm;
  String hUnit = 'ft'; // ft | cm
  double? kg;
  String wUnit = 'lb'; // lb | kg
  final Map<String, double> cm =
      {}; // body measurements; a missing key = not measured
  /* Calorie target answers (optional) */ double activity = 0;
  String sex = '';
  bool? guidance;
  bool get minor =>
      dob != null &&
      DateTime(dob!.year + 18, dob!.month, dob!.day).isAfter(DateTime.now());
  /* Null until every calorie question is answered. */ ({
    Map<String, dynamic> row,
    String note,
    String blocked
  })? get target => goal.isEmpty ||
          dob == null ||
          heightCm == null ||
          kg == null ||
          activity == 0 ||
          sex.isEmpty ||
          guidance == null
      ? null
      : EnvisionDashboard.calorieGoal(
          born: dob!,
          cm: heightCm!,
          kg: kg!,
          sex: sex,
          activity: activity,
          goal: goal,
          needsGuidance: guidance!);
  String get kcal => target == null || target!.blocked.isNotEmpty
      ? ''
      : '${target!.row['calories']}'
          .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  String tUnit = 'in'; // in | cm

  /// The weight as the person entered it, in their unit, to 0.1.
  double? get weightValue =>
      kg == null ? null : _spR1(wUnit == 'kg' ? kg! : kg! * _spLbPerKg);

  static String iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toDraft() => {
        'primaryGoal': goal,
        'dob': dob == null ? '' : iso(dob!),
        if (heightCm != null) 'heightCm': heightCm,
        'heightUnit': hUnit,
        if (kg != null) 'weightKg': kg,
        'weightUnit': wUnit,
        'measurementsCm': Map<String, double>.from(cm),
        'tapeUnit': tUnit, 'activity': activity, 'formulaSex': sex,
        'calorieTarget': guidance == false ? 'on' : 'off',
        // Older builds read one shared unit preference.
        'unit': wUnit == 'kg' ? 'metric' : 'imperial',
      };

  void fromDraft(Map v) {
    String s(String k) => (v[k] ?? '').toString();
    const legacy = {
      'improve_endurance': 'improve_fitness',
      'feel_healthier': 'improve_fitness'
    };
    final g = legacy[s('primaryGoal')] ?? s('primaryGoal');
    goal = _spGoals.any((x) => x[0] == g) ? g : '';
    if (s('dob').isNotEmpty) dob = DateTime.tryParse(s('dob'));
    final metric = s('unit') == 'metric';
    hUnit = s('heightUnit') == 'cm' || (s('heightUnit').isEmpty && metric)
        ? 'cm'
        : 'ft';
    wUnit = s('weightUnit') == 'kg' || (s('weightUnit').isEmpty && metric)
        ? 'kg'
        : 'lb';
    tUnit = s('tapeUnit') == 'cm' || (s('tapeUnit').isEmpty && metric)
        ? 'cm'
        : 'in';
    if (v['heightCm'] is num) heightCm = (v['heightCm'] as num).toDouble();
    if (v['weightKg'] is num) kg = (v['weightKg'] as num).toDouble();
    if (v['activity'] is num) activity = (v['activity'] as num).toDouble();
    sex = s('formulaSex');
    guidance = s('calorieTarget') == 'on' ? false : null;
    cm.clear();
    final m = v['measurementsCm'];
    if (m is Map) {
      m.forEach((k, val) {
        if (val is num && val > 0 && _spSites.any((x) => x.key == k))
          cm[k.toString()] = val.toDouble();
      });
    }
  }

  /// What finalizeOnboarding receives (inside payload.fitness).
  Map<String, dynamic> toPayload() => {
        'primaryGoal': goal,
        'unit': wUnit == 'kg' ? 'metric' : 'imperial',
        'heightCm': heightCm == null ? null : _spR1(heightCm!),
        'heightUnit': hUnit,
        'weightKg': kg == null ? null : double.parse(kg!.toStringAsFixed(2)),
        'weightValue': weightValue,
        'weightUnit': wUnit,
        'measurementsCm': {for (final e in cm.entries) e.key: _spR1(e.value)},
        'measurementUnit': tUnit,
      };

  /// The first screen with a required answer still missing, or -1.
  int firstMissing() {
    if (goal.isEmpty) return 0;
    if (dob == null) return 1;
    if (heightCm == null) return 2;
    if (kg == null) return 3;
    return -1;
  }
}

/// The phase itself: shared layout (back, logo, 5-part progress, section label, headline, one interaction,
/// Continue) and the five screens.
class _ObStartingPoint extends StatefulWidget {
  const _ObStartingPoint({
    required this.sp,
    required this.sub,
    required this.onSub,
    required this.onChanged,
    required this.onExit,
    required this.onDone,
    required this.primary,
    required this.segmented,
    this.busy = false,
  });
  final _ObSp sp;
  final int sub;
  final ValueChanged<int> onSub; // go to another screen of this phase
  final VoidCallback onChanged; // an answer changed (autosave)
  final VoidCallback onExit; // back from the first screen
  final VoidCallback onDone; // continue from the last screen
  final Widget Function(String label, VoidCallback? onTap) primary;
  final Widget Function(
          List<List<dynamic>> items, String value, ValueChanged<String> onPick)
      segmented;
  final bool busy;
  @override
  State<_ObStartingPoint> createState() => _ObStartingPointState();
}

class _ObStartingPointState extends State<_ObStartingPoint> {
  int _dir = 1;
  String? _active; // hotspot being edited
  bool _more = false;

  _ObSp get sp => widget.sp;

  @override
  void initState() {
    super.initState();
    _more = sp.cm.keys.any((k) => _spSites.any((s) => s.key == k && s.extra));
  }

  @override
  void didUpdateWidget(covariant _ObStartingPoint old) {
    super.didUpdateWidget(old);
    if (old.sub != widget.sub) _dir = widget.sub > old.sub ? 1 : -1;
  }

  void _changed(VoidCallback f) {
    setState(f);
    widget.onChanged();
  }

  void _back() =>
      widget.sub == 0 ? widget.onExit() : widget.onSub(widget.sub - 1);
  void _next() => widget.sub >= _spSubs.length - 1
      ? widget.onDone()
      : widget.onSub(widget.sub + 1);

  bool get _canContinue => switch (widget.sub) {
        0 => sp.goal.isNotEmpty,
        1 => sp.dob != null,
        2 => sp.heightCm != null,
        3 => sp.kg != null,
        _ => true,
      };

  static const _titles = [
    [
      'What’s your goal?',
      'This helps your coach tailor your training and nutrition plan.'
    ],
    [
      'When were you born?',
      'This helps your coach better understand your starting point.'
    ],
    ['What’s your height?', 'This helps establish your physical baseline.'],
    ['What’s your current weight?', 'Every journey has a starting point.'],
    [
      'Add your measurements.',
      'Track key areas to see how your body changes over time.'
    ],
    [
      'Your daily calories.',
      'A starting target from your answers. It adjusts as your weight changes.'
    ],
  ];

  // ---------------------------------------------------------------- layout
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final still = mq.disableAnimations;
    final sub = widget.sub.clamp(0, _spSubs.length - 1);
    final screen = [
      _goalScreen,
      _dobScreen,
      _heightScreen,
      _weightScreen,
      _measureScreen,
      _calorieScreen
    ][sub]();
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
            child: Row(children: [
              IconButton(
                tooltip: 'Back',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.arrow_back_ios_new,
                    size: 22, color: _obInk),
                onPressed: widget.busy ? null : _back,
              ),
              const Spacer(),
              ExcludeSemantics(
                  child: Image.asset(
                      'assets/images/Three_Orange_Slashes_Logo.png',
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      height: 26,
                      fit: BoxFit.contain)),
              const Spacer(),
              const SizedBox(width: 48),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Semantics(
              label:
                  'Your starting point, question ${sub + 1} of ${_spSubs.length}',
              child: Row(children: [
                for (var i = 0; i < _spSubs.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: still ? 0 : 260),
                      curve: Curves.easeOutCubic,
                      height: 4,
                      decoration: BoxDecoration(
                          color: i <= sub ? _obOrange : const Color(0xFFEDEDEF),
                          borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                ],
              ]),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: Duration(milliseconds: still ? 0 : 360),
              reverseDuration: Duration(milliseconds: still ? 0 : 200),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (cur, prev) => Stack(
                  alignment: Alignment.topCenter,
                  children: [...prev, if (cur != null) cur]),
              transitionBuilder: (child, anim) {
                final incoming = child.key == ValueKey('sp$sub');
                final dx = (incoming ? 0.1 : -0.1) * _dir;
                return FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                      position: Tween(
                              begin: Offset(still ? 0 : dx, 0),
                              end: Offset.zero)
                          .animate(anim),
                      child: child),
                );
              },
              child: LayoutBuilder(
                key: ValueKey('sp$sub'),
                builder: (c, box) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 26, 20, 16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight - 42),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('Your starting point',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: _obOrange)),
                          const SizedBox(height: 8),
                          Semantics(
                            header: true,
                            child: Text(_titles[sub][0],
                                style: const TextStyle(
                                    fontSize: 32,
                                    height: 1.12,
                                    fontWeight: FontWeight.w800,
                                    color: _obInk,
                                    letterSpacing: -0.6)),
                          ),
                          const SizedBox(height: 8),
                          Text(_titles[sub][1],
                              style: const TextStyle(
                                  fontSize: 16.5,
                                  height: 1.35,
                                  color: _obGray)),
                          const SizedBox(height: 24),
                          screen,
                        ]),
                  ),
                ),
              ),
            ),
          ),
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(20, 8, 20,
                mq.viewInsets.bottom > 0 ? 10 : mq.padding.bottom + 12),
            child: (widget.sub == 4 && sp.cm.isEmpty) ||
                    (widget.sub == 5 && sp.target == null && !sp.minor)
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    widget.primary('Skip for now', widget.busy ? null : _next),
                    const SizedBox(height: 6),
                    const Text('You can add this anytime in the app.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _obGray, fontSize: 14)),
                  ])
                : widget.primary(
                    'Continue', _canContinue && !widget.busy ? _next : null),
          ),
        ]),
      ),
    );
  }

  // ---------------------------------------------------------------- 1. goal
  Widget _goalScreen() {
    final still = MediaQuery.of(context).disableAnimations;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final g in _spGoals) ...[
        Semantics(
          selected: sp.goal == g[0],
          button: true,
          label: '${g[1]}. ${g[2]}',
          excludeSemantics: true,
          onTap: () {
            HapticFeedback.lightImpact();
            _changed(() => sp.goal = g[0] as String);
          },
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              HapticFeedback.lightImpact();
              _changed(() => sp.goal = g[0] as String);
            },
            child: AnimatedContainer(
              duration: Duration(milliseconds: still ? 0 : 180),
              curve: Curves.easeOut,
              constraints: const BoxConstraints(minHeight: 72),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: sp.goal == g[0] ? _obTint : _obSubtle,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: sp.goal == g[0] ? _obOrange : Colors.transparent,
                    width: 1.5),
              ),
              child: Row(children: [
                Icon(g[3] as IconData, color: _obInk, size: 26),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(g[1] as String,
                            style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: _obInk)),
                        const SizedBox(height: 2),
                        Text(g[2] as String,
                            style: const TextStyle(
                                fontSize: 14, height: 1.3, color: _obGray)),
                      ]),
                ),
                const SizedBox(width: 10),
                AnimatedContainer(
                  duration: Duration(milliseconds: still ? 0 : 180),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: sp.goal == g[0] ? _obOrange : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: sp.goal == g[0]
                            ? _obOrange
                            : const Color(0xFFC4C4CA),
                        width: 2),
                  ),
                  child: sp.goal == g[0]
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : null,
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 10),
      ],
    ]);
  }

  // ---------------------------------------------------------------- 2. date of birth
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
  ];

  DateTime get _latestDob {
    final n = DateTime.now();
    return DateTime(
        n.year - 13, n.month, n.day); // existing eligibility: 13 or older
  }

  int get _firstYear => DateTime.now().year - 100;

  Widget _dobScreen() {
    final shown = sp.dob ?? DateTime(DateTime.now().year - 25, 1, 1);
    final years = _latestDob.year - _firstYear + 1;
    final days = DateUtils.getDaysInMonth(shown.year, shown.month);
    void set(int y, int m, int d) {
      var date = DateTime(y, m, d.clamp(1, DateUtils.getDaysInMonth(y, m)));
      if (date.isAfter(_latestDob)) date = _latestDob;
      _changed(() => sp.dob = date);
    }

    return Column(children: [
      SizedBox(
        height: 240,
        child: Row(children: [
          Expanded(
            flex: 5,
            child: _SpWheel(
              key: const ValueKey('dob-m'),
              count: 12,
              index: shown.month - 1,
              label: (i) => _months[i],
              semantics: 'Month',
              onChanged: (i) => set(shown.year, i + 1, shown.day),
            ),
          ),
          Expanded(
            flex: 2,
            child: _SpWheel(
              key: ValueKey('dob-d$days'),
              count: days,
              index: shown.day - 1,
              label: (i) => '${i + 1}',
              semantics: 'Day',
              onChanged: (i) => set(shown.year, shown.month, i + 1),
            ),
          ),
          Expanded(
            flex: 3,
            child: _SpWheel(
              key: const ValueKey('dob-y'),
              count: years,
              index: (shown.year - _firstYear).clamp(0, years - 1),
              label: (i) => '${_firstYear + i}',
              semantics: 'Year',
              onChanged: (i) => set(_firstYear + i, shown.month, shown.day),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      Text(
        sp.dob == null
            ? 'Scroll to your date of birth'
            : 'Born ${_months[sp.dob!.month - 1]} ${sp.dob!.day}, ${sp.dob!.year}',
        style: TextStyle(
            fontSize: 15,
            color: sp.dob == null ? _obGray : _obInk,
            fontWeight: sp.dob == null ? FontWeight.w400 : FontWeight.w600),
      ),
    ]);
  }

  // ---------------------------------------------------------------- 3. height
  static const _minCm = 120, _maxCm = 230; // 3'11" .. 7'6"

  Widget _heightScreen() {
    final cm = sp.heightCm ?? 170.18; // shown until the person picks: 5 ft 7 in
    final totalIn = (cm / 2.54).round().clamp(47, 90);
    final ft = totalIn ~/ 12, inch = totalIn % 12;
    void setIn(int f, int i) =>
        _changed(() => sp.heightCm = ((f * 12 + i).clamp(47, 90)) * 2.54);
    final value = sp.hUnit == 'cm' ? '${cm.round()} cm' : '$ft ft $inch in';
    return Column(children: [
      widget.segmented(const [
        ['ft', 'ft / in'],
        ['cm', 'cm'],
      ], sp.hUnit, (u) => _changed(() => sp.hUnit = u)),
      const SizedBox(height: 20),
      Semantics(
        label: 'Height',
        value: sp.heightCm == null ? 'Not set' : value,
        increasedValue: 'Taller',
        decreasedValue: 'Shorter',
        onIncrease: () => _changed(() => sp.heightCm = sp.hUnit == 'cm'
            ? (cm.round() + 1).clamp(_minCm, _maxCm).toDouble()
            : (totalIn + 1).clamp(47, 90) * 2.54),
        onDecrease: () => _changed(() => sp.heightCm = sp.hUnit == 'cm'
            ? (cm.round() - 1).clamp(_minCm, _maxCm).toDouble()
            : (totalIn - 1).clamp(47, 90) * 2.54),
        child: SizedBox(
          height: 240,
          child: sp.hUnit == 'cm'
              ? Row(children: [
                  const Spacer(),
                  SizedBox(
                    width: 120,
                    child: _SpWheel(
                      key: const ValueKey('h-cm'),
                      count: _maxCm - _minCm + 1,
                      index: (cm.round() - _minCm).clamp(0, _maxCm - _minCm),
                      label: (i) => '${_minCm + i}',
                      big: true,
                      onChanged: (i) =>
                          _changed(() => sp.heightCm = (_minCm + i).toDouble()),
                    ),
                  ),
                  const _SpUnit('cm'),
                  const Spacer(),
                ])
              : Row(children: [
                  const Spacer(),
                  SizedBox(
                    width: 84,
                    child: _SpWheel(
                      key: const ValueKey('h-ft'),
                      count: 4, // 4..7 ft
                      index: (ft - 4).clamp(0, 3),
                      label: (i) => '${4 + i}',
                      big: true,
                      onChanged: (i) => setIn(4 + i, inch),
                    ),
                  ),
                  const _SpUnit('ft'),
                  const SizedBox(width: 18),
                  SizedBox(
                    width: 84,
                    child: _SpWheel(
                      key: const ValueKey('h-in'),
                      count: 12,
                      index: inch,
                      label: (i) => '$i',
                      big: true,
                      onChanged: (i) => setIn(ft, i),
                    ),
                  ),
                  const _SpUnit('in'),
                  const Spacer(),
                ]),
        ),
      ),
      const SizedBox(height: 14),
      Text(sp.heightCm == null ? 'Scroll to your height' : value,
          style: TextStyle(
              fontSize: 15,
              color: sp.heightCm == null ? _obGray : _obInk,
              fontWeight:
                  sp.heightCm == null ? FontWeight.w400 : FontWeight.w600)),
    ]);
  }

  // ---------------------------------------------------------------- 4. weight
  int get _minW => sp.wUnit == 'kg' ? 25 : 55;
  int get _maxW => sp.wUnit == 'kg' ? 300 : 660;

  void _setWeight(double v) {
    final clamped = v.clamp(_minW.toDouble(), _maxW + 0.9);
    _changed(() => sp.kg = sp.wUnit == 'kg' ? clamped : clamped / _spLbPerKg);
  }

  Future<void> _typeWeight() async {
    final c = TextEditingController(
        text: sp.weightValue == null ? '' : _spNum(sp.weightValue!));
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Enter your weight',
            style: TextStyle(fontWeight: FontWeight.w700, color: _obInk)),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
              suffixText: sp.wUnit,
              hintText: sp.wUnit == 'kg' ? 'e.g. 72.5' : 'e.g. 160.5'),
          onSubmitted: (t) => Navigator.pop(
              ctx, double.tryParse(t.trim().replaceAll(',', '.'))),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: _obGray))),
          TextButton(
            onPressed: () => Navigator.pop(
                ctx, double.tryParse(c.text.trim().replaceAll(',', '.'))),
            child: const Text('Done',
                style:
                    TextStyle(color: _obOrange, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (v != null && v >= _minW && v <= _maxW + 0.9) _setWeight(v);
  }

  Widget _weightScreen() {
    final shown = sp.weightValue ??
        (sp.wUnit == 'kg' ? 75.0 : 165.0); // shown until the person picks
    final whole = shown.floor().clamp(_minW, _maxW);
    final tenth = ((shown - shown.floor()) * 10).round().clamp(0, 9);
    final label = '${_spNum(shown)} ${sp.wUnit}';
    return Column(children: [
      widget.segmented(const [
        ['lb', 'lb'],
        ['kg', 'kg'],
      ], sp.wUnit, (u) => _changed(() => sp.wUnit = u)),
      const SizedBox(height: 20),
      Semantics(
        label: 'Weight',
        value: sp.kg == null ? 'Not set' : label,
        increasedValue: 'Heavier',
        decreasedValue: 'Lighter',
        onIncrease: () => _setWeight(whole + 1.0 + tenth / 10),
        onDecrease: () => _setWeight(whole - 1.0 + tenth / 10),
        child: SizedBox(
          height: 260,
          child: Row(children: [
            const Spacer(),
            SizedBox(
              width: 120,
              child: _SpWheel(
                key: ValueKey('w-${sp.wUnit}'),
                count: _maxW - _minW + 1,
                index: whole - _minW,
                label: (i) => '${_minW + i}',
                big: true,
                onChanged: (i) => _setWeight(_minW + i + tenth / 10),
              ),
            ),
            const Text('.',
                style: TextStyle(
                    fontSize: 34, fontWeight: FontWeight.w800, color: _obInk)),
            SizedBox(
              width: 56,
              child: _SpWheel(
                key: ValueKey('w-d-${sp.wUnit}'),
                count: 10,
                index: tenth,
                label: (i) => '$i',
                big: true,
                onChanged: (i) => _setWeight(whole + i / 10),
              ),
            ),
            _SpUnit(sp.wUnit),
            const Spacer(),
          ]),
        ),
      ),
      const SizedBox(height: 6),
      TextButton(
        onPressed: _typeWeight,
        style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
        child: Text(
            sp.kg == null ? 'Type your weight instead' : 'Type it instead',
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600, color: _obOrange)),
      ),
      if (sp.kg == null)
        const Text('Scroll to your weight',
            style: TextStyle(fontSize: 15, color: _obGray)),
    ]);
  }

  // ---------------------------------------------------------------- 5. measurements (optional)
  Future<void> _measure(_SpSite s) async {
    HapticFeedback.selectionClick();
    setState(() => _active = s.key);
    final res = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) => _SpMeasureSheet(
          site: s,
          cm: sp.cm[s.key],
          unit: sp.tUnit,
          segmented: widget.segmented,
          primary: widget.primary),
    );
    if (!mounted) return;
    setState(() => _active = null);
    if (res is List && res.length == 2) {
      HapticFeedback.lightImpact();
      _changed(() {
        sp.tUnit = res[1] as String;
        sp.cm[s.key] = res[0] as double;
      });
    } else if (res == 'remove') {
      _changed(() => sp.cm.remove(s.key));
    }
  }

  String _cmLabel(double cm) =>
      sp.tUnit == 'cm' ? '${_spNum(cm)} cm' : '${_spNum(cm / 2.54)} in';

  /* 6. calorie target: the shared formula, live as they answer */ Widget
      _calorieScreen() {
    if (sp.minor) {
      return const Text(
          'We don’t estimate calorie targets for anyone under 18. Your coach, a parent or a doctor can guide you.',
          style: TextStyle(fontSize: 17, height: 1.45, color: _obInk));
    }
    Widget head(String t, [String sub = '']) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w700, color: _obInk)),
          if (sub.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(sub,
                    style: const TextStyle(
                        fontSize: 14.5, height: 1.35, color: _obGray))),
        ]));
    final t = sp.target;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('How active are you?',
          style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.w700, color: _obInk)),
      const SizedBox(height: 4),
      for (final a in const [
        (1.2, 'Mostly sitting', 'Little or no exercise'),
        (1.375, 'Lightly active', 'Light exercise 1 to 3 days a week'),
        (1.55, 'Active', 'Exercise 3 to 5 days a week'),
        (1.725, 'Very active', 'Hard exercise 6 to 7 days a week')
      ])
        Semantics(
            button: true,
            selected: sp.activity == a.$1,
            child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  _changed(() => sp.activity = a.$1);
                },
                child: Container(
                    constraints: const BoxConstraints(minHeight: 60),
                    decoration: const BoxDecoration(
                        border: Border(bottom: BorderSide(color: _obLine))),
                    child: Row(children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                            Text(a.$2,
                                style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w600,
                                    color: _obInk)),
                            Text(a.$3,
                                style: const TextStyle(
                                    fontSize: 14, color: _obGray)),
                          ])),
                      Icon(
                          sp.activity == a.$1
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: sp.activity == a.$1
                              ? _obOrange
                              : const Color(0xFFC4C4CA),
                          size: 24),
                    ])))),
      head('For the formula',
          'It has a male and a female version. We save your choice only to keep your target up to date.'),
      widget.segmented(const [
        ['female', 'Female'],
        ['male', 'Male'],
        ['none', 'Rather not say']
      ], sp.sex, (v) => _changed(() => sp.sex = v)),
      head('Do any of these apply to you?',
          'Pregnant or breastfeeding, a current or past eating disorder, or a condition that affects how you should eat. If you choose Yes, we won’t set a target or save that answer.'),
      widget.segmented(const [
        ['no', 'No'],
        ['yes', 'Yes']
      ], sp.guidance == null ? '' : (sp.guidance! ? 'yes' : 'no'),
          (v) => _changed(() => sp.guidance = v == 'yes')),
      if (t != null)
        Semantics(
            liveRegion: true,
            child: Padding(
                padding: const EdgeInsets.only(top: 26),
                child: t.blocked.isNotEmpty
                    ? const Text(
                        'An automatic target isn’t right for your situation. A doctor or dietitian can set one with you, and you can enter it in Nutrition.',
                        style: TextStyle(
                            fontSize: 16.5, height: 1.45, color: _obInk))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            const Text('Your starting target',
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: _obOrange)),
                            Text('${sp.kcal} kcal a day',
                                style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                    color: _obInk)),
                            const SizedBox(height: 4),
                            Text(
                                'Protein ${t.row['protein']} g  ·  Carbs ${t.row['carbs']} g  ·  Fat ${t.row['fat']} g',
                                style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600,
                                    color: _obInk)),
                            const SizedBox(height: 8),
                            Text(
                                '${t.note}${t.note.isEmpty ? '' : ' '}This is an estimate, not medical advice. You or your coach can change it anytime.',
                                style: const TextStyle(
                                    fontSize: 14.5,
                                    height: 1.4,
                                    color: _obGray)),
                          ]))),
    ]);
  }

  Widget _measureScreen() {
    final sites = _spSites
        .where((s) => _more || !s.extra || sp.cm.containsKey(s.key))
        .toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
              color: _obSubtle, borderRadius: BorderRadius.circular(999)),
          child: const Text('Optional',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: _obGray)),
        ),
        const SizedBox(width: 8),
        const Expanded(
            child: Text('Tap an area to add it. Skip anything you like.',
                style: TextStyle(fontSize: 14, color: _obGray))),
      ]),
      const SizedBox(height: 16),
      Center(
        child: SizedBox(
          width: 210,
          height: 400,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
                child: CustomPaint(
                    painter: _SpFigurePainter(
                        band: _active == null
                            ? null
                            : _spSites.firstWhere((s) => s.key == _active)))),
            for (final s in sites)
              Positioned(
                left: s.x * 210 - 22,
                top: s.y * 400 - 22,
                child: _SpHotspot(
                    site: s,
                    done: sp.cm.containsKey(s.key),
                    active: _active == s.key,
                    onTap: () => _measure(s)),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 18),
      for (final s in sites) ...[
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _measure(s),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(children: [
              Icon(
                  sp.cm.containsKey(s.key)
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: sp.cm.containsKey(s.key)
                      ? _obOrange
                      : const Color(0xFFC4C4CA),
                  size: 22),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(s.label,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: _obInk))),
              Text(sp.cm.containsKey(s.key) ? _cmLabel(sp.cm[s.key]!) : 'Add',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: sp.cm.containsKey(s.key) ? _obInk : _obOrange)),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: _obGray, size: 20),
            ]),
          ),
        ),
        const Divider(height: 1, color: _obLine),
      ],
      if (!_more)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _more = true),
            style: TextButton.styleFrom(minimumSize: const Size(44, 48)),
            icon: const Icon(Icons.add, color: _obOrange, size: 20),
            label: const Text('Add more measurements',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _obOrange)),
          ),
        ),
    ]);
  }
}

/// Unit label next to a wheel.
class _SpUnit extends StatelessWidget {
  const _SpUnit(this.unit);
  final String unit;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 6),
        child: Text(unit,
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.w600, color: _obGray)),
      );
}

/// Native-style wheel: momentum, snapping, a haptic tick per value, the selected value large and dark,
/// neighbours fading with distance.
class _SpWheel extends StatefulWidget {
  const _SpWheel(
      {super.key,
      required this.count,
      required this.index,
      required this.label,
      required this.onChanged,
      this.big = false,
      this.semantics});
  final int count, index;
  final String Function(int i) label;
  final ValueChanged<int> onChanged;
  final bool big;
  final String? semantics;
  @override
  State<_SpWheel> createState() => _SpWheelState();
}

class _SpWheelState extends State<_SpWheel> {
  late final FixedExtentScrollController _c;
  late int _sel;

  @override
  void initState() {
    super.initState();
    _sel = widget.index.clamp(0, widget.count - 1);
    _c = FixedExtentScrollController(initialItem: _sel);
  }

  @override
  void didUpdateWidget(covariant _SpWheel old) {
    super.didUpdateWidget(old);
    final want = widget.index.clamp(0, widget.count - 1);
    // Follow changes made elsewhere (typed value, accessibility actions) without fighting a drag. The jump
    // happens after this frame and its change event is ignored, so the parent isn't updated mid-build.
    if (want != _sel &&
        _c.hasClients &&
        !_c.position.isScrollingNotifier.value) {
      _sel = want;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_c.hasClients || _c.selectedItem == _sel) return;
        _jumping = true;
        _c.jumpToItem(_sel);
        _jumping = false;
      });
    }
  }

  bool _jumping = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ext = widget.big ? 52.0 : 44.0;
    return CupertinoPicker.builder(
      scrollController: _c,
      itemExtent: ext,
      diameterRatio: 1.6,
      squeeze: 1.0,
      useMagnifier: false,
      selectionOverlay: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
            color: const Color(0x0F0B0B0B),
            borderRadius: BorderRadius.circular(12)),
      ),
      onSelectedItemChanged: (i) {
        if (_jumping) return;
        HapticFeedback.selectionClick();
        setState(() => _sel = i);
        widget.onChanged(i);
      },
      childCount: widget.count,
      itemBuilder: (c, i) {
        final d = (i - _sel).abs();
        final selected = d == 0;
        return Center(
          child: Text(
            widget.label(i),
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: TextStyle(
              fontSize:
                  selected ? (widget.big ? 34 : 22) : (widget.big ? 26 : 19),
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              color: selected
                  ? _obInk
                  : _obGray.withOpacity(d == 1
                      ? 0.75
                      : d == 2
                          ? 0.45
                          : 0.25),
            ),
          ),
        );
      },
    );
  }
}

/// A tappable measurement point on the figure: empty ring, orange with a tick when measured, larger while open.
class _SpHotspot extends StatelessWidget {
  const _SpHotspot(
      {required this.site,
      required this.done,
      required this.active,
      required this.onTap});
  final _SpSite site;
  final bool done, active;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    return Semantics(
      button: true,
      label: '${site.label}${done ? ', measured' : ', not measured'}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: AnimatedScale(
              scale: active ? 1.25 : 1,
              duration: Duration(milliseconds: still ? 0 : 200),
              curve: Curves.easeOutBack,
              child: AnimatedContainer(
                duration: Duration(milliseconds: still ? 0 : 200),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: done ? _obOrange : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color:
                          done || active ? _obOrange : const Color(0xFFB9B9C0),
                      width: 2),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 4,
                        offset: Offset(0, 1))
                  ],
                ),
                child: done
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Neutral, non-athletic front-view figure. With [band], draws the tape line across that spot.
class _SpFigurePainter extends CustomPainter {
  const _SpFigurePainter({this.band});
  final _SpSite? band;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final body = Paint()..color = const Color(0xFFE6E6EA);
    final limb = Paint()
      ..color = const Color(0xFFE6E6EA)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    Offset p(double x, double y) => Offset(x * w, y * h);

    canvas.drawCircle(p(0.5, 0.075), h * 0.05, body); // head
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTRB(0.455 * w, 0.115 * h, 0.545 * w, 0.17 * h),
            Radius.circular(w * 0.03)),
        body); // neck
    final torso = Path()
      ..moveTo(0.3 * w, 0.2 * h)
      ..quadraticBezierTo(0.5 * w, 0.165 * h, 0.7 * w, 0.2 * h)
      ..quadraticBezierTo(0.67 * w, 0.31 * h, 0.645 * w, 0.39 * h)
      ..quadraticBezierTo(0.68 * w, 0.45 * h, 0.68 * w, 0.5 * h)
      ..lineTo(0.32 * w, 0.5 * h)
      ..quadraticBezierTo(0.32 * w, 0.45 * h, 0.355 * w, 0.39 * h)
      ..quadraticBezierTo(0.33 * w, 0.31 * h, 0.3 * w, 0.2 * h)
      ..close();
    canvas.drawPath(torso, body);
    limb.strokeWidth = 0.085 * w; // arms
    canvas.drawLine(p(0.28, 0.215), p(0.225, 0.35), limb);
    canvas.drawLine(p(0.72, 0.215), p(0.775, 0.35), limb);
    limb.strokeWidth = 0.07 * w;
    canvas.drawLine(p(0.225, 0.35), p(0.175, 0.5), limb);
    canvas.drawLine(p(0.775, 0.35), p(0.825, 0.5), limb);
    limb.strokeWidth = 0.13 * w; // legs
    canvas.drawLine(p(0.41, 0.51), p(0.41, 0.71), limb);
    canvas.drawLine(p(0.59, 0.51), p(0.59, 0.71), limb);
    limb.strokeWidth = 0.095 * w;
    canvas.drawLine(p(0.41, 0.71), p(0.41, 0.93), limb);
    canvas.drawLine(p(0.59, 0.71), p(0.59, 0.93), limb);

    final b = band;
    if (b != null) {
      final tape = Paint()
        ..color = _obOrange
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p(b.x - b.w, b.y), p(b.x + b.w, b.y), tape);
    }
  }

  @override
  bool shouldRepaint(covariant _SpFigurePainter old) =>
      old.band?.key != band?.key;
}

/// Bottom sheet for one measurement: where to put the tape, a wheel (whole + tenth), in / cm, save or remove.
/// Pops [cm, unit] on save, 'remove', or null on cancel.
class _SpMeasureSheet extends StatefulWidget {
  const _SpMeasureSheet(
      {required this.site,
      required this.cm,
      required this.unit,
      required this.segmented,
      required this.primary});
  final _SpSite site;
  final double? cm;
  final String unit;
  final Widget Function(
          List<List<dynamic>> items, String value, ValueChanged<String> onPick)
      segmented;
  final Widget Function(String label, VoidCallback? onTap) primary;
  @override
  State<_SpMeasureSheet> createState() => _SpMeasureSheetState();
}

class _SpMeasureSheetState extends State<_SpMeasureSheet> {
  late String _unit = widget.unit;
  double? _cm; // set once the person picks a value
  @override
  void initState() {
    super.initState();
    _cm = widget.cm;
  }

  // Wheel ranges per unit.
  int get _min => _unit == 'cm' ? 10 : 4;
  int get _max => _unit == 'cm' ? 200 : 80;
  double _shown() {
    final cm = _cm ?? _typical();
    return _spR1(_unit == 'cm' ? cm : cm / 2.54);
  }

  // Where the wheel starts before anything is picked (not saved unless the person picks it).
  double _typical() {
    const t = {
      'chest': 96.0,
      'waist': 84.0,
      'hips': 98.0,
      'neck': 38.0,
      'shoulders': 112.0
    };
    final k = widget.site.key;
    return t[k] ??
        (k.startsWith('upper_arm')
            ? 31.0
            : k.startsWith('thigh')
                ? 56.0
                : k.startsWith('forearm')
                    ? 27.0
                    : 37.0);
  }

  void _set(double v) => setState(() => _cm = _unit == 'cm' ? v : v * 2.54);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final v = _shown();
    final whole = v.floor().clamp(_min, _max);
    final tenth = ((v - v.floor()) * 10).round().clamp(0, 9);
    return Container(
      decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.fromLTRB(24, 12, 24, mq.padding.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                  child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: _obLine,
                          borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 18),
              Text('${widget.site.label} circumference',
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _obInk)),
              const SizedBox(height: 6),
              Text(widget.site.how,
                  style: const TextStyle(
                      fontSize: 15, height: 1.4, color: _obGray)),
              const SizedBox(height: 14),
              Center(
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                      color: _obSubtle,
                      borderRadius: BorderRadius.circular(18)),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: ExcludeSemantics(
                      child: Transform.scale(
                        // Zoom into the area being measured.
                        scale: 1.9,
                        alignment: Alignment(
                            widget.site.x * 2 - 1, widget.site.y * 2 - 1),
                        child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: CustomPaint(
                                painter: _SpFigurePainter(band: widget.site))),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              widget.segmented(const [
                ['in', 'in'],
                ['cm', 'cm'],
              ], _unit, (u) => setState(() => _unit = u)),
              const SizedBox(height: 8),
              Semantics(
                label: widget.site.label,
                value: _cm == null ? 'Not set' : '${_spNum(v)} $_unit',
                increasedValue: '${_spNum(whole + 1.0 + tenth / 10)} $_unit',
                decreasedValue: '${_spNum(whole - 1.0 + tenth / 10)} $_unit',
                onIncrease: () => _set(whole + 1.0 + tenth / 10),
                onDecrease: () => _set(whole - 1.0 + tenth / 10),
                child: SizedBox(
                  height: 190,
                  child: Row(children: [
                    const Spacer(),
                    SizedBox(
                      width: 100,
                      child: _SpWheel(
                        key: ValueKey('m-$_unit'),
                        count: _max - _min + 1,
                        index: whole - _min,
                        label: (i) => '${_min + i}',
                        big: true,
                        onChanged: (i) => _set(_min + i + tenth / 10),
                      ),
                    ),
                    const Text('.',
                        style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            color: _obInk)),
                    SizedBox(
                      width: 52,
                      child: _SpWheel(
                        key: ValueKey('m-d-$_unit'),
                        count: 10,
                        index: tenth,
                        label: (i) => '$i',
                        big: true,
                        onChanged: (i) => _set(whole + i / 10),
                      ),
                    ),
                    _SpUnit(_unit),
                    const Spacer(),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              widget.primary(
                  'Save measurement',
                  _cm == null
                      ? null
                      : () => Navigator.pop(context, [_spR1(_cm!), _unit])),
              const SizedBox(height: 4),
              Row(children: [
                if (widget.cm != null)
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context, 'remove'),
                      style:
                          TextButton.styleFrom(minimumSize: const Size(44, 48)),
                      child: const Text('Remove',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _obRed)),
                    ),
                  ),
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style:
                        TextButton.styleFrom(minimumSize: const Size(44, 48)),
                    child: const Text('Cancel',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _obGray)),
                  ),
                ),
              ]),
            ]),
      ),
    );
  }
}
