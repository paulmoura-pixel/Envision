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

import 'dart:ui' as ui;
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'package:go_router/go_router.dart';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:camera/camera.dart';
import 'dart:io' show File, Directory;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/auth/firebase_auth/auth_util.dart';
import 'package:firebase_auth/firebase_auth.dart';

const _kOrange = Color(0xFFFF6500);
const _kInk = Color(0xFF0B0B0B);
const _kGray = Color(0xFF85858D);
const _kSubtle = Color(0xFFF7F7F8);
const _kLine = Color(0xFFEEEEF0);
const _kGreen = Color(0xFF16A34A);

/// Whole Envision client dashboard (Nutrition / Training / Progress) as one
/// widget.
///
/// Reads Firestore itself (users, food_logs, nutrition_goals, workout_plans,
/// workout_exercises, body_measurements, progress_photos) for the signed-in
/// client. Set Width/Height to infinity. Only the action callbacks are
/// parameters.
class EnvisionDashboard extends StatefulWidget {
  const EnvisionDashboard({
    super.key,
    this.width,
    this.height,
    this.onPlus,
    this.onCoach,
    this.onHome,
    this.onDateChanged,
    this.onMealTap,
    this.onNotes,
    this.onLogWorkout,
    this.onUploadVideo,
    this.onLogMeasurements,
    this.onLogPhoto,
    this.onBodyComp,
    this.onSeeAllPhotos,
    this.onExerciseToggled,
    this.onSetGoal,
  });

  final double? width;
  final double? height;
  /* The one calorie formula, shared with onboarding. */ static ({
    Map<String, dynamic> row,
    String note,
    String blocked
  }) calorieGoal(
      {required DateTime born,
      required double cm,
      required double kg,
      double? loggedKg,
      required String sex,
      required double activity,
      required String goal,
      bool needsGuidance = false}) {
    final age = _ageOn(born, DateTime.now());
    final want = _eGoalOf(goal) ?? _EGoal.maintain;
    final r = _Estimate.of(
        age: age,
        cm: cm,
        kg: kg,
        sex: sex,
        activity: activity,
        goal: want,
        needsGuidance: needsGuidance);
    return (
      blocked: r.blocked,
      note: r.note,
      row: {
        'calories': r.target,
        'protein': r.protein,
        'carbs': r.carbs,
        'fat': r.fat,
        'mode': 'custom',
        'source': 'estimate',
        'estimate': {
          'formula': 'mifflin_st_jeor',
          'resting': r.bmr,
          'maintenance': r.maintenance,
          'goal': r.goal.name,
          'activity': activity,
          'auto': true,
          'wanted': want.name,
          'sex': sex,
          'born': Timestamp.fromDate(born),
          'age': age,
          'height_cm': cm,
          'weight_kg': kg,
          'logged_kg': loggedKg ?? kg,
          'macros': [r.target, r.protein, r.carbs, r.fat]
        }
      }
    );
  }

  final Future Function()? onPlus;
  final Future Function()? onCoach;
  final Future Function()? onHome;
  final Future Function()? onDateChanged;
  final Future Function()? onMealTap;
  final Future Function()? onNotes;
  final Future Function()? onLogWorkout;
  final Future Function()? onUploadVideo;
  final Future Function()? onLogMeasurements;
  final Future Function()? onLogPhoto;
  final Future Function()? onBodyComp;
  final Future Function()? onSeeAllPhotos;
  final Future Function()? onExerciseToggled;
  final Future Function()? onSetGoal;

  @override
  State<EnvisionDashboard> createState() => _EnvisionDashboardState();
}

class _D {
  String? userName;
  String? avatarUrl;
  int? caloriesConsumed;
  int? calorieGoal;
  double? proteinNow;
  double? proteinGoal;
  double? carbsNow;
  double? carbsGoal;
  double? fatNow;
  double? fatGoal;
  List<String>? mealTitles;
  List<String>? mealDescriptions;
  List<int>? mealKcals;
  List<String>? mealImages;
  String? workoutTitle;
  int? workoutMinutes;
  String? workoutType;
  String? workoutFocus;
  List<String>? exerciseNames;
  List<String>? exerciseDetails;
  List<bool>? exerciseDone;
  String? weight;
  String? bodyFat;
  String? muscle;
  String? bmi;
  String? weightDelta;
  String? bodyFatDelta;
  String? muscleDelta;
  List<String>? photoUrls;
  List<String>? photoLabels;
  List<double>? weightSeries;
  List<double>? muscleSeries;
  List<double>? bodyFatSeries;
  List<String>? seriesLabels;
  Future Function()? onPlus;
  Future Function()? onCoach;
  Future Function()? onHome;
  Future Function()? onDateChanged;
  Future Function()? onMealTap;
  Future Function()? onNotes;
  Future Function()? onLogWorkout;
  Future Function()? onUploadVideo;
  Future Function()? onLogMeasurements;
  Future Function()? onLogPhoto;
  Future Function()? onBodyComp;
  Future Function()? onSeeAllPhotos;
  Future Function()? onExerciseToggled;
}

class _EnvisionDashboardState extends State<EnvisionDashboard> {
  int _tab = 0;
  int _metric = 0;
  bool _loaded = false;
  late DateTime _date;
  Timer? _clock;
  String _lastGreeting = '';
  List<bool>? _done;
  bool _roleChecked = false;

  final _d = _D();
  final List<StreamSubscription> _subs = [];
  Map<String, dynamic> _user = {};
  List<Map<String, dynamic>> _food = [],
      _goals = [],
      _plans = [],
      _meas = [],
      _photos = [];
  final Map<String, List<Map<String, dynamic>>> _exercises = {};
  List<Map<String, dynamic>> _elogs = [];
  final Set<String> _loadingPlans = {};
  List<Map<String, dynamic>> _notes = [], _comments = [];
  List<DocumentReference> _mealRefs = [];
  final Map<String, Map<String, dynamic>> _people = {};
  final Set<String> _ready = {};
  final Set<String> _exSeen = {};
  bool _gaveUp = false;
  bool get _coreReady => _ready
      .containsAll(const ['food_logs', 'workout_plans', 'nutrition_goals']);

  /// Full-screen skeleton until the user, meals, goals and plans have each delivered a first snapshot
  /// (from the on-device cache when there is one). A short timeout keeps a brand-new / offline user from waiting.
  bool get _showSkeleton => !_loaded || (!_coreReady && !_gaveUp);
  bool get _exercisesLoading => _exLoadingFor(_todayPlan);

  void _saveMem() {
    final me = currentUserReference;
    if (me == null) return;
    if (_EnvMem.uid != me.id) _EnvMem.clear();
    _EnvMem.uid = me.id;
    _EnvMem.user = _user;
    _EnvMem.food = _food;
    _EnvMem.goals = _goals;
    _EnvMem.plans = _plans;
    _EnvMem.meas = _meas;
    _EnvMem.photos = _photos;
    _EnvMem.elogs = _elogs;
    _EnvMem.vids = _vids;
    _EnvMem.wsessions = _wsessions;
    _EnvMem.notes = _notes;
    _EnvMem.comments = _comments;
    _EnvMem.exercises.addAll(_exercises);
    _EnvMem.people.addAll(_people);
    _EnvMem.ready.addAll(_ready);
  }

  void _seedFromMemory() {
    final me = currentUserReference;
    if (me == null || _EnvMem.uid != me.id || _EnvMem.user.isEmpty) return;
    _user = _EnvMem.user;
    _food = _EnvMem.food;
    _goals = _EnvMem.goals;
    _plans = _EnvMem.plans;
    _meas = _EnvMem.meas;
    _photos = _EnvMem.photos;
    _elogs = _EnvMem.elogs;
    _vids = _EnvMem.vids;
    _wsessions = _EnvMem.wsessions;
    _notes = _EnvMem.notes;
    _comments = _EnvMem.comments;
    _exercises.addAll(_EnvMem.exercises);
    _people.addAll(_EnvMem.people);
    _ready.addAll(_EnvMem.ready);
    _loaded = true;
    _recompute();
  }

  DateTime _winStart = DateTime.now().subtract(const Duration(days: 60));
  final List<StreamSubscription> _winSubs = [];

  /// The four collections that grow without limit are read for a recent window only (60 days by default),
  /// so a cold start reads a few dozen documents instead of the whole history. Going back to an older date
  /// widens the window. If the composite index is not built yet, the plain query is used instead.
  void _listenWindowed() {
    for (final s in _winSubs) {
      s.cancel();
    }
    _winSubs.clear();
    final me = currentUserReference;
    if (me == null) return;
    final db = FirebaseFirestore.instance;
    void win(String name, String field,
        void Function(List<Map<String, dynamic>>) set,
        {bool windowed = true}) {
      Query q = db.collection(name).where('client', isEqualTo: me);
      if (windowed)
        q = q.where(field,
            isGreaterThanOrEqualTo: Timestamp.fromDate(_winStart));
      _winSubs.add(q.snapshots().listen((snap) {
        set(snap.docs.map((e) {
          final m = Map<String, dynamic>.from(e.data() as Map);
          m['__ref'] = e.reference;
          if (e.metadata.hasPendingWrites) m['__pending'] = true;
          return m;
        }).toList());
        _ready.add(name);
        _recompute();
        if (name == 'workout_plans') _loadExercises();
      }, onError: (_) {
        if (windowed) {
          win(name, field, set, windowed: false);
        } else {
          _ready.add(name);
          if (mounted) setState(() {});
        }
      }));
    }

    win('food_logs', 'logged_at', (r) => _food = r);
    win('workout_plans', 'scheduled_date', (r) => _plans = r);
    win('exercise_logs', 'logged_at', (r) => _elogs = r);
    win('workout_sessions', 'updated_at', (r) => _wsessions = r);
  }

  Widget _exerciseSkeletonRow() => _Pulse(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(children: [
            _sk(66, 56, 10),
            const SizedBox(width: 14),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _sk(170, 16),
              const SizedBox(height: 8),
              _sk(110, 13)
            ]),
          ]),
        ),
      );
  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _date = DateTime(n.year, n.month, n.day);
    _lastGreeting = _greeting;
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted) return;
      final g = _greeting;
      if (g != _lastGreeting) {
        _lastGreeting = g;
        setState(() {});
      }
    });
    _seedFromMemory();
    _listen();
    _nutLogs = () => _food;
    _NutStore.start();
    _NxStore.start();
    _listenUnread();
    _loadReadNotes();
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted && !_gaveUp) setState(() => _gaveUp = true);
    });
    Future.delayed(const Duration(seconds: 6), () {
      if (mounted && !_loaded) setState(() => _loaded = true);
    });
  }

  @override
  void dispose() {
    _unreadSub?.cancel();
    _clock?.cancel();
    for (final s in _winSubs) {
      s.cancel();
    }
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  Future<void> _openCoachChat([_ChatQuote? quote]) async {
    final me = currentUserReference;
    final coach = _user['coach'];
    if (me == null || coach is! DocumentReference) {
      _envBanner(context, 'info', 'No coach yet',
          message:
              'Join your coach with their invite code to start messaging.');
      return;
    }
    final cp = _person(coach);
    await Navigator.of(context, rootNavigator: true).push(CupertinoPageRoute(
        builder: (_) => DefaultTextStyle.merge(
            style: const TextStyle(fontFamily: 'Geist'),
            child: _CoachChatPage(
                coachRef: coach,
                coachName: (cp['display_name'] ?? '').toString().trim(),
                coachPhoto: (cp['photo_url'] ?? '').toString(),
                quote: quote,
                onOpenQuote: _openQuoted,
                onCoachProfile: () => _openMyCoach()))));
  }

  bool _openingQuote = false;

  /// Opens the meal, note or form review quoted in a chat message.
  Future<void> _openQuoted(_ChatQuote q, DateTime sentAt) async {
    if (_openingQuote) return;
    _openingQuote = true;
    try {
      if (!await _findQuoted(q, sentAt) && mounted) {
        _envBanner(context, 'info', 'This is no longer available');
      }
    } on TimeoutException {
      _quoteOffline();
    } on FirebaseException {
      _quoteOffline();
    } finally {
      _openingQuote = false;
    }
  }

  void _quoteOffline() {
    if (!mounted) return;
    _envBanner(context, 'error', 'Couldn’t open this comment',
        message: 'Check your connection and try again.');
  }

  /// The same words can be on several items: the newest one written before the reply wins.
  Future<bool> _findQuoted(_ChatQuote q, DateTime sentAt) async {
    Map<String, dynamic>? pick(List<Map<String, dynamic>> rows) {
      if (rows.isEmpty) return null;
      DateTime made(Map<String, dynamic> c) =>
          _dt(c['createdAt']) ?? _stampOf(c);
      final before = rows.where((c) => !made(c).isAfter(sentAt)).toList();
      return (before.isEmpty ? rows : before)
          .reduce((a, b) => made(b).isAfter(made(a)) ? b : a);
    }

    if (q.kind == 'note') {
      final n = pick(_noteList.where((n) => q.quotes(n['content'])).toList());
      if (n == null) return false;
      unawaited(_openNote(n));
      return true;
    }
    if (q.kind == 'comment') {
      final all = _comments
          .where((c) => q.quotes(c['content']) && _asRef(c['mealRef']) != null)
          .toList();
      final named = all.where((c) {
        final id = _asRef(c['mealRef'])!.id;
        return _food.any((f) =>
            _asRef(f['__ref'])?.id == id && q.isOn(_MealDraft.fromDoc(f).name));
      }).toList();
      final meal = _asRef(pick(named.isEmpty ? all : named)?['mealRef']);
      return meal != null && await _openMealRef(meal, toFeedback: true);
    }
    final vids = _vids
        .where((v) =>
            _asRef(v['__ref']) != null &&
            q.isOn((v['exercise_name'] ?? 'form check').toString()))
        .toList()
      ..sort((a, b) =>
          _wkMillis(b['uploaded_at']).compareTo(_wkMillis(a['uploaded_at'])));
    for (final v in vids) {
      if (vids.length > 1) {
        final f = await FirebaseFirestore.instance
            .collection('exercise_feedback')
            .where('submission', isEqualTo: v['__ref'])
            .where('published', isEqualTo: true)
            .get()
            .timeout(const Duration(seconds: 10));
        if (!f.docs.any((d) => q.quotes(d.data()['comment']))) continue;
        if (!mounted) return true;
      }
      unawaited(_openFormReview(v));
      return true;
    }
    return false;
  }

  /// Unread messages from the coach (the Coach tab shows a dot). Equality filters only: no index needed.
  int _unreadMsgs = 0;
  StreamSubscription? _unreadSub;
  void _listenUnread() {
    final me = currentUserReference;
    if (me == null) return;
    _unreadSub?.cancel();
    _unreadSub = FirebaseFirestore.instance
        .collection('messages')
        .where('clientRef', isEqualTo: me)
        .where('read', isEqualTo: false)
        .snapshots()
        .listen((q) {
      final n = q.docs.where((d) {
        final s = d.data()['senderRef'];
        return s is DocumentReference && s.id != me.id;
      }).length;
      if (mounted && n != _unreadMsgs) setState(() => _unreadMsgs = n);
    }, onError: (_) {});
  }

  /// Unread notifications (up to 20), for the bell's dot. One small listener.
  int _unreadNotifs = 0;

  Future<void> _openNotifications() async {
    final me = currentUserReference;
    if (me == null) return;
    await Navigator.of(context, rootNavigator: true).push(CupertinoPageRoute(
        builder: (_) => DefaultTextStyle.merge(
            style: const TextStyle(fontFamily: 'Geist'),
            child:
                _NotificationsScreen(uid: me.id, onOpen: _openNotification))));
  }

  /// The comment or note a notification is about: the one it links to, else the one whose text it
  /// quotes, else one written within 10 minutes of it. Null when none fits.
  Map<String, dynamic>? _notifSource(
      Map<String, dynamic> n, List<Map<String, dynamic>> rows) {
    String flat(dynamic v) =>
        (v ?? '').toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    for (final c in rows) {
      final id = _asRef(c['__ref'])?.id;
      if (id == null) continue;
      if (n.entries.any((e) =>
          !e.key.startsWith('__') &&
          (e.value is DocumentReference
              ? (e.value as DocumentReference).id == id
              : e.value is String &&
                  (e.value == id || (e.value as String).endsWith('/$id'))))) {
        return c;
      }
    }
    final at = _dt(n['created_at']) ?? DateTime.now();
    int gap(Map<String, dynamic> c) => [c['createdAt'], c['updatedAt']]
        .map(_dt)
        .whereType<DateTime>()
        .map((d) => d.difference(at).inSeconds.abs())
        .fold(1000000000000, math.min);
    final body = flat(n['body']);
    final cut = body.replaceAll(RegExp(r'(\.\.\.|…)$'), '').trim();
    var fits = rows.where((c) {
      final s = flat(c['content']);
      return s.isNotEmpty &&
          (body.contains(s) || (cut.length >= 12 && s.startsWith(cut)));
    }).toList();
    if (fits.isEmpty) fits = rows.where((c) => gap(c) <= 600).toList();
    if (fits.isEmpty) return null;
    return fits.reduce((a, b) => gap(b) < gap(a) ? b : a);
  }

  /// The meal a comment notification points to.
  DocumentReference? _notifMeal(Map<String, dynamic> n) {
    for (final v in n.values) {
      if (v is DocumentReference && v.parent.id == 'food_logs') return v;
    }
    for (final k in const ['meal_id', 'mealId', 'food_log_id', 'foodLogId']) {
      final v = n[k];
      if (v is String && v.isNotEmpty) {
        return FirebaseFirestore.instance
            .collection('food_logs')
            .doc(v.split('/').last);
      }
    }
    return _asRef(_notifSource(n, _comments)?['mealRef']);
  }

  /// Takes a notification to its screen. False when the content is gone.
  Future<bool> _openNotification(Map<String, dynamic> n) async {
    final type = (n['type'] ?? '').toString();
    final nav = Navigator.of(context, rootNavigator: true);
    void home(int tab, [DateTime? day]) {
      nav.popUntil((r) => r.isFirst);
      if (!mounted) return;
      setState(() {
        _tab = tab;
        if (day != null) _date = DateTime(day.year, day.month, day.day);
      });
      if (day != null) _dateChanged();
    }

    switch (type) {
      case 'workout_added':
      case 'workout_updated':
      case 'program_assigned':
      case 'workout_reminder':
        final m = RegExp(r'(\d{4})-(\d{2})-(\d{2})')
            .firstMatch((n['body'] ?? '').toString());
        home(
            1,
            m == null
                ? null
                : DateTime(int.parse(m.group(1)!), int.parse(m.group(2)!),
                    int.parse(m.group(3)!)));
        return true;
      case 'meal_comment':
        final meal = _notifMeal(n);
        if (meal != null) return _openMealRef(meal, toFeedback: true);
        home(0);
        return true;
      case 'nutrition_goal_updated':
      case 'goals_updated':
      case 'meal_reminder':
        home(0);
        return true;
      case 'progress_feedback':
        home(2);
        return true;
      case 'coach_note':
        final notes = _noteList;
        if (notes.isEmpty) return false;
        await _openNote(_notifSource(n, notes) ?? notes.first);
        return true;
      case 'exercise_feedback':
      case 'video_feedback':
      case 'video_rerecord':
        final sub = _asRef(n['submission']);
        if (sub == null) return false;
        for (final v in _vids) {
          if (_asRef(v['__ref'])?.id == sub.id) {
            await _openFormReview(v);
            return true;
          }
        }
        return false;
      case 'coach_connected':
        await _openMyCoach();
        return true;
      case 'coach_message':
      case 'message':
        await _openCoachChat();
        return true;
    }
    return true;
  }

  /// My Coach: the coach's profile and the relationship (start date from coach_clients).
  Future<void> _openMyCoach() async {
    final coachRef = _asRef(_user['coach']);
    Map<String, dynamic>? coach;
    DateTime? since;
    if (coachRef != null) {
      coach = Map<String, dynamic>.from(_person(coachRef));
      try {
        final s = await coachRef.get().timeout(const Duration(seconds: 4));
        final d = s.data();
        if (d is Map) coach = Map<String, dynamic>.from(d);
      } catch (_) {}
      try {
        final l = await _coachLink?.get().timeout(const Duration(seconds: 4));
        final d = l?.data() as Map<String, dynamic>?;
        for (final k in [
          'joined_at',
          'connected_at',
          'created_at',
          'createdAt',
          'startedAt'
        ]) {
          final v = d?[k];
          if (v is Timestamp) {
            since = v.toDate();
            break;
          }
        }
      } catch (_) {}
      _loadShare();
    }
    if (!mounted) return;
    await Navigator.of(context, rootNavigator: true).push(CupertinoPageRoute(
        builder: (c) => DefaultTextStyle.merge(
            style: const TextStyle(fontFamily: 'Geist'),
            child: _MyCoachScreen(
                coach: coach,
                since: since,
                onMessage: coachRef == null ? null : () => _openCoachChat(),
                onConnect: () => _connectCoachInfo(c),
                share: () => _sharePhotos,
                onShare: _setShare))));
  }

  Future<void> _connectCoachInfo(BuildContext c) => _showEnvSheet<void>(
        c,
        (s) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHead(s, 'Connect with a coach'),
              const SizedBox(height: 6),
              const Text(
                  'Ask your coach for their invite code. Coaches connect with you through the code they send.',
                  style: TextStyle(fontSize: 15.5, height: 1.4, color: _kGray)),
              const SizedBox(height: 16),
            ]),
        maxHeight: 0.5,
      );

  void _listen() {
    final me = currentUserReference;
    if (me == null) {
      _loaded = true;
      return;
    }
    final db = FirebaseFirestore.instance;
    _subs.add(db
        .collection('notifications')
        .where('recipient_id', isEqualTo: me.id)
        .where('read', isEqualTo: false)
        .limit(20)
        .snapshots()
        .listen((q) {
      if (mounted && q.docs.length != _unreadNotifs) {
        setState(() => _unreadNotifs = q.docs.length);
      }
    }, onError: (_) {}));
    _subs.add(me.snapshots().listen((d) {
      _loaded = true;
      _user = (d.data() as Map<String, dynamic>?) ?? {};
      _recompute();
      if (!_roleChecked) {
        _roleChecked = true;
        final rr = (_user['role'] ?? '').toString().toLowerCase();
        final isCoach = rr.contains('coach') ||
            rr.contains('train') ||
            (_user['coach'] == null &&
                ((_user['coachCode'] ?? '').toString().isNotEmpty ||
                    (_user['gymName'] ?? '').toString().isNotEmpty ||
                    (_user['whatYouCoach'] ?? '').toString().isNotEmpty));
        /* Setup was started but never finished: carry on there, whichever way they signed in. */ if (!isCoach &&
            _user['onboardingComplete'] == false) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) obResumeSignup(context);
          });
        }
        if (isCoach) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.goNamed('EnvisionCoachPro');
          });
        }
      }
    }));
    void col(String name, void Function(List<Map<String, dynamic>>) set) {
      _subs.add(db
          .collection(name)
          .where('client', isEqualTo: me)
          .snapshots()
          .listen((q) {
        final rows = q.docs.map((e) {
          final m = Map<String, dynamic>.from(e.data());
          m['__ref'] = e.reference;
          if (e.metadata.hasPendingWrites) m['__pending'] = true;
          return m;
        }).toList();
        set(rows);
        _ready.add(name);
        _recompute();
        if (name == 'workout_plans') _loadExercises();
      }, onError: (_) {
        _ready.add(name);
        _colErr.add(name);
        if (mounted) setState(() {});
      }));
    }

    _listenWindowed();
    col('nutrition_goals', (r) => _goals = r);
    col('body_measurements', (r) => _meas = r);
    col('progress_photos', (r) => _photos = r);
    col('exercise_video_submissions', (r) => _vids = r);
    void colRef(String name, void Function(List<Map<String, dynamic>>) set) {
      _subs.add(db
          .collection(name)
          .where('clientRef', isEqualTo: me)
          .snapshots()
          .listen((q) {
        set(q.docs.map((e) {
          final m = Map<String, dynamic>.from(e.data());
          m['__ref'] = e.reference;
          return m;
        }).toList());
        _ready.add(name);
        _recompute();
      }, onError: (_) {
        _ready.add(name);
      }));
    }

    colRef('coach_daily_notes', (r) => _notes = r);
    colRef('meal_comments', (r) => _comments = r);
  }

  static DateTime? _dt(dynamic v) => v is Timestamp ? v.toDate() : null;
  static bool _sameDay(DateTime? a, DateTime b) =>
      a != null && a.year == b.year && a.month == b.month && a.day == b.day;
  static double? _num(dynamic v) => v is num ? v.toDouble() : null;
  static String _md(DateTime d) => '${_mo[d.month - 1]} ${d.day}';
  static String _signed(double v, String unit) =>
      '${v < 0 ? '\u2212' : '+'}${v.abs().toStringAsFixed(1)}$unit';

  /// Every workout on the selected day (coach first). Cached per plans snapshot and date.
  List<Map<String, dynamic>> get _dayPlans {
    if (!identical(_dpSrc, _plans) || _dpDate != _date) {
      _dpSrc = _plans;
      _dpDate = _date;
      _dpCache = _plansOn(_plans, _date);
    }
    return _dpCache;
  }

  List<Map<String, dynamic>>? _dpSrc;
  DateTime? _dpDate;
  List<Map<String, dynamic>> _dpCache = const [];

  /// The workout card in view (occurrence id). Null = the first one of the day.
  String? _wSel;

  int get _wIdx {
    final l = _dayPlans;
    final i = l.indexWhere((p) => _planId(p) == _wSel);
    return i < 0 ? 0 : i;
  }

  /// The workout in view on Training. The logger, coach note and form review act on it.
  Map<String, dynamic>? get _todayPlan {
    final l = _dayPlans;
    return l.isEmpty ? null : l[_wIdx];
  }

  /// Loads the selected day's exercises first, then the surrounding days in
  /// parallel, so switching dates is instant. Photos are warmed in the cache.
  Future<void> _loadExercises() async {
    final day = _dayPlans;
    final near = _plans.where((x) {
      if (x['kind'] == 'template') return false;
      final d = _dt(x['scheduled_date']);
      return d != null && d.difference(_date).inDays.abs() <= 3;
    });
    final first = <String, Map<String, dynamic>>{};
    for (final p in day) {
      first.putIfAbsent(_exSource(p).id, () => p);
    }
    final rest = <String, Map<String, dynamic>>{};
    for (final p in near) {
      final k = _exSource(p).id;
      if (!first.containsKey(k)) rest.putIfAbsent(k, () => p);
    }
    if (first.isEmpty && rest.isEmpty) return;
    await Future.wait(first.values.map(_loadPlanExercises));
    await Future.wait(rest.values.map(_loadPlanExercises));
  }

  /// Exercise lists confirmed by the server, lists whose read failed, and retry counts.
  final Set<String> _exOk = {}, _exErr = {};
  final Map<String, int> _exTries = {};

  bool _exLoadingFor(Map<String, dynamic>? p) {
    if (p == null) return false;
    final id = _exSource(p).id;
    return !_exercises.containsKey(id) && !_exErr.contains(id);
  }

  Future<void> _loadPlanExercises(Map<String, dynamic> p) async {
    final src = _exSource(p);
    final id = src.id;
    if (_exOk.contains(id) || _loadingPlans.contains(id)) return;
    _loadingPlans.add(id);
    final col = FirebaseFirestore.instance
        .collection('workout_exercises')
        .where('workout', isEqualTo: src);
    List<Map<String, dynamic>> rowsOf(QuerySnapshot<Map<String, dynamic>> q) {
      final rows = q.docs
          .map((e) => <String, dynamic>{
                ...Map<String, dynamic>.from(e.data()),
                '__ref': e.reference
              })
          .toList();
      rows.sort((a, b) => ((a['exercise_order'] ?? 0) as num)
          .compareTo((b['exercise_order'] ?? 0) as num));
      return rows;
    }

    var cached = false;
    try {
      // Cache first: Firestore's on-device persistence answers instantly, the server read below refreshes it.
      final c = await col.get(const GetOptions(source: Source.cache));
      if (c.docs.isNotEmpty) {
        _exercises[id] = rowsOf(c);
        cached = true;
        _recompute();
      }
    } catch (_) {}
    if (p['__pending'] == true) {
      // Saved a moment ago and not on the server yet: the server would refuse the read (the rules look the
      // workout up), so keep what this device has and ask again shortly.
      _loadingPlans.remove(id);
      _retryExercises(p, id);
      _recompute();
      return;
    }
    try {
      final rows = rowsOf(await col.get());
      if (rows.isEmpty && cached) {
        _retryExercises(
            p, id); // the server has not caught up with this device yet
      } else {
        _exercises[id] = rows;
        _exOk.add(id);
        _exErr.remove(id);
        _exTries.remove(id);
        if (mounted) {
          for (final r in rows.take(8)) {
            final u = _exImage(r);
            if (u.isNotEmpty) {
              precacheImage(NetworkImage(u), context).catchError((_) {});
            }
          }
        }
      }
    } catch (_) {
      // A failed read is not an empty workout.
      if (!cached) _exErr.add(id);
      _retryExercises(p, id);
    }
    _loadingPlans.remove(id);
    _recompute();
  }

  void _retryExercises(Map<String, dynamic> p, String id) {
    final n = (_exTries[id] ?? 0) + 1;
    _exTries[id] = n;
    if (n > 5) return;
    Future.delayed(Duration(milliseconds: 700 * n * n), () {
      if (!mounted || _exOk.contains(id)) return;
      _loadPlanExercises(Map<String, dynamic>.from(p)..remove('__pending'));
    });
  }

  void _dateChanged({bool keepSel = false}) {
    if (!keepSel) _wSel = null;
    if (_date.isBefore(_winStart)) {
      _winStart = DateTime(_date.year, _date.month, _date.day)
          .subtract(const Duration(days: 30));
      _listenWindowed();
    }
    _done = null;
    _recompute();
    _loadExercises();
    _d.onDateChanged?.call();
  }

  /* Keeps an estimated calorie target in step with the latest weigh-in and age. A target changed by hand or set by a coach is left alone. */ String
      _syncTried = '';
  Future<void> _syncTarget() async {
    final g = _activeGoalRow(), e = g?['estimate'], kg = _lastWeightKg;
    if (g == null ||
        e is! Map ||
        e['auto'] != true ||
        kg == null ||
        kg < 25 ||
        kg > 400 ||
        !_ready.contains('nutrition_goals') ||
        !_ready.contains('body_measurements') ||
        g['__pending'] == true ||
        _goalLockedByCoach) return;
    final m = e['macros'], born = e['born'];
    if (m is! List || m.length != 4 || born is! Timestamp) return;
    if (g['calories'] != m[0] ||
        g['protein'] != m[1] ||
        g['carbs'] != m[2] ||
        g['fat'] != m[3]) return;
    double n(String k) => (e[k] as num?)?.toDouble() ?? 0;
    final now = DateTime.now();
    final weighed =
        (kg - n('logged_kg')).abs() > 0.05 && (kg - n('weight_kg')).abs() >= 1;
    if (n('height_cm') < 90 ||
        (!weighed && _ageOn(born.toDate(), now) == e['age'])) return;
    final key = '${_ymd(now)} $kg';
    if (_syncTried == key) return;
    _syncTried = key;
    final r = EnvisionDashboard.calorieGoal(
        born: born.toDate(),
        cm: n('height_cm'),
        kg: weighed ? kg : n('weight_kg'),
        loggedKg: kg,
        sex: '${e['sex']}',
        activity: n('activity'),
        goal: '${e['wanted']}');
    if (r.blocked.isNotEmpty) return;
    final me = currentUserReference!;
    final ref = g['__ref'];
    final path =
        _sameDay(_dt(g['effective_date']), now) && ref is DocumentReference
            ? ref.path
            : 'nutrition_goals/self_${me.id}_${_ymd(now)}';
    try {
      await _NxStore.save([
        (
          path,
          {
            ...r.row,
            'created_by': me,
            'updated_by': me,
            'effective_date':
                Timestamp.fromDate(DateTime(now.year, now.month, now.day))
          }
        )
      ]);
      if (mounted && r.row['calories'] != g['calories']) {
        _envBanner(context, 'success', 'Calorie target updated',
            message:
                'Now ${_fmtThousands(r.row['calories'] as int)} kcal a day, based on your ${weighed ? 'latest weight' : 'age'}.');
      }
    } catch (err) {
      debugPrint('Calorie target not updated: $err');
    }
  }

  void _recompute() {
    if (!mounted) return;
    _saveMem();
    _syncTarget();
    final d = _d;
    // user
    final dn = (_user['display_name'] ?? '').toString().trim();
    d.userName = dn.isEmpty ? null : dn.split(' ').first;
    d.avatarUrl = (_user['photo_url'] ?? '').toString();
    // nutrition
    final meals = _food
        .where((m) => _sameDay(_dt(m['logged_at']), _date))
        .toList()
      ..sort((a, b) =>
          _dt(b['logged_at'])!.compareTo(_dt(a['logged_at'])!)); // newest first
    int sum(String k) =>
        meals.fold<int>(0, (a, m) => a + ((m[k] ?? 0) as num).toInt());
    d.caloriesConsumed = sum('calories');
    _mealRefs =
        meals.map((m) => m['__ref']).whereType<DocumentReference>().toList();
    d.proteinNow = sum('protein').toDouble();
    d.carbsNow = sum('carbs').toDouble();
    d.fatNow = sum('fat').toDouble();
    d.mealTitles = meals.map((m) {
      final n = (m['description'] ?? '').toString().trim();
      if (n.isNotEmpty) return n;
      final t = (m['meal_type'] ?? 'Meal').toString();
      return t.isEmpty ? 'Meal' : t[0].toUpperCase() + t.substring(1);
    }).toList();
    d.mealDescriptions = meals.map(_mealLine).toList();
    d.mealKcals =
        meals.map((m) => ((m['calories'] ?? 0) as num).toInt()).toList();
    d.mealImages = meals.map((m) => _mealImg(m)).toList();
    final end = DateTime(_date.year, _date.month, _date.day, 23, 59, 59);
    final gs = _goals.where((g) => _dt(g['effective_date']) != null).toList()
      ..sort((a, b) =>
          _dt(a['effective_date'])!.compareTo(_dt(b['effective_date'])!));
    Map<String, dynamic>? goal;
    for (final g in gs) {
      if (!_dt(g['effective_date'])!.isAfter(end)) goal = g;
    }
    goal ??= gs.isNotEmpty ? gs.last : (_goals.isNotEmpty ? _goals.last : null);
    d.calorieGoal = goal == null ? 0 : ((goal['calories'] ?? 0) as num).toInt();
    d.proteinGoal =
        goal == null ? 0 : ((goal['protein'] ?? 0) as num).toDouble();
    d.carbsGoal = goal == null ? 0 : ((goal['carbs'] ?? 0) as num).toDouble();
    d.fatGoal = goal == null ? 0 : ((goal['fat'] ?? 0) as num).toDouble();
    // training
    final p = _todayPlan;
    if (p == null) {
      d.workoutTitle = null;
      d.exerciseNames = [];
      d.exerciseDetails = [];
    } else {
      d.workoutTitle = (p['workout_name'] ?? 'Workout').toString();
      d.workoutMinutes = ((p['duration_min'] ?? 0) as num).toInt();
      d.workoutType = (p['workout_type'] ?? '').toString();
      final nt = (p['notes'] ?? '').toString();
      d.workoutFocus = nt.length <= 14 ? nt : '';
      final ex = _exercises[_exSource(p).id] ?? [];
      d.exerciseNames =
          ex.map((e) => (e['exercise_name'] ?? '').toString()).toList();
      d.exerciseDetails = ex
          .map((e) =>
              e['sets'].toString() +
              ' sets \u00D7 ' +
              e['target_reps'].toString() +
              ' reps' +
              ((_num(e['target_weight']) ?? 0) > 0
                  ? ' \u00B7 ' +
                      _num(e['target_weight'])!.round().toString() +
                      ' lb'
                  : ''))
          .toList();
    }
    // progress
    final ms = _meas
        .where((m) =>
            _dt(m['measured_at']) != null &&
            !_dt(m['measured_at'])!.isAfter(end))
        .toList()
      ..sort(
          (a, b) => _dt(a['measured_at'])!.compareTo(_dt(b['measured_at'])!));
    double lb(Map<String, dynamic> m) {
      final w = _num(m['weight']) ?? 0;
      return (m['weight_unit'] ?? 'lb').toString().toLowerCase().startsWith('k')
          ? w * 2.20462
          : w;
    }

    if (ms.isEmpty) {
      d.weight = d.bodyFat = d.muscle = d.bmi = null;
      d.weightDelta = d.bodyFatDelta = d.muscleDelta = null;
      d.weightSeries = d.muscleSeries = d.bodyFatSeries = [];
      d.seriesLabels = [];
    } else {
      final first = ms.first, last = ms.last;
      final w = lb(last);
      d.weight = w > 0 ? w.toStringAsFixed(1) : null;
      final bf = _num(last['body_fat_pct']) ?? 0;
      d.bodyFat = bf > 0 ? bf.toStringAsFixed(1) : null;
      final mu = _num(last['muscle_mass']) ?? 0;
      d.muscle = mu > 0 ? mu.toStringAsFixed(1) : null;
      final h = _num(_user['height_in']) ?? 0;
      d.bmi = (h > 0 && w > 0) ? (703 * w / (h * h)).toStringAsFixed(1) : null;
      d.weightDelta =
          (ms.length > 1 && w > 0) ? _signed(w - lb(first), ' lb') : null;
      d.bodyFatDelta = (ms.length > 1 && bf > 0)
          ? _signed(bf - (_num(first['body_fat_pct']) ?? bf), '%')
          : null;
      d.muscleDelta = (ms.length > 1 && mu > 0)
          ? _signed(mu - (_num(first['muscle_mass']) ?? mu), ' lb')
          : null;
      final tail = ms.length > 8 ? ms.sublist(ms.length - 8) : ms;
      List<double> ser(double Function(Map<String, dynamic>) f) {
        final v = tail.map(f).toList();
        return v.every((x) => x > 0) ? v : [];
      }

      d.weightSeries = ser(lb);
      d.muscleSeries = ser((m) => _num(m['muscle_mass']) ?? 0);
      d.bodyFatSeries = ser((m) => _num(m['body_fat_pct']) ?? 0);
      d.seriesLabels = tail.map((m) => _md(_dt(m['measured_at'])!)).toList();
    }
    final ph = _photos
        .where((x) =>
            _dt(x['taken_at']) != null && !_dt(x['taken_at'])!.isAfter(end))
        .toList()
      ..sort((a, b) => _dt(a['taken_at'])!.compareTo(_dt(b['taken_at'])!));
    final pt = ph.length > 3 ? ph.sublist(ph.length - 3) : ph;
    d.photoUrls = pt.map((x) => (x['photo_path'] ?? '').toString()).toList();
    d.photoLabels = pt.map((x) => _md(_dt(x['taken_at'])!)).toList();
    _rev2.bump();
    setState(() {});
  }

  static const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _mo = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  String get _dateLabel =>
      '${_wd[_date.weekday - 1]}, ${_mo[_date.month - 1]} ${_date.day}';

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12
        ? 'Good morning,'
        : (h < 18 ? 'Good afternoon,' : 'Good evening,');
  }

  bool get _canGoForward {
    final n = DateTime.now();
    return _date.isBefore(DateTime(n.year, n.month, n.day + 90));
  }

  bool get _isFuture {
    final n = DateTime.now();
    return DateTime(_date.year, _date.month, _date.day)
        .isAfter(DateTime(n.year, n.month, n.day));
  }

  void _shift(int d) {
    if (d > 0 && !_canGoForward) return;
    setState(() => _date = DateTime(_date.year, _date.month, _date.day + d));
    _dateChanged();
  }

  Future<void> _pick() async {
    List<DateTime> ds(Iterable<Map<String, dynamic>> l, String k) =>
        l.map((m) => _dt(m[k])).whereType<DateTime>().toList();
    final p = await showEnvisionCalendar(
      context,
      _date,
      ds(_food, 'logged_at'),
      ds(_plans, 'scheduled_date'),
      [...ds(_meas, 'measured_at'), ...ds(_photos, 'taken_at')],
    );
    if (p != null) {
      setState(() => _date = DateTime(p.year, p.month, p.day));
      _dateChanged();
    }
  }

  Widget _futureNote(IconData icon, String title, String body) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      decoration: BoxDecoration(
        color: _kSubtle,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kLine),
      ),
      child: Column(
        children: [
          Icon(icon, size: 36, color: _kGray),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.w700, color: _kInk),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: _kGray),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _d.onPlus = _tab == 2
        ? () async {
            await _openLogProgress();
          }
        : _tab == 1
            ? () async {
                await _openAddWorkout();
              }
            : (_isFuture
                ? null
                : (_tab == 0
                    ? () async {
                        await _openNutritionSheet();
                      }
                    : widget.onPlus));
    _d.onCoach = widget.onCoach;
    _d.onHome = widget.onHome;
    _d.onDateChanged = widget.onDateChanged;
    _d.onMealTap = widget.onMealTap;
    _d.onNotes = widget.onNotes;
    _d.onLogWorkout = _isFuture
        ? null
        : () async {
            await _openLog();
          };
    _d.onUploadVideo = _isFuture ? null : widget.onUploadVideo;
    _d.onLogMeasurements = _isFuture ? null : widget.onLogMeasurements;
    _d.onLogPhoto = _isFuture ? null : widget.onLogPhoto;
    _d.onBodyComp = widget.onBodyComp;
    _d.onSeeAllPhotos = widget.onSeeAllPhotos;
    _d.onExerciseToggled = _isFuture ? null : widget.onExerciseToggled;
    final w = _d;
    return PopScope(
        canPop: false,
        child: DefaultTextStyle.merge(
            style: TextStyle(fontFamily: 'Geist'),
            child: Container(
              width: widget.width,
              height: widget.height,
              color: Colors.white,
              child: Column(
                children: [
                  Expanded(
                      child: Stack(children: [
                    Positioned.fill(
                      child: RefreshIndicator(
                        color: _kOrange,
                        onRefresh: _refresh,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                              20,
                              8 + MediaQuery.of(context).padding.top,
                              20,
                              120 + MediaQuery.of(context).padding.bottom),
                          children: [
                            if (_showSkeleton)
                              ..._skeleton()
                            else ...[
                              _header(),
                              const SizedBox(height: 10),
                              _tabs(),
                              const SizedBox(height: 12),
                              if (_tab != 2) ...[
                                _dateRow(),
                                const SizedBox(height: 16),
                              ] else
                                const SizedBox(height: 14),
                              if (_tab == 0)
                                (_isFuture
                                    ? _futureNote(
                                        Icons.restaurant_outlined,
                                        'Nothing logged yet',
                                        'Meals can be logged once the day arrives.')
                                    : _nutrition()),
                              if (_tab == 1) _training(),
                              if (_tab == 2) _progress(),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                        left: 0, right: 0, bottom: 0, child: _bottomBar()),
                  ])),
                ],
              ),
            )));
  }

  // ---------------- shared ----------------
  Future<void> _refresh() async {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    for (final s in _winSubs) {
      s.cancel();
    }
    _winSubs.clear();
    _exSeen.clear();
    _listen();
    await Future.delayed(const Duration(milliseconds: 600));
  }

  Widget _sk(double w, double h, [double r = 10]) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
          color: const Color(0xFFECECEF),
          borderRadius: BorderRadius.circular(r)));
  Future<void> _openNutritionSheet() => _openFoodSheet(context, _date);

  /// The goal in force today: latest effective_date that has started (falls back to the newest one).
  Map<String, dynamic>? _activeGoalRow() {
    final gs = _goals.where((g) => g['effective_date'] is Timestamp).toList()
      ..sort((a, b) => (a['effective_date'] as Timestamp)
          .compareTo(b['effective_date'] as Timestamp));
    final now = DateTime.now();
    Map<String, dynamic>? pick;
    for (final g in gs) {
      if (!(g['effective_date'] as Timestamp).toDate().isAfter(now)) pick = g;
    }
    return pick ?? (gs.isNotEmpty ? gs.last : null);
  }

  /// A goal written by anyone other than the client (their coach, or a program) is the coach's to change.
  bool get _goalLockedByCoach {
    final me = currentUserReference;
    final by = _activeGoalRow()?['created_by'];
    return me != null && by is DocumentReference && by.id != me.id;
  }

  /// What the hydration, nutrient and estimate screens read from this dashboard.
  late final _NxData _nx = _NxData(
    user: () => _user,
    goal: _goalOn,
    meals: () => _food,
    coachGoal: () => _goalLockedByCoach,
    weightKg: () => _lastWeightKg,
    estimateDefaults: () async {
      final me = currentUserReference;
      if (me == null) return {};
      final d = await me.collection('private').doc('fitness').get();
      return d.data() ?? {};
    },
  );

  Map<String, dynamic>? _goalOn(DateTime day) {
    final end = DateTime(day.year, day.month, day.day, 23, 59, 59);
    Map<String, dynamic>? pick;
    for (final g in _goals) {
      final t = _dt(g['effective_date']);
      if (t == null || t.isAfter(end)) continue;
      final best = pick == null ? null : _dt(pick['effective_date']);
      if (best == null || !t.isBefore(best)) pick = g;
    }
    return pick;
  }

  Future<void> _openEstimate([BuildContext? ctx]) async {
    if (_goalLockedByCoach) {
      _envBanner(ctx ?? context, 'info', 'Your coach sets this goal',
          message: 'Message your coach if you want it changed.');
      return;
    }
    final ok = await Navigator.of(ctx ?? context, rootNavigator: true)
        .push<bool>(_nutRoute<bool>(_EstimatePage(data: _nx)));
    if (ok == true && mounted) {
      _envBanner(context, 'success', 'Target saved',
          message: 'You can change it any time.');
    }
  }

  Future<void> _openGoalSheet([BuildContext? ctx]) async {
    final me = currentUserReference;
    if (me == null) return;
    if (_goalLockedByCoach) {
      _envBanner(ctx ?? context, 'info', 'Your coach sets this goal',
          message: 'Message your coach if you want it changed.');
      return;
    }
    // The original goal modal stays; only the coach lock above is new.
    showEnvisionNutritionGoals(ctx ?? context);
  }

  // ---------------- progress logging (2026-12-10) ----------------
  bool get _lenCm {
    final p = (_user['length_unit_pref'] ?? '').toString();
    if (p == 'cm' || p == 'in') return p == 'cm';
    return _kgPref;
  }

  double? get _lastWeightKg {
    final w = _weights;
    return w.isEmpty ? null : w.last.kg;
  }

  bool get _hasCoachLink => _coachLink != null;

  /// The + button on Progress.
  Future<void> _openLogProgress() async {
    final v = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Log progress'),
            const SizedBox(height: 4),
            _SettingsRow(Icons.monitor_weight_outlined, 'Log weight',
                'Record your current weight', () => Navigator.pop(c, 'w')),
            _SettingsRow(Icons.photo_camera_outlined, 'Progress photos',
                'Capture your physical changes', () => Navigator.pop(c, 'p')),
            _SettingsRow(
                Icons.straighten_rounded,
                'Body measurements',
                'Track changes in your measurements',
                () => Navigator.pop(c, 'm')),
            _SettingsRow(Icons.layers_outlined, 'Body composition',
                'Record body fat and muscle mass', () => Navigator.pop(c, 'b'),
                divider: false),
          ]),
      maxHeight: 0.8,
    );
    if (v == null || !mounted) return;
    // Let the menu finish closing so the next sheet never stacks on top of it.
    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;
    switch (v) {
      case 'w':
        await _openWeightSheet();
        break;
      case 'p':
        await _addProgressPhoto();
        break;
      case 'm':
        await _openCircSheet();
        break;
      case 'b':
        await _openCompSheet();
        break;
    }
  }

  Future<void> _openWeightSheet() => _showEnvSheet<bool>(
      context,
      (c) => _WeightLogSheet(
          initialKg: _lastWeightKg, kg: _kgPref, hasCoach: _hasCoachLink),
      maxHeight: 0.94);

  Future<void> _openCompSheet() => _showEnvSheet<bool>(
      context, (c) => _CompLogSheet(kg: _kgPref, hasCoach: _hasCoachLink),
      maxHeight: 0.94);

  Future<void> _openCircSheet() => _showEnvSheet<bool>(
      context, (c) => _CircLogSheet(cm: _lenCm, hasCoach: _hasCoachLink),
      maxHeight: 0.94);

  Future<void> _openMeasureHistory() => _showEnvSheet<void>(
      context,
      (c) => _MeasureHistory(
          rows: () => _meas.where((m) => m['measured_at'] is Timestamp).toList()
            ..sort((a, b) => (b['measured_at'] as Timestamp)
                .compareTo(a['measured_at'] as Timestamp)),
          kg: _kgPref,
          cm: _lenCm,
          hasCoach: _hasCoachLink,
          listen: _rev2),
      maxHeight: 0.92);

  /// Latest tape measurements (waist, chest, ...) with the change since the first one.
  Widget _circBlock() {
    final ms = _meas.where((m) => m['measured_at'] is Timestamp).toList()
      ..sort((a, b) => (a['measured_at'] as Timestamp)
          .compareTo(b['measured_at'] as Timestamp));
    final rows = <Widget>[];
    for (final s in _kCircSites) {
      final l = ms.where((m) => (_num(m['${s.$1}_cm']) ?? 0) > 0).toList();
      if (l.isEmpty) continue;
      double d(Map<String, dynamic> m) {
        final cm = _num(m['${s.$1}_cm'])!;
        return _lenCm ? cm : cm / 2.54;
      }

      final unit = _lenCm ? 'cm' : 'in';
      final ch = l.length < 2 ? 0.0 : d(l.last) - d(l.first);
      rows.add(Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: _kLine))),
        child: Row(children: [
          Expanded(
              child: Text(s.$2,
                  style: const TextStyle(fontSize: 16, color: _kInk))),
          if (l.length > 1 && ch.abs() >= 0.05)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                  '${ch < 0 ? '↓' : '↑'} ${ch.abs().toStringAsFixed(1)}',
                  style: const TextStyle(fontSize: 14, color: _kGray)),
            ),
          Text('${d(l.last).toStringAsFixed(1)} $unit',
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600, color: _kInk)),
        ]),
      ));
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 22),
      const Text('Measurements',
          style: TextStyle(
              fontSize: 17, fontWeight: FontWeight.w600, color: _kInk)),
      const SizedBox(height: 4),
      ...rows,
    ]);
  }

  Future<void> _setUnits(String weight, String length) async {
    final me = currentUserReference;
    if (me == null) return;
    setState(() {
      _user['weight_unit_pref'] = weight;
      _user['length_unit_pref'] = length;
    });
    _rev2.bump();
    try {
      await _queued(
          me.update({'weight_unit_pref': weight, 'length_unit_pref': length}));
    } catch (_) {
      if (mounted) {
        _envBanner(context, 'error', 'Preferences not saved',
            message: 'Check your connection and try again.');
      }
    }
  }

  Future<void> _openProfile() async {
    final coachRef = _asRef(_user['coach']);
    final cp = coachRef == null ? <String, dynamic>{} : _person(coachRef);
    final au = FirebaseAuth.instance.currentUser;
    await Navigator.of(context, rootNavigator: true).push(CupertinoPageRoute(
      builder: (_) => DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: 'Geist'),
        child: _ProfileScreen(
          user: () => _user,
          email: (au?.email ?? (_user['email'] ?? '')).toString(),
          providers: [
            for (final p in au?.providerData ?? const []) p.providerId
          ],
          coachName: (cp['display_name'] ?? '').toString().trim(),
          coachPhoto: (cp['photo_url'] ?? '').toString(),
          hasCoach: coachRef != null,
          goalLabel: () => (_d.calorieGoal ?? 0) > 0
              ? '${_fmt(_d.calorieGoal!)} kcal $_kDot ${_numStr(_d.proteinGoal ?? 0)} g protein'
              : '',
          weightGoalLabel: () => _targetKg == null
              ? ''
              : '${_disp(_targetKg!).toStringAsFixed(1)} $_wUnit',
          onCoach: () => _openMyCoach(),
          onNutritionGoals: (c) => _openGoalSheet(c),
          onWeightGoal: (c) => _openWeightGoal(c),
          onEstimate: (c) => _openEstimate(c),
          units: () => (_kgPref ? 'kg' : 'lb', _lenCm ? 'cm' : 'in'),
          onUnits: _setUnits,
          share: () => _sharePhotos,
          onShare: _setShare,
          loadShare: _loadShare,
          onLogout: _logout,
          listen: _rev2,
          onRestartSignup:
              currentUserEmail.toLowerCase() == 'isaac.gbaba@uri.edu'
                  ? _restartSignup
                  : null,
        ),
      ),
    ));
  }

  Future<bool> _logout() async {
    final router = GoRouter.of(context);
    try {
      router.prepareAuthEvent();
      await FirebaseAuth.instance.signOut();
      router.clearRedirectLocation();
      router.goNamed('BEnvisionWelcomePro');
      return true;
    } catch (e) {
      debugPrint('Logout error: $e');
      return false;
    }
  }

  Future<void> _restartSignup() async {
    try {
      await currentUserReference?.update({'onboarding_status': 'incomplete'});
      if (mounted) context.goNamed('ClientJoin');
    } catch (e) {
      debugPrint('Onboarding reset error: $e');
    }
  }

  List<Widget> _skeleton() => [
        _Pulse(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _sk(44, 40),
            const SizedBox(width: 8),
            _sk(110, 24),
            const Spacer(),
            _sk(26, 26, 13),
            const SizedBox(width: 18),
            _sk(26, 26, 13),
            const SizedBox(width: 14),
            _sk(48, 48, 24)
          ]),
          const SizedBox(height: 22),
          _sk(130, 20),
          const SizedBox(height: 10),
          _sk(200, 48, 12),
          const SizedBox(height: 10),
          _sk(240, 16),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: _sk(double.infinity, 22)),
            const SizedBox(width: 24),
            Expanded(child: _sk(double.infinity, 22)),
            const SizedBox(width: 24),
            Expanded(child: _sk(double.infinity, 22))
          ]),
          const SizedBox(height: 16),
          _sk(double.infinity, 46, 23),
          const SizedBox(height: 16),
          _sk(double.infinity, 230, 24),
          const SizedBox(height: 22),
          _sk(120, 24),
          const SizedBox(height: 14),
          _sk(double.infinity, 86, 20),
          const SizedBox(height: 12),
          _sk(double.infinity, 86, 20),
          const SizedBox(height: 12),
          _sk(double.infinity, 86, 20),
        ])),
      ];
  Widget _header() {
    final name = (_d.userName == null || _d.userName!.isEmpty)
        ? 'Athlete'
        : _d.userName!;
    return _HomeHeader(
      greeting: _greeting,
      name: name,
      avatarUrl: _d.avatarUrl ?? '',
      avatarName: (_user['display_name'] ?? '').toString(),
      onCalendar: _pick,
      onProfile: _openProfile,
      onNotifications: _openNotifications,
      unread: _unreadNotifs > 0,
    );
  }

  Widget _avatar() {
    final u = _d.avatarUrl;
    return ClipOval(
      child: Container(
        width: 48,
        height: 48,
        color: const Color(0xFF3A2A20),
        child: (u != null && u.isNotEmpty)
            ? Image.network(u,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.person, color: Colors.white))
            : const Icon(Icons.person, color: Colors.white),
      ),
    );
  }

  Widget _tabs() {
    const names = ['Nutrition', 'Training', 'Progress'];
    return Row(
      children: List.generate(3, (i) {
        final sel = i == _tab;
        return Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _tab = i),
            child: Column(
              children: [
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 180),
                  style: TextStyle(
                      fontFamily: 'Geist',
                      fontSize: 18,
                      fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                      color: sel ? _kInk : _kGray),
                  child: Text(names[i]),
                ),
                const SizedBox(height: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  height: 4,
                  margin: EdgeInsets.symmetric(horizontal: sel ? 14 : 38),
                  decoration: BoxDecoration(
                      color: sel ? _kInk : Colors.transparent,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _dateRow() {
    Widget arrow(IconData i, VoidCallback f) => GestureDetector(
          onTap: f,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: const Color(0xFFE2E2E6), width: 1)),
            child: Icon(i, size: 22, color: _kInk),
          ),
        );
    return Row(
      children: [
        arrow(Icons.chevron_left, () => _shift(-1)),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: _pick,
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                  color: _kSubtle, borderRadius: BorderRadius.circular(22)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 18, color: _kInk),
                  const SizedBox(width: 8),
                  Text(_dateLabel,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _kInk)),
                  const SizedBox(width: 4),
                  const Icon(Icons.keyboard_arrow_down, size: 20, color: _kInk),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Opacity(
          opacity: _canGoForward ? 1 : 0.35,
          child: arrow(Icons.chevron_right, () => _shift(1)),
        ),
      ],
    );
  }

  BoxDecoration _card({Color color = Colors.white}) => BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0F000000), blurRadius: 14, offset: Offset(0, 4))
        ],
      );

  // Cushion-style floating action pill: frosted ring + orange pill, floats over the content.
  Widget _addPill() {
    final label =
        _tab == 1 ? 'Add Workout' : (_tab == 2 ? 'Add Progress' : 'Log Meal');
    return _LogPill(
        label: label, onTap: _d.onPlus == null ? null : () => _d.onPlus!());
  }

  // Docked tab bar: Home | + | Coach, evenly spaced. Shared by every main tab.
  Widget _bottomBar() {
    const idle = Color(0xFF8E8E93);
    Widget tab(IconData icon, IconData activeIcon, String text, bool active,
            VoidCallback onTap) =>
        Expanded(
          child: Semantics(
            button: true,
            selected: active,
            label: text,
            excludeSemantics: true,
            onTap: onTap,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                onTap();
              },
              child: SizedBox(
                height: 58,
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Badge(
                        isLabelVisible: text == 'Coach' && _unreadMsgs > 0,
                        smallSize: 9,
                        backgroundColor: _kOrange,
                        child: Icon(active ? activeIcon : icon,
                            size: 26, color: active ? _kInk : idle),
                      ),
                      const SizedBox(height: 3),
                      Text(text,
                          maxLines: 1,
                          style: TextStyle(
                              fontSize: 11.5,
                              fontWeight:
                                  active ? FontWeight.w600 : FontWeight.w500,
                              color: active ? _kInk : idle)),
                    ]),
              ),
            ),
          ),
        );
    final canAdd = _d.onPlus != null;
    final addLabel =
        _tab == 1 ? 'Add workout' : (_tab == 2 ? 'Add progress' : 'Log meal');
    void add() {
      HapticFeedback.lightImpact();
      _d.onPlus!();
    }

    return Container(
      decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFEDEDEF)))),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 6),
        child: SizedBox(
          height: 60,
          child: Row(children: [
            tab(Icons.home_outlined, Icons.home_rounded, 'Home', true, () {
              setState(() {
                _tab = 0;
                _date = DateTime.now();
              });
            }),
            Expanded(
              child: Center(
                child: Semantics(
                  button: true,
                  enabled: canAdd,
                  label: addLabel,
                  excludeSemantics: true,
                  onTap: canAdd ? add : null,
                  child: GestureDetector(
                    onTap: canAdd ? add : null,
                    child: Opacity(
                      opacity: canAdd ? 1 : 0.45,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                            color: _kOrange, shape: BoxShape.circle),
                        child: const Icon(Icons.add_rounded,
                            color: Colors.white, size: 30),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            tab(Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded,
                'Coach', false, () => _openCoachChat()),
          ]),
        ),
      ),
    );
  }

  Widget _setGoalCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFDF1EB), Color(0xFFFBF8F6)]),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: _kOrange.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.local_fire_department_outlined,
                color: _kOrange, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Set your calorie goal', style: _serif(22)),
                const SizedBox(height: 4),
                const Text('Personalize your daily nutrition targets.',
                    style: TextStyle(fontSize: 15, color: _kGray)),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => widget.onSetGoal?.call(),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(
                      color: _kOrange.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('Set Goal',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _kOrange)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _empty(String t, IconData i) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        alignment: Alignment.center,
        child: Column(
          children: [
            Icon(i, color: _kGray, size: 28),
            const SizedBox(height: 8),
            Text(t,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _kGray, fontSize: 14)),
          ],
        ),
      );

  // ---------------- nutrition ----------------
  Map<String, dynamic> _person(dynamic ref) {
    if (ref is! DocumentReference) return const {};
    final cached = _people[ref.id];
    if (cached != null) return cached;
    _people[ref.id] = {};
    ref.get().then((s) {
      if (!mounted) return;
      final data = s.data();
      setState(() =>
          _people[ref.id] = data is Map ? Map<String, dynamic>.from(data) : {});
    }).catchError((_) {});
    return const {};
  }

  String _firstName(Map<String, dynamic> p) {
    final n = (p['display_name'] ?? '').toString().trim();
    return n.isEmpty ? 'Coach' : n.split(' ').first;
  }

  Widget _smallAvatar(Map<String, dynamic> p, double size) {
    final url = (p['photo_url'] ?? '').toString();
    final nm = _firstName(p);
    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: _kSubtle,
        alignment: Alignment.center,
        child: url.isNotEmpty
            ? Image.network(url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Text(nm[0].toUpperCase(),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: _kInk)))
            : Text(nm[0].toUpperCase(),
                style:
                    const TextStyle(fontWeight: FontWeight.w700, color: _kInk)),
      ),
    );
  }

  String _stamp(DateTime? t) {
    if (t == null) return '';
    const mon = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final mm = t.minute.toString().padLeft(2, '0');
    final ap = t.hour < 12 ? 'AM' : 'PM';
    final now = DateTime.now();
    final today = _sameDay(t, now);
    return (today ? 'Today' : mon[t.month - 1] + ' ' + t.day.toString()) +
        ', ' +
        h.toString() +
        ':' +
        mm +
        ' ' +
        ap;
  }

  DateTime _stampOf(Map<String, dynamic> m) =>
      _dt(m['updatedAt']) ?? _dt(m['createdAt']) ?? DateTime(2000);

  List<Map<String, dynamic>> _commentsFor(String mealId) {
    final l = _comments.where((c) {
      final r = c['mealRef'];
      return r is DocumentReference &&
          r.id == mealId &&
          (c['content'] ?? '').toString().trim().isNotEmpty;
    }).toList()
      ..sort((a, b) => _stampOf(b).compareTo(_stampOf(a)));
    return l;
  }

  /// EnvisionCoachNoteCard: shown only when the coach left a note for the
  /// selected date. White card with a narrow orange left accent.
  Widget _coachNoteCard() {
    final todays = _notes
        .where((n) =>
            _sameDay(_dt(n['date']), _date) &&
            (n['content'] ?? '').toString().trim().isNotEmpty)
        .toList()
      ..sort((a, b) => _stampOf(b).compareTo(_stampOf(a)));
    if (todays.isEmpty) return const SizedBox.shrink();
    final n = todays.first;
    final p = _person(n['coachRef']);
    return Container(
      margin: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 3))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: _kOrange),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _smallAvatar(p, 38),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text('Coach ' + _firstName(p),
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: _kInk)),
                                ),
                                Text(_stamp(_stampOf(n)),
                                    style: const TextStyle(
                                        fontSize: 12, color: _kGray)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text((n['content'] ?? '').toString(),
                                maxLines: 5,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 14, height: 1.35, color: _kInk)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// EnvisionMealCommentIndicator: outlined speech bubble, orange dot when
  /// the meal has coach feedback. Opens the feedback sheet.
  Widget _commentIndicator(int i) {
    final id = i < _mealRefs.length ? _mealRefs[i].id : '';
    if (id.isEmpty) return const SizedBox.shrink();
    final has = _commentsFor(id).isNotEmpty;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openFeedback(i),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.chat_bubble_outline, color: _kGray, size: 22),
            if (has)
              Positioned(
                right: -1,
                top: -1,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                      color: _kOrange, shape: BoxShape.circle),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// EnvisionMealFeedbackPreview: pale-peach inline coach feedback under the
  /// meal row, truncated to two lines. Hidden when there is no feedback.
  Widget _feedbackPreview(Map<String, dynamic> c, int i) {
    return GestureDetector(
      onTap: () => _openFeedback(i),
      child: Transform.translate(
        offset: const Offset(0, -10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: const BoxDecoration(
            color: Color(0xFFFFF1E6),
            borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16)),
          ),
          child: Text.rich(
            TextSpan(children: [
              const TextSpan(
                  text: 'Coach: ',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, color: _kOrange)),
              TextSpan(text: (c['content'] ?? '').toString()),
            ]),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, height: 1.3, color: _kInk),
          ),
        ),
      ),
    );
  }

  /// EnvisionMealFeedbackSheet: all coach feedback for one meal.
  void _openFeedback(int i) {
    if (i >= _mealRefs.length) return;
    final list = _commentsFor(_mealRefs[i].id);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Coach feedback', style: _serif(22)),
              const SizedBox(height: 12),
              if (list.isEmpty)
                const Text('No feedback on this meal yet.',
                    style: TextStyle(fontSize: 15, color: _kGray)),
              for (final c in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _smallAvatar(
                          _person(c['authorRef'] ?? c['coachRef']), 32),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                _firstName(_person(
                                        c['authorRef'] ?? c['coachRef'])) +
                                    '  ' +
                                    _stamp(_stampOf(c)),
                                style: const TextStyle(
                                    fontSize: 12, color: _kGray)),
                            const SizedBox(height: 2),
                            Text((c['content'] ?? '').toString(),
                                style: const TextStyle(
                                    fontSize: 15, height: 1.35, color: _kInk)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nutrition() {
    final w = _d;
    final titles = w.mealTitles ?? const <String>[];
    final total = (w.mealKcals ?? const <int>[]).fold<int>(0, (a, b) => a + b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _NutritionSummaryCard(
          eaten: w.caloriesConsumed ?? 0,
          goal: w.calorieGoal ?? 0,
          protein: w.proteinNow,
          proteinGoal: w.proteinGoal,
          carbs: w.carbsNow,
          carbsGoal: w.carbsGoal,
          fat: w.fatNow,
          fatGoal: w.fatGoal,
          onGoal: _openGoalSheet,
          locked: _goalLockedByCoach,
          loading: !_ready.contains('food_logs'),
        ),
        if ((w.calorieGoal ?? 0) == 0 && !_goalLockedByCoach)
          _SettingsRow(
              Icons.calculate_outlined,
              'Estimate my calorie target',
              'A starting point from your body, activity and goal',
              _openEstimate,
              divider: false),
        const SizedBox(height: 14),
        _NxStrip(data: _nx, day: _date),
        _coachNoteCard(),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Meal logs',
                style: TextStyle(
                    fontSize: 19, fontWeight: FontWeight.w600, color: _kInk)),
            Text('${_fmt(total)} kcal',
                style: const TextStyle(fontSize: 16, color: _kGray)),
          ],
        ),
        SizedBox(height: titles.isEmpty ? 0 : 12),
        if (titles.isEmpty)
          !_ready.contains('food_logs')
              ? const _MealsLoading()
              : const _MealsEmpty(),
        for (int i = 0; i < titles.length; i++) _mealRow(i),
      ],
    );
  }

  Widget _mealRow(int i) => _mealRowBase(i);

  /// Opens a meal's full breakdown (photo, nutrition, ingredients, coach feedback) to view or edit.
  Future<void> _openMeal(int i) async {
    if (i < _mealRefs.length) await _openMealRef(_mealRefs[i]);
  }

  /// Opens a meal by its reference, also one older than the loaded days. [toFeedback] starts at the
  /// coach's comments. False when the meal is gone.
  Future<bool> _openMealRef(DocumentReference ref,
      {bool toFeedback = false}) async {
    var m = _food.firstWhere((f) => _asRef(f['__ref'])?.id == ref.id,
        orElse: () => <String, dynamic>{});
    if (m.isEmpty) {
      try {
        final d = (await ref.get().timeout(const Duration(seconds: 10))).data();
        if (d is! Map) return false;
        m = {...Map<String, dynamic>.from(d), '__ref': ref};
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied' || e.code == 'not-found') {
          return false;
        }
        _mealOffline();
        return true;
      } on TimeoutException {
        _mealOffline();
        return true;
      }
      if (!mounted) return true;
    }
    final fb = _commentsFor(ref.id)
        .map((c) => [
              _firstName(_person(c['authorRef'] ?? c['coachRef'])),
              (c['content'] ?? '').toString()
            ])
        .toList();
    final on = _MealDraft.fromDoc(m).name;
    // Returns once the meal is shown, not when it is closed.
    unawaited(_openSavedMeal(context, ref, m, fb,
        toFeedback: toFeedback,
        onReply: _user['coach'] is! DocumentReference
            ? null
            : (text) => _openCoachChat(_ChatQuote('comment', on, text))));
    return true;
  }

  void _mealOffline() {
    if (!mounted) return;
    _envBanner(context, 'error', 'Couldn’t open this meal',
        message: 'Check your connection and try again.');
  }

  Widget _mealRowBase(int i) {
    final id = i < _mealRefs.length ? _mealRefs[i].id : '';
    return _MealLogCard(
      meal: _mealAt(i),
      comments: id.isEmpty ? 0 : _commentsFor(id).length,
      onTap: () => _openMeal(i),
    );
  }

  /// The food_logs row behind meal card [i] (same order as _mealRefs), from the list already loaded.
  Map<String, dynamic> _mealAt(int i) {
    if (i >= _mealRefs.length) return const <String, dynamic>{};
    final id = _mealRefs[i].id;
    return _food.firstWhere(
        (f) =>
            f['__ref'] is DocumentReference &&
            (f['__ref'] as DocumentReference).id == id,
        orElse: () => <String, dynamic>{});
  }

  bool _exDone(Map<String, dynamic> ex) {
    final r = ex['__ref'];
    if (r is! DocumentReference) return false;
    return _elogs.any((l) {
      final w = l['workout_exercise'];
      return w is DocumentReference && w.id == r.id && l['completed'] == true;
    });
  }

  List<Map<String, dynamic>> _vids = [];
  List<Map<String, dynamic>> _wsessions = [];

  Set<String> _readNotes = {};
  Future<void> _loadReadNotes() async {
    unawaited(_loadSeenFeedback());
    try {
      final p = await SharedPreferences.getInstance();
      _readNotes =
          (p.getStringList('read_coach_notes') ?? const <String>[]).toSet();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  bool _noteIsUnread(Map<String, dynamic> n) {
    final r = n['__ref'];
    return n['client_read_at'] == null &&
        !(r is DocumentReference && _readNotes.contains(r.id));
  }

  List<Map<String, dynamic>> get _noteList => _notes
      .where((n) => (n['content'] ?? '').toString().trim().isNotEmpty)
      .toList()
    ..sort((a, b) => _stampOf(b).compareTo(_stampOf(a)));
  bool get _hasUnreadNote => _noteList.any(_noteIsUnread);
  Future<void> _markNoteRead(Map<String, dynamic> n) async {
    final r = n['__ref'];
    if (r is! DocumentReference) return;
    _readNotes.add(r.id);
    if (mounted) setState(() {});
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList('read_coach_notes', _readNotes.toList());
    } catch (_) {}
    r.update({'client_read_at': FieldValue.serverTimestamp()}).catchError(
        (_) {});
  }

  Future<void> _openNotes() async {
    final list = _noteList;
    if (list.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No coach notes yet')));
      return;
    }
    await _openNote(list.firstWhere(_noteIsUnread, orElse: () => list.first));
  }

  Future<void> _openNote(Map<String, dynamic> n) async {
    final coachRef = _asRef(n['coachRef']) ?? _asRef(_user['coach']);
    var p = _person(coachRef);
    if (p.isEmpty && coachRef != null) {
      try {
        final s = await coachRef.get();
        final d = s.data();
        if (d is Map) p = Map<String, dynamic>.from(d);
      } catch (_) {}
    }
    if (!mounted) return;
    final res = await _showEnvSheet<String>(
        context,
        (c) => _CoachNoteSheet(
            note: n,
            coach: p,
            coachRef: coachRef,
            avatar: _smallAvatar(p, 48)));
    if (res == 'read' || res == 'reply') await _markNoteRead(n);
    if (res == 'reply' && mounted) {
      await _openCoachChat(
          _ChatQuote('note', '', (n['content'] ?? '').toString()));
    }
  }

  String get _coachDisplayName {
    final n = (_person(_user['coach'])['display_name'] ?? '').toString().trim();
    return n;
  }

  Future<DocumentReference?> _openVideoUpload({int? exIndex}) async {
    final plan = _todayPlan;
    final rows = plan == null
        ? <Map<String, dynamic>>[]
        : (_exercises[_exSource(plan).id] ?? <Map<String, dynamic>>[]);
    final first = rows.indexWhere((e) => !_exDone(e));
    final me = currentUserReference;
    final session = (plan != null && me != null)
        ? FirebaseFirestore.instance
            .collection('workout_sessions')
            .doc('${(plan['__ref'] as DocumentReference).id}_${me.id}')
        : null;
    return _showEnvSheet<DocumentReference>(
        context,
        (c) => _VideoUploader(
            plan: plan,
            exercises: rows,
            exIndex: exIndex ?? (first < 0 ? 0 : first),
            coach: _asRef(_user['coach']),
            session: session));
  }

  Future<void> _deleteVideoDoc(Map<String, dynamic> s) async {
    final path = (s['video_path'] ?? '').toString();
    try {
      if (path.isNotEmpty) await FirebaseStorage.instance.ref(path).delete();
    } catch (_) {}
    try {
      await (s['__ref'] as DocumentReference).delete();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Couldn\u2019t delete the video. Try again.')));
    }
  }

  Future<void> _confirmDeleteVideo(Map<String, dynamic> s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this video?'),
        content: const Text('Your coach won\u2019t be able to review it.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red)))
        ],
      ),
    );
    if (ok == true) await _deleteVideoDoc(s);
  }

  Future<void> _replaceVideo(Map<String, dynamic> s) async {
    final res = await _openVideoUpload();
    if (res != null) await _deleteVideoDoc(s);
  }

  String get _unitPref {
    final pref = (_user['weight_unit_pref'] ?? '').toString();
    if (pref == 'kg' || pref == 'lb') return pref;
    var unit = 'lb';
    DateTime? best;
    for (final m in _meas) {
      final w = (m['weight_unit'] ?? '').toString().toLowerCase();
      if (w.isEmpty) continue;
      final d = _dt(m['date']) ??
          _dt(m['created_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      if (best == null || d.isAfter(best)) {
        best = d;
        unit = w.startsWith('k') ? 'kg' : 'lb';
      }
    }
    return unit;
  }

  Future<void> _openLog({int? only}) async {
    final p = _todayPlan;
    if (p == null) return;
    final key = _exSource(p).id;
    final rows = _exercises[key] ?? [];
    if (rows.isEmpty && _exErr.contains(key)) {
      if (mounted) {
        _envBanner(context, 'error', 'Couldn’t load this workout',
            message: 'Check your connection and try again.',
            actionLabel: 'Retry', onAction: () {
          _exTries.remove(key);
          _exErr.remove(key);
          _loadPlanExercises(p);
        });
      }
      return;
    }
    if (rows.isEmpty && _exercisesLoading) {
      if (mounted)
        _envBanner(context, 'info', 'Loading your workout',
            message: 'Try again in a moment.');
      return;
    }
    if (!mounted) return;
    final coachRef = _asRef(_user['coach']);
    final cp = _person(coachRef);
    final r = await Navigator.of(context, rootNavigator: true).push<dynamic>(
        CupertinoPageRoute(
            settings: const RouteSettings(name: _kPlanRoute),
            builder: (_) => _WorkoutLogger(
                plan: p,
                exercises: rows,
                logs: _elogs,
                coach: coachRef,
                unit: _unitPref,
                coachName: (cp['display_name'] ?? '').toString(),
                coachPhoto: (cp['photo_url'] ?? '').toString(),
                startIndex: only,
                preview: _isFuture,
                subs: _vids)));
    if (!mounted || r is! Map) return;
    switch (r['result']) {
      case 'saved':
        _envBanner(context, 'success', 'Workout saved',
            message: 'Pick up where you left off from Training.',
            actionLabel: 'Continue',
            onAction: () => _openLog());
        break;
      case 'saved_local':
        _envBanner(context, 'info', 'Saved on this device',
            message: 'It will sync when you are back online.',
            actionLabel: 'Continue',
            onAction: () => _openLog());
        break;
      case 'discarded':
        _envBanner(context, 'info', 'Workout discarded');
        break;
    }
  }

  // ---------------- training (v3, 2026-12-09) ----------------
  // Training home answers: what am I training, what does my coach want, any form feedback.
  // The exercise list lives on the full-screen Workout Plan (see _WorkoutLogger).
  Map<String, dynamic>? _sessionFor(Map<String, dynamic>? p) {
    if (p == null) return null;
    final id = (p['__ref'] as DocumentReference).id;
    for (final x in _wsessions) {
      final w = x['workout'];
      if (w is DocumentReference && w.id == id) return x;
    }
    return null;
  }

  String _actionFor(Map<String, dynamic>? p) {
    final s = _sessionFor(p);
    final st = (s?['status'] ?? '').toString();
    if (st == 'completed' ||
        st == 'partial' ||
        (p?['status'] ?? '').toString() == 'completed') return 'View Workout';
    if (_isFuture) return 'View Workout';
    final done = s?['sets_completed'] is num ? s!['sets_completed'] as num : 0;
    if (s != null &&
        st != 'abandoned' &&
        (st == 'in_progress' || st == 'saved' || st == 'paused' || done > 0)) {
      return 'Continue Workout';
    }
    return 'Start Workout';
  }

  Widget _heroMeta(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          Icon(i, size: 19, color: Colors.white),
          const SizedBox(width: 8),
          Flexible(
              child: Text(t,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 15.5))),
        ]),
      );

  Widget _workoutHero([Map<String, dynamic>? plan]) {
    final w = _d;
    final p = plan;
    final has = p != null;
    final rows = has
        ? (_exercises[_exSource(p).id] ?? const <Map<String, dynamic>>[])
        : const <Map<String, dynamic>>[];
    final title =
        !has ? 'Rest day' : (p['workout_name'] ?? 'Workout').toString();
    final planImg = (p?['image_url'] ?? '').toString();
    final img = !has
        ? ''
        : (planImg.startsWith('http')
            ? planImg
            : (rows.isNotEmpty ? _exImage(rows.first) : ''));
    final mins = _asI(p?['duration_min']) ?? w.workoutMinutes ?? 0;
    final now = DateTime.now();
    final today = _sameDay(_date, now);
    final label = today
        ? (has ? 'Today’s Workout' : 'Today')
        : (has ? (_isFuture ? 'Upcoming Workout' : 'Workout') : _dateLabel);
    final byCoach = p?['assigned_by_coach'] == true;
    final coach = _coachDisplayName;
    final n = rows.length;
    final count = n > 0
        ? '$n ${n == 1 ? 'exercise' : 'exercises'}'
        : (!has
            ? ''
            : _exErr.contains(_exSource(p).id)
                ? 'Couldn’t load exercises'
                : (_exLoadingFor(p) ? 'Loading exercises…' : ''));
    final meta = [if (count.isNotEmpty) count, if (mins > 0) '~$mins min']
        .join('  $_kDot  ');
    final action = _actionFor(p);
    final removable = has &&
        p['assigned_by_coach'] != true &&
        _sessionFor(p) == null &&
        (p['status'] ?? '').toString() != 'completed';
    void open() {
      HapticFeedback.selectionClick();
      if (has) setState(() => _wSel = _planId(p));
      _openLog();
    }

    return Semantics(
      button: has,
      label: has ? '$label: $title. $meta. $action' : '$label: $title',
      excludeSemantics: true,
      onTap: has ? open : null,
      child: GestureDetector(
        onTap: has ? open : null,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: ColoredBox(
            color: const Color(0xFF161618),
            child: Stack(children: [
              if (img.isNotEmpty)
                Positioned.fill(
                    child: Image.network(img,
                        fit: BoxFit.cover,
                        alignment: Alignment.centerRight,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink())),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.bottomLeft,
                        end: Alignment.topRight,
                        colors: [
                          Color(0xEB000000),
                          Color(0xA6000000),
                          Color(0x59000000)
                        ]),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(label,
                          style: const TextStyle(
                              color: Color(0xE6FFFFFF),
                              fontSize: 15.5,
                              fontWeight: FontWeight.w500)),
                      const SizedBox(height: 4),
                      Text(title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _serif(36, color: Colors.white, height: 1.08)),
                      if (has) ...[
                        const SizedBox(height: 8),
                        if (meta.isNotEmpty)
                          _heroMeta(Icons.format_list_bulleted_rounded, meta),
                        _heroMeta(
                            byCoach
                                ? Icons.verified_outlined
                                : Icons.person_outline,
                            byCoach
                                ? 'Assigned by ${coach.isEmpty ? 'your coach' : coach}'
                                : 'Created by you'),
                        const SizedBox(height: 18),
                        Container(
                          height: 52,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: _kOrange,
                              borderRadius: BorderRadius.circular(26)),
                          child: Text(action,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ] else ...[
                        const SizedBox(height: 8),
                        Text(
                            _isFuture
                                ? 'Nothing scheduled for this day yet.'
                                : 'No workout assigned for this date. Recovery counts too.',
                            style: const TextStyle(
                                color: Color(0xCCFFFFFF),
                                fontSize: 15.5,
                                height: 1.4)),
                        const SizedBox(height: 4),
                      ],
                    ]),
              ),
              if (removable)
                Positioned(
                  top: 6,
                  right: 6,
                  child: IconButton(
                      onPressed: () => _planMenu(p),
                      tooltip: 'Workout options',
                      icon: const Icon(Icons.more_horiz,
                          size: 26, color: Colors.white),
                      constraints:
                          const BoxConstraints(minWidth: 44, minHeight: 44)),
                ),
            ]),
          ),
        ),
      ),
    );
  }

  /// Options for a workout the client added: remove it from this day (its saved workout stays).
  Future<void> _planMenu(Map<String, dynamic> p) async {
    final v = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, (p['workout_name'] ?? 'Workout').toString()),
            const SizedBox(height: 4),
            _SettingsRow(
                Icons.event_busy_outlined,
                'Remove from ${_dayLabel(_date)}',
                p['template'] != null
                    ? 'It stays in My Workouts.'
                    : 'Only this day’s workout is removed.',
                () => Navigator.pop(c, 'rm'),
                divider: false,
                chevron: false,
                color: const Color(0xFFD32F2F)),
          ]),
      maxHeight: 0.5,
    );
    if (v != 'rm' || !mounted) return;
    final list = _dayPlans;
    final i = list.indexWhere((x) => _planId(x) == _planId(p));
    final next =
        list.length < 2 ? null : list[i + 1 < list.length ? i + 1 : i - 1];
    try {
      await _queued((p['__ref'] as DocumentReference).delete());
      if (!mounted) return;
      setState(() => _wSel = next == null ? null : _planId(next));
      _envBanner(context, 'success', 'Workout removed');
    } catch (_) {
      if (mounted) {
        _envBanner(context, 'error', 'Workout not removed',
            message: 'Check your connection and try again.');
      }
    }
  }

  String get _wkHeading => _sameDay(_date, DateTime.now())
      ? 'Today’s Workouts'
      : (_isFuture ? 'Upcoming Workouts' : 'Workouts');

  /// Add Workout from the Training + button. A new workout becomes another card and is brought into view.
  Future<void> _openAddWorkout() async {
    final r = await _showAddWorkout(context,
        date: _date, kg: _kgPref, coach: _asRef(_user['coach']));
    if (r == null || !mounted) return;
    final d = r.date;
    setState(() {
      _date = DateTime(d.year, d.month, d.day);
      _wSel = r.planId;
    });
    _dateChanged(keepSel: true);
    if (!r.synced) {
      _envBanner(context, 'info', 'Saved on this device',
          message: 'It syncs when you’re back online.');
    }
    if (!r.start) return;
    for (var i = 0; i < 30 && mounted; i++) {
      final p = _todayPlan;
      if (p != null &&
          _planId(p) == r.planId &&
          (_exercises[_exSource(p).id]?.isNotEmpty ?? false)) break;
      await Future.delayed(const Duration(milliseconds: 100));
    }
    if (mounted) await _openLog();
  }

  Widget _sectionTitle(String t, {String? action, VoidCallback? onAction}) =>
      Row(children: [
        Expanded(
            child: Semantics(header: true, child: Text(t, style: _serif(27)))),
        if (action != null && onAction != null)
          Semantics(
            button: true,
            label: action,
            excludeSemantics: true,
            onTap: onAction,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAction,
              child: SizedBox(
                height: 44,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(action,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: _kOrange)),
                  const SizedBox(width: 2),
                  const Icon(Icons.chevron_right, size: 22, color: _kOrange),
                ]),
              ),
            ),
          ),
      ]);

  /// The selected day's note (notes carry a `date`), else the latest one sent before that day ends.
  Map<String, dynamic>? get _dayNote {
    final list = _noteList;
    if (list.isEmpty) return null;
    for (final n in list) {
      if (_sameDay(_dt(n['date']), _date)) return n;
    }
    final end = DateTime(_date.year, _date.month, _date.day + 1);
    for (final n in list) {
      if (_stampOf(n).isBefore(end)) return n;
    }
    return null;
  }

  Widget _noteRow(Map<String, dynamic> n,
      {bool preview = true, VoidCallback? onTap}) {
    final coachRef = _asRef(n['coachRef']) ?? _asRef(_user['coach']);
    final p = _person(coachRef);
    final name = (p['display_name'] ?? '').toString().trim();
    final unread = _noteIsUnread(n);
    final text = (n['content'] ?? '').toString().trim();
    final tap = onTap ?? () => _openNote(n);
    return Semantics(
      button: true,
      label:
          'Note from ${name.isEmpty ? 'your coach' : name}, ${_stamp(_stampOf(n))}${unread ? ', unread' : ''}. $text',
      excludeSemantics: true,
      onTap: tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            _smallAvatar(p, 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Flexible(
                          child: Text(name.isEmpty ? 'Your coach' : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: _kInk))),
                      if (unread)
                        Container(
                            margin: const EdgeInsets.only(left: 8),
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                                color: _kOrange, shape: BoxShape.circle)),
                    ]),
                    const SizedBox(height: 2),
                    Text(_stamp(_stampOf(n)),
                        style: const TextStyle(fontSize: 14.5, color: _kGray)),
                  ]),
            ),
          ]),
          const SizedBox(height: 12),
          Text(text,
              maxLines: preview ? 4 : null,
              overflow: preview ? TextOverflow.ellipsis : null,
              style: const TextStyle(fontSize: 16, height: 1.45, color: _kInk)),
        ]),
      ),
    );
  }

  Widget _coachNoteSection() {
    final n = _dayNote;
    final all = _noteList;
    final hasCoach = _asRef(_user['coach']) != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _sectionTitle('Coach’s note',
          action: all.isNotEmpty ? 'View all' : null, onAction: _openAllNotes),
      const SizedBox(height: 10),
      if (n == null)
        Text(
            hasCoach
                ? 'No notes from your coach yet.'
                : 'Connect with a coach to get notes on your training.',
            style: const TextStyle(fontSize: 15.5, color: _kGray))
      else
        _noteRow(n),
    ]);
  }

  Future<void> _openAllNotes() async {
    final list = _noteList;
    if (list.isEmpty) return;
    final pick = await _showEnvSheet<Map<String, dynamic>>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Coach’s notes', style: _serif(26)),
            const SizedBox(height: 14),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: list.length,
                separatorBuilder: (_, __) => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(height: 1, color: _kLine)),
                itemBuilder: (_, i) =>
                    _noteRow(list[i], onTap: () => Navigator.pop(c, list[i])),
              ),
            ),
          ]),
      maxHeight: 0.9,
    );
    if (pick != null && mounted) await _openNote(pick);
  }

  Set<String> _seenFeedback = {};
  Future<void> _loadSeenFeedback() async {
    try {
      final p = await SharedPreferences.getInstance();
      _seenFeedback =
          (p.getStringList('seen_form_feedback') ?? const <String>[]).toSet();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _markFeedbackSeen(String id) async {
    if (!_seenFeedback.add(id)) return;
    if (mounted) setState(() {});
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList('seen_form_feedback', _seenFeedback.toList());
    } catch (_) {}
  }

  String _subImage(Map<String, dynamic> s) {
    final ex = _asRef(s['exercise']);
    if (ex == null) return '';
    for (final l in _exercises.values) {
      for (final r in l) {
        final x = r['__ref'];
        if (x is DocumentReference && x.id == ex.id) return _exImage(r);
      }
    }
    return '';
  }

  Future<void> _openFormReview(Map<String, dynamic> s) async {
    final ref = s['__ref'];
    if (ref is! DocumentReference) return;
    final st = (s['review_status'] ?? '').toString();
    if (st == 'reviewed' || st == 'rerecord')
      unawaited(_markFeedbackSeen(ref.id));
    await _showEnvSheet(
      context,
      (c) => _FormReviewSheet(
          sub: s,
          coachName: _coachDisplayName,
          onReply: _user['coach'] is! DocumentReference
              ? null
              : (text) => _openCoachChat(_ChatQuote('feedback',
                  (s['exercise_name'] ?? 'form check').toString(), text)),
          onDelete: () {
            Navigator.pop(c);
            _confirmDeleteVideo(s);
          },
          onReplace: () {
            Navigator.pop(c);
            _replaceVideo(s);
          }),
      maxHeight: 0.94,
    );
  }

  Widget _formRow(Map<String, dynamic> s) {
    final id = (s['__ref'] as DocumentReference).id;
    final st = (s['review_status'] ?? '').toString();
    final fb = st == 'reviewed' || st == 'rerecord';
    final unread = fb && !_seenFeedback.contains(id);
    final status = st == 'reviewed'
        ? 'Feedback available'
        : (st == 'rerecord' ? 'New video requested' : 'Awaiting feedback');
    final up = s['uploaded_at'];
    final name = (s['exercise_name'] ?? 'Form check').toString();
    final img = _subImage(s);
    return Semantics(
      button: true,
      label: '$name form video. $status${unread ? ', new' : ''}',
      excludeSemantics: true,
      onTap: () => _openFormReview(s),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openFormReview(s),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 64,
                height: 64,
                child: Stack(fit: StackFit.expand, children: [
                  Container(color: const Color(0xFF1B1B1E)),
                  if (img.isNotEmpty)
                    Image.network(img,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                  const Center(
                      child: Icon(Icons.play_arrow_rounded,
                          color: Colors.white, size: 28)),
                ]),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Flexible(
                          child: Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w600,
                                  color: _kInk))),
                      if (unread)
                        Container(
                            margin: const EdgeInsets.only(left: 8),
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                                color: _kOrange, shape: BoxShape.circle)),
                    ]),
                    if (up is Timestamp)
                      Text(_stamp(up.toDate()),
                          style: const TextStyle(fontSize: 14, color: _kGray)),
                    Text(status,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: fb ? FontWeight.w600 : FontWeight.w400,
                            color: fb ? _kOrange : _kGray)),
                  ]),
            ),
            const Icon(Icons.chevron_right, size: 24, color: _kInk),
          ]),
        ),
      ),
    );
  }

  Future<void> _openAllVideos(List<Map<String, dynamic>> all) async {
    final pick = await _showEnvSheet<Map<String, dynamic>>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Form videos', style: _serif(26)),
            const SizedBox(height: 6),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final s in all)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.pop(c, s),
                    child: IgnorePointer(child: _formRow(s)),
                  ),
              ]),
            ),
          ]),
      maxHeight: 0.9,
    );
    if (pick != null && mounted) await _openFormReview(pick);
  }

  Widget _formReviewSection() {
    final plan = _todayPlan;
    final planRef = plan == null ? null : plan['__ref'] as DocumentReference;
    final all = List<Map<String, dynamic>>.from(_vids)
      ..sort((a, b) {
        final x = a['uploaded_at'], y = b['uploaded_at'];
        return (y is Timestamp ? y.millisecondsSinceEpoch : 0)
            .compareTo(x is Timestamp ? x.millisecondsSinceEpoch : 0);
      });
    final shown = (planRef != null
            ? all.where((s) => _asRef(s['workout'])?.id == planRef.id)
            : all.where((s) {
                final u = s['uploaded_at'];
                return u is Timestamp && _sameDay(u.toDate(), _date);
              }))
        .take(3)
        .toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _sectionTitle('Form review',
          action: all.length > shown.length ? 'View all' : null,
          onAction: () => _openAllVideos(all)),
      const SizedBox(height: 4),
      for (final s in shown) _formRow(s),
      if (!_isFuture)
        Semantics(
          button: true,
          label: 'Upload a form video. Get feedback on your technique.',
          excludeSemantics: true,
          onTap: () => _openVideoUpload(),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openVideoUpload(),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Row(children: [
                SizedBox(
                    width: 64,
                    child:
                        Icon(Icons.videocam_outlined, size: 32, color: _kInk)),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Upload a form video',
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: _kInk)),
                        SizedBox(height: 2),
                        Text('Get feedback on your technique.',
                            style: TextStyle(fontSize: 15, color: _kGray)),
                      ]),
                ),
                Icon(Icons.chevron_right, size: 24, color: _kInk),
              ]),
            ),
          ),
        ),
    ]);
  }

  Widget _training() {
    final plans = _dayPlans;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (plans.length > 1) ...[
        Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                  child: Semantics(
                      header: true,
                      child: Text(_wkHeading, style: _serif(27)))),
              Text('${plans.length} workouts',
                  style: const TextStyle(fontSize: 15, color: _kGray)),
            ]),
        const SizedBox(height: 12),
        _WkCarousel(
          key: ValueKey('wk_${_date.year}_${_date.month}_${_date.day}'),
          ids: [for (final p in plans) _planId(p)],
          index: _wIdx,
          card: (i) => _workoutHero(plans[i]),
          onChanged: (i) => setState(() => _wSel = _planId(plans[i])),
        ),
      ] else
        _workoutHero(plans.isEmpty ? null : plans.first),
      const SizedBox(height: 30),
      _coachNoteSection(),
      const SizedBox(height: 30),
      _formReviewSection(),
      const SizedBox(height: 12),
    ]);
  }

  // ---------------- progress (v2, 2026-12-09) ----------------
  // Weight + goal, weight trend, progress photos, body composition. Historical, so no date selector.
  // All figures come from body_measurements (the onboarding baseline is its first row) and progress_photos.
  int _wRange = 1;
  final Set<String> _colErr = {};
  double? _photoUp;
  bool? _sharePhotos;
  static const _wRangeDays = [7, 30, 90, 180, 0];
  static const _wRangeLabels = ['1W', '1M', '3M', '6M', 'All'];

  bool get _kgPref => _unitPref == 'kg';
  String get _wUnit => _kgPref ? 'kg' : 'lbs';
  double _disp(double kg) => _kgPref ? kg : kg * 2.20462;

  List<_WPoint> get _weights => _pWeights(_meas);

  double? get _targetKg {
    final u = _num(_user['target_weight_kg']);
    if (u != null && u > 0) return u;
    final rows = _meas
        .where((m) => (_num(m['target_weight']) ?? 0) > 0)
        .toList()
      ..sort((a, b) => (_dt(b['measured_at']) ?? DateTime(2000))
          .compareTo(_dt(a['measured_at']) ?? DateTime(2000)));
    return rows.isEmpty ? null : _num(rows.first['target_weight']);
  }

  double? get _heightCm {
    final u = _num(_user['height_cm']);
    if (u != null && u > 0) return u;
    final rows = _meas.where((m) => (_num(m['height_cm']) ?? 0) > 0).toList()
      ..sort((a, b) => (_dt(b['measured_at']) ?? DateTime(2000))
          .compareTo(_dt(a['measured_at']) ?? DateTime(2000)));
    if (rows.isNotEmpty) return _num(rows.first['height_cm']);
    final inch = _num(_user['height_in']);
    return (inch != null && inch > 0) ? inch * 2.54 : null;
  }

  Future<void> _logMeasure() => _openWeightSheet();

  Widget _plainLink(String t, VoidCallback? f, {IconData? icon}) => Semantics(
        button: true,
        label: t,
        excludeSemantics: true,
        onTap: f,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: f,
          child: SizedBox(
            height: 44,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: _kOrange),
                const SizedBox(width: 6),
              ],
              Text(t,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _kOrange)),
            ]),
          ),
        ),
      );

  Widget _progress() {
    if (_colErr.contains('body_measurements')) {
      return Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Couldn’t load your measurements.',
              style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w600, color: _kInk)),
          const SizedBox(height: 4),
          const Text('Check your connection and try again.',
              style: TextStyle(fontSize: 15, color: _kGray)),
          _plainLink('Try again', () {
            setState(() => _colErr.clear());
            _refresh();
          }),
        ]),
      );
    }
    if (!_ready.contains('body_measurements')) {
      Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
              color: const Color(0xFFF1F1F3),
              borderRadius: BorderRadius.circular(6)));
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 8),
        bar(70, 14),
        bar(150, 36),
        bar(110, 14),
        const SizedBox(height: 20),
        bar(double.infinity, 190),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _weightOverview(),
      const SizedBox(height: 20),
      _weightChartSection(),
      const SizedBox(height: 34),
      _photosSection(),
      const SizedBox(height: 34),
      _bodyComp(),
      const SizedBox(height: 12),
    ]);
  }

  Widget _weightOverview() {
    final pts = _weights;
    const label = TextStyle(fontSize: 15, color: _kGray);
    if (pts.isEmpty) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Weight', style: label),
        const SizedBox(height: 6),
        const Text('No weigh-ins yet.',
            style: TextStyle(fontSize: 17, color: _kInk)),
        _plainLink('Log weight', _logMeasure, icon: Icons.add),
      ]);
    }
    final cur = pts.last.kg;
    final target = _targetKg;
    final start = pts.first.kg;
    final dir = _pGoalDir(start, target);
    final ch = _pChange(pts, _wRangeDays[_wRange], DateTime.now());
    Widget changeLine() {
      if (ch == null) {
        return const Text('Log again to see your change',
            style: TextStyle(fontSize: 14.5, color: _kGray));
      }
      final d = _disp(ch.to) - _disp(ch.from);
      if (d.abs() < 0.05) {
        return const Text('No change',
            style: TextStyle(fontSize: 15, color: _kGray));
      }
      final pct = (ch.to - ch.from) / ch.from * 100;
      final good = _pIsProgress(ch.to - ch.from, dir, target, ch.to);
      return Text(
          '${d < 0 ? '↓' : '↑'} ${d.abs().toStringAsFixed(1)} $_wUnit (${pct < 0 ? '−' : '+'}${pct.abs().toStringAsFixed(1)}%)',
          style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: good ? _kGreen : _kGray));
    }

    Widget goal() {
      if (target == null) {
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Goal', style: label),
          const SizedBox(height: 4),
          _plainLink('Set goal', _openWeightGoal),
        ]);
      }
      final frac = _pGoalFraction(start, cur, target);
      final left = (_disp(cur) - _disp(target)).abs();
      final desc = dir == 0
          ? (left < 0.1
              ? 'Right on target'
              : 'Within ${left.toStringAsFixed(1)} $_wUnit')
          : (frac >= 1
              ? 'Goal reached'
              : '${left.toStringAsFixed(1)} $_wUnit to go');
      return Semantics(
        button: true,
        label:
            'Goal ${_disp(target).toStringAsFixed(1)} $_wUnit. $desc. Edit goal',
        excludeSemantics: true,
        onTap: _openWeightGoal,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _openWeightGoal,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Goal', style: label),
            const SizedBox(height: 4),
            Text.rich(TextSpan(children: [
              TextSpan(
                  text: _disp(target).toStringAsFixed(1), style: _serif(28)),
              TextSpan(
                  text: ' $_wUnit',
                  style: const TextStyle(fontSize: 15, color: _kGray)),
            ])),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                  value: frac,
                  minHeight: 4,
                  backgroundColor: _kLine,
                  valueColor: const AlwaysStoppedAnimation(_kOrange)),
            ),
            const SizedBox(height: 8),
            Text(desc, style: const TextStyle(fontSize: 14, color: _kGray)),
          ]),
        ),
      );
    }

    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Weight', style: label),
            const SizedBox(height: 4),
            Text.rich(TextSpan(children: [
              TextSpan(text: _disp(cur).toStringAsFixed(1), style: _serif(38)),
              TextSpan(
                  text: ' $_wUnit',
                  style: const TextStyle(fontSize: 16, color: _kGray)),
            ])),
            const SizedBox(height: 4),
            changeLine(),
          ]),
        ),
        const VerticalDivider(width: 32, thickness: 1, color: _kLine),
        Expanded(child: goal()),
      ]),
    );
  }

  Future<void> _openWeightGoal([BuildContext? ctx]) async {
    final cx = ctx ?? context;
    final me = currentUserReference;
    if (me == null) return;
    final t = _targetKg;
    final ctl = TextEditingController(
        text: t == null ? '' : _disp(t).toStringAsFixed(1));
    final v = await _showEnvSheet<String>(
      cx,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Weight goal', style: _serif(26)),
            const SizedBox(height: 6),
            const Text('Your goal is shared with your coach.',
                style: TextStyle(fontSize: 15, color: _kGray)),
            const SizedBox(height: 16),
            TextField(
              controller: ctl,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
              ],
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                  suffixText: _wUnit,
                  hintText: 'Target weight',
                  filled: true,
                  fillColor: const Color(0xFFF4F4F5),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none)),
            ),
            const SizedBox(height: 16),
            _Btn('Save goal', () => Navigator.pop(c, ctl.text.trim()),
                kind: _BtnKind.orange, height: 54, radius: 27),
            if (_num(_user['target_weight_kg']) != null)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.pop(c, '__clear'),
                child: const SizedBox(
                    height: 50,
                    child: Center(
                        child: Text('Remove goal',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: _kGray)))),
              ),
          ]),
      maxHeight: 0.7,
    );
    ctl.dispose();
    if (v == null || !mounted) return;
    Map<String, dynamic> data;
    if (v == '__clear') {
      data = {'target_weight_kg': FieldValue.delete()};
    } else {
      final n = double.tryParse(v.replaceAll(',', '.'));
      final kg = n == null ? null : (_kgPref ? n : n / 2.20462);
      if (kg == null || kg < 25 || kg > 350) {
        _envBanner(cx, 'error', 'Enter a realistic weight');
        return;
      }
      data = {'target_weight_kg': double.parse(kg.toStringAsFixed(2))};
    }
    setState(() {
      if (v == '__clear') {
        _user.remove('target_weight_kg');
      } else {
        _user['target_weight_kg'] = data['target_weight_kg'];
      }
    });
    try {
      final synced = await _queued(me.update(data));
      if (!synced && mounted) {
        _envBanner(cx, 'info', 'Goal saved on this device',
            message: 'It syncs when you’re back online.');
      }
    } catch (_) {
      if (mounted) {
        _envBanner(cx, 'error', 'Goal not saved',
            message: 'Check your connection and try again.');
      }
    }
  }

  Widget _weightChartSection() {
    final pts = _weights;
    if (pts.isEmpty) return const SizedBox.shrink();
    final now = DateTime.now();
    final days = _wRangeDays[_wRange];
    final from = days == 0
        ? pts.first.t
        : DateTime(now.year, now.month, now.day).subtract(Duration(days: days));
    final shown = pts.where((p) => !p.t.isBefore(from)).toList();
    final reduce = MediaQuery.of(context).disableAnimations;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        for (var i = 0; i < 5; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == _wRange,
              label: _wRangeLabels[i],
              excludeSemantics: true,
              onTap: () => setState(() => _wRange = i),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (i == _wRange) return;
                  HapticFeedback.selectionClick();
                  setState(() => _wRange = i);
                },
                child: Container(
                  height: 34,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: i == _wRange
                          ? const Color(0x14FF6500)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(17)),
                  child: Text(_wRangeLabels[i],
                      style: TextStyle(
                          fontSize: 14.5,
                          fontWeight:
                              i == _wRange ? FontWeight.w600 : FontWeight.w500,
                          color: i == _wRange ? _kOrange : _kGray)),
                ),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 14),
      AnimatedSwitcher(
        duration: Duration(milliseconds: reduce ? 0 : 220),
        child: shown.isEmpty
            ? SizedBox(
                key: ValueKey('empty$_wRange'),
                height: 72,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                      'No weigh-ins in this period. Last one was ${_stamp(pts.last.t).split(',').first}.',
                      style: const TextStyle(fontSize: 15, color: _kGray)),
                ),
              )
            : _WeightChart(
                key: ValueKey('chart$_wRange${shown.length}'),
                times: [for (final p in shown) p.t],
                values: [for (final p in shown) _disp(p.kg)],
                unit: _wUnit,
                from: from,
                to: now,
                weekLabels: days == 7,
              ),
      ),
      if (pts.length == 1)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(children: [
            const Expanded(
                child: Text('Log another weigh-in to see your trend.',
                    style: TextStyle(fontSize: 14.5, color: _kGray))),
            _plainLink('Log weight', _logMeasure),
          ]),
        ),
    ]);
  }

  // ----- progress photos -----
  List<Map<String, dynamic>> get _photoRows => _photos
      .where((x) =>
          _dt(x['taken_at']) != null &&
          (x['photo_path'] ?? '').toString().isNotEmpty)
      .toList()
    ..sort((a, b) => _dt(a['taken_at'])!.compareTo(_dt(b['taken_at'])!));

  String _angleOf(Map<String, dynamic> p) =>
      (p['angle'] ?? p['pose'] ?? '').toString().toLowerCase();

  Widget _photoTile(Map<String, dynamic> p, String label, double w, double h,
      List<Map<String, dynamic>> all) {
    final when = _dt(p['taken_at'])!;
    final angle = _angleOf(p);
    return Semantics(
      button: true,
      label: '$label photo, ${_md(when)}${angle.isEmpty ? '' : ', $angle'}',
      excludeSemantics: true,
      onTap: () => _openPhotoViewer(all, all.indexOf(p)),
      child: GestureDetector(
        onTap: () => _openPhotoViewer(all, all.indexOf(p)),
        child: SizedBox(
          width: w,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                  width: w,
                  height: h,
                  child:
                      _ProgressImage(path: (p['photo_path'] ?? '').toString())),
            ),
            const SizedBox(height: 8),
            Text(label,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600, color: _kInk)),
            Text(
                '${_md(when)}${angle.isEmpty ? '' : ' · ${angle[0].toUpperCase()}${angle.substring(1)}'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5, color: _kGray)),
          ]),
        ),
      ),
    );
  }

  Widget _addPhotoSlot(double w, double h) {
    final up = _photoUp;
    return Semantics(
      button: up == null,
      label: up == null
          ? 'Add progress photo'
          : 'Uploading photo, ${(up * 100).round()} percent',
      excludeSemantics: true,
      onTap: up == null ? _addProgressPhoto : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: up == null ? _addProgressPhoto : null,
        child: SizedBox(
          width: w,
          height: h,
          child: Center(
            child: up == null
                ? const Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.add_a_photo_outlined, size: 28, color: _kInk),
                    SizedBox(height: 8),
                    Text('Add photo',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _kInk)),
                  ])
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                            value: up > 0 ? up : null,
                            strokeWidth: 2,
                            color: _kOrange)),
                    const SizedBox(height: 8),
                    Text('Uploading ${(up * 100).round()}%',
                        style: const TextStyle(fontSize: 14, color: _kGray)),
                  ]),
          ),
        ),
      ),
    );
  }

  Widget _photosSection() {
    final all = _photoRows;
    final first = all.isEmpty ? null : all.first;
    Map<String, dynamic>? latest;
    if (all.length > 1) {
      final a = _angleOf(first!);
      final same = all
          .where(
              (p) => !identical(p, first) && a.isNotEmpty && _angleOf(p) == a)
          .toList();
      latest = same.isNotEmpty ? same.last : all.last;
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _sectionTitle('Progress Photos',
          action: 'See all', onAction: () => _openGallery()),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (c, box) {
        const gap = 12.0;
        final w = (box.maxWidth - gap * 2) / 3;
        final h = w * 4 / 3;
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (first != null) ...[
            _photoTile(first, 'Starting', w, h, all),
            const SizedBox(width: gap),
          ],
          if (latest != null) ...[
            _photoTile(latest, 'Latest', w, h, all),
            const SizedBox(width: gap),
          ],
          _addPhotoSlot(w, h),
          if (first == null)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 4, top: 4),
                child: SizedBox(
                  height: h,
                  child: const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                        'Photos show changes the scale can’t. They stay private unless you share them with your coach.',
                        style: TextStyle(
                            fontSize: 14.5, height: 1.4, color: _kGray)),
                  ),
                ),
              ),
            ),
        ]);
      }),
    ]);
  }

  Future<void> _addProgressPhoto() async {
    final me = currentUserReference;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (me == null || uid == null || _photoUp != null) return;
    var angle = 'front';
    final src = await _showEnvSheet<ImageSource>(
      context,
      (c) => StatefulBuilder(
        builder: (c, set) {
          Widget opt(IconData i, String t, ImageSource s) => Semantics(
                button: true,
                label: t,
                excludeSemantics: true,
                onTap: () => Navigator.pop(c, s),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.pop(c, s),
                  child: Container(
                    height: 58,
                    decoration: const BoxDecoration(
                        border: Border(bottom: BorderSide(color: _kLine))),
                    child: Row(children: [
                      Icon(i, size: 24, color: _kInk),
                      const SizedBox(width: 14),
                      Text(t,
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w500,
                              color: _kInk)),
                    ]),
                  ),
                ),
              );
          return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Add progress photo', style: _serif(26)),
                const SizedBox(height: 14),
                Row(children: [
                  for (final a in const ['front', 'side', 'back'])
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => set(() => angle = a),
                        child: Column(children: [
                          Text('${a[0].toUpperCase()}${a.substring(1)}',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: angle == a
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: angle == a ? _kInk : _kGray)),
                          const SizedBox(height: 8),
                          Container(
                              height: 3,
                              color:
                                  angle == a ? _kOrange : Colors.transparent),
                        ]),
                      ),
                    ),
                ]),
                const Divider(height: 1, color: _kLine),
                const SizedBox(height: 4),
                opt(Icons.photo_camera_outlined, 'Take photo',
                    ImageSource.camera),
                opt(Icons.photo_library_outlined, 'Choose from library',
                    ImageSource.gallery),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.pop(c),
                  child: const SizedBox(
                      height: 52,
                      child: Center(
                          child: Text('Cancel',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: _kGray)))),
                ),
              ]);
        },
      ),
      maxHeight: 0.7,
    );
    if (src == null || !mounted) return;
    final bytes = src == ImageSource.camera
        ? await _cameraBytes(context)
        : await _libraryBytes(context);
    if (bytes == null || !mounted) return;
    await _uploadProgressPhoto(me, uid, bytes, angle);
  }

  Future<void> _uploadProgressPhoto(
      DocumentReference me, String uid, Uint8List bytes, String angle) async {
    if (bytes.length >= 10 * 1024 * 1024) {
      _envBanner(context, 'error', 'That photo is too large',
          message: 'Choose a photo under 10 MB.');
      return;
    }
    setState(() => _photoUp = 0);
    final path =
        'progress_photos/$uid/${DateTime.now().millisecondsSinceEpoch}.jpg';
    try {
      final task = FirebaseStorage.instance.ref(path).putData(
          bytes,
          SettableMetadata(
              contentType: 'image/jpeg',
              cacheControl: 'private, max-age=31536000'));
      task.snapshotEvents.listen((s) {
        if (mounted && s.totalBytes > 0) {
          setState(() => _photoUp = s.bytesTransferred / s.totalBytes);
        }
      }, onError: (_) {});
      await task.timeout(const Duration(seconds: 90));
      _ProgressImage.seed(path, bytes);
      await _queued(
          FirebaseFirestore.instance.collection('progress_photos').doc().set({
        'client': me,
        'created_by': me,
        'photo_path': path,
        'angle': angle,
        'taken_at': Timestamp.now(),
        'created_at': FieldValue.serverTimestamp(),
        'shared_with_coach': _sharePhotos ?? false,
        'source': 'progress',
      }));
      HapticFeedback.lightImpact();
      if (mounted) setState(() => _photoUp = null);
    } catch (_) {
      if (!mounted) return;
      setState(() => _photoUp = null);
      _envBanner(context, 'error', 'Photo not uploaded',
          message: 'Check your connection and try again.',
          actionLabel: 'Retry',
          onAction: () => _uploadProgressPhoto(me, uid, bytes, angle));
    }
  }

  DocumentReference? get _coachLink {
    final me = currentUserReference;
    final coach = _asRef(_user['coach']);
    if (me == null || coach == null) return null;
    return FirebaseFirestore.instance
        .collection('coach_clients')
        .doc('${coach.id}_${me.id}');
  }

  Future<void> _loadShare() async {
    final link = _coachLink;
    if (link == null) return;
    try {
      final s = await link.get();
      if (mounted) {
        setState(() => _sharePhotos =
            (s.data() as Map<String, dynamic>?)?['share_photos'] == true);
      }
    } catch (_) {}
  }

  /// Coach access to photos needs both: share_photos on the relationship (Storage) and shared_with_coach
  /// on each photo (Firestore). Turning it off revokes both.
  Future<bool> _setShare(bool on) async {
    final link = _coachLink;
    if (link == null) return false;
    try {
      await _queued(link.update({'share_photos': on}));
      final b = FirebaseFirestore.instance.batch();
      for (final p in _photos) {
        final r = p['__ref'];
        if (r is DocumentReference) b.update(r, {'shared_with_coach': on});
      }
      await _queued(b.commit());
      if (mounted) setState(() => _sharePhotos = on);
      _rev2.bump();
      return true;
    } catch (_) {
      if (mounted) {
        _envBanner(context, 'error', 'Sharing not updated',
            message: 'Check your connection and try again.');
      }
      return false;
    }
  }

  Future<void> _openGallery() async {
    unawaited(_loadShare());
    await Navigator.of(context, rootNavigator: true).push(CupertinoPageRoute(
      builder: (_) => DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: 'Geist'),
        child: _PhotoGallery(
          photos: () => _photoRows,
          hasCoach: _coachLink != null,
          share: () => _sharePhotos,
          onShare: _setShare,
          onAdd: _addProgressPhoto,
          onOpen: (list, i) => _openPhotoViewer(list, i),
          listen: _rev2,
        ),
      ),
    ));
  }

  final _Rev _rev2 = _Rev();

  Future<void> _openPhotoViewer(List<Map<String, dynamic>> list, int i) async {
    if (i < 0 || list.isEmpty) return;
    await Navigator.of(context, rootNavigator: true).push(PageRouteBuilder(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => _PhotoViewer(
          photos: list,
          index: i,
          onDelete: (p) async {
            final r = p['__ref'];
            if (r is! DocumentReference) return false;
            try {
              await _queued(r.delete());
              final path = (p['photo_path'] ?? '').toString();
              if (path.startsWith('progress_photos/')) {
                FirebaseStorage.instance.ref(path).delete().catchError((_) {});
              }
              return true;
            } catch (_) {
              return false;
            }
          }),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }

  // ----- body composition -----
  Widget _bodyComp() {
    final ms = _meas.where((m) => _dt(m['measured_at']) != null).toList()
      ..sort(
          (a, b) => _dt(a['measured_at'])!.compareTo(_dt(b['measured_at'])!));
    List<Map<String, dynamic>> has(String k) =>
        ms.where((m) => (_num(m[k]) ?? 0) > 0).toList();
    final bf = has('body_fat_pct');
    final mu = has('muscle_mass');
    double muDisp(Map<String, dynamic> m) {
      final v = _num(m['muscle_mass'])!;
      final kg =
          (m['weight_unit'] ?? 'lb').toString().toLowerCase().startsWith('k')
              ? v
              : v / 2.20462;
      return _disp(kg);
    }

    final w = _weights;
    final bmi = w.isEmpty ? null : _pBmi(w.last.kg, _heightCm);
    String? change(List<Map<String, dynamic>> l,
        double Function(Map<String, dynamic>) f, String unit) {
      if (l.length < 2) return null;
      final d = f(l.last) - f(l.first);
      if (d.abs() < 0.05) return 'No change';
      return '${d < 0 ? '↓' : '↑'} ${d.abs().toStringAsFixed(1)}$unit since ${_md(_dt(l.first['measured_at'])!)}';
    }

    final items = <Widget>[
      if (bf.isNotEmpty)
        _compItem(
            Icons.water_drop_outlined,
            'Body fat',
            _num(bf.last['body_fat_pct'])!.toStringAsFixed(1),
            '%',
            change(bf, (m) => _num(m['body_fat_pct'])!, '%')),
      if (mu.isNotEmpty)
        _compItem(
            Icons.fitness_center,
            'Muscle mass',
            muDisp(mu.last).toStringAsFixed(1),
            ' $_wUnit',
            change(mu, muDisp, ' $_wUnit')),
      if (bmi != null)
        _compItem(Icons.straighten, 'BMI', bmi.toStringAsFixed(1), '', null),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _sectionTitle('Body Composition'),
      const SizedBox(height: 14),
      if (items.isEmpty)
        const Text(
            'Add body fat or muscle mass whenever you have them. Nothing here is estimated.',
            style: TextStyle(fontSize: 15, height: 1.4, color: _kGray))
      else
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                const VerticalDivider(width: 28, thickness: 1, color: _kLine),
              Expanded(child: items[i]),
            ],
          ]),
        ),
      _circBlock(),
      Row(children: [
        if (bf.isEmpty || mu.isEmpty)
          _plainLink('Add measurements', _openCompSheet, icon: Icons.add),
        const Spacer(),
        if (_meas.isNotEmpty) _plainLink('History', _openMeasureHistory),
      ]),
    ]);
  }

  Widget _compItem(IconData icon, String label, String value, String unit,
          String? change) =>
      Semantics(
        button: true,
        label: '$label $value$unit${change == null ? '' : '. $change'}',
        excludeSemantics: true,
        onTap: label == 'BMI' ? _openWeightSheet : _openCompSheet,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: label == 'BMI' ? _openWeightSheet : _openCompSheet,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 22, color: _kInk),
            const SizedBox(height: 10),
            Text(label, style: const TextStyle(fontSize: 14, color: _kGray)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(TextSpan(children: [
                TextSpan(text: value, style: _serif(26)),
                TextSpan(
                    text: unit,
                    style: const TextStyle(fontSize: 14, color: _kGray)),
              ])),
            ),
            if (change != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(change,
                    style: const TextStyle(fontSize: 13, color: _kGray)),
              ),
          ]),
        ),
      );

  static String _fmt(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.pct);
  final double pct;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final rect = Rect.fromLTWH(
        stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    canvas.drawArc(
        rect,
        0,
        2 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = const Color(0xFFE6E6E8));
    if (pct > 0) {
      canvas.drawArc(
          rect,
          -math.pi / 2,
          2 * math.pi * pct,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..strokeCap = StrokeCap.round
            ..color = _kOrange);
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.pct != pct;
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.v, this.labels);
  final List<double> v;
  final List<String>? labels;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 36.0, bottom = 24.0, top = 8.0, right = 10.0;
    final minV = v.reduce(math.min);
    final maxV = v.reduce(math.max);
    final pad = (maxV - minV) == 0 ? 1.0 : (maxV - minV) * 0.25;
    final lo = minV - pad, hi = maxV + pad;
    final cw = size.width - left - right;
    final ch = size.height - top - bottom;
    Offset pt(int i) => Offset(left + cw * i / (v.length - 1),
        top + ch * (1 - (v[i] - lo) / (hi - lo)));

    final tp = TextPainter(textDirection: ui.TextDirection.ltr);
    void text(String s, Offset o, {bool right = false}) {
      tp.text = TextSpan(
          text: s, style: const TextStyle(fontSize: 12, color: _kGray));
      tp.layout();
      tp.paint(canvas, right ? Offset(o.dx - tp.width, o.dy) : o);
    }

    final grid = Paint()
      ..color = _kLine
      ..strokeWidth = 1;
    for (int g = 0; g < 4; g++) {
      final y = top + ch * g / 3;
      canvas.drawLine(Offset(left, y), Offset(left + cw, y), grid);
      text((hi - (hi - lo) * g / 3).round().toString(), Offset(left - 6, y - 7),
          right: true);
    }

    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (int i = 1; i < v.length; i++) {
      final a = pt(i - 1), b = pt(i);
      final mx = (a.dx + b.dx) / 2;
      path.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    final fill = Path.from(path)
      ..lineTo(pt(v.length - 1).dx, top + ch)
      ..lineTo(pt(0).dx, top + ch)
      ..close();
    canvas.drawPath(
        fill,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x40FF6500), Color(0x00FF6500)])
              .createShader(Rect.fromLTWH(left, top, cw, ch)));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = _kOrange);
    for (int i = 0; i < v.length; i++) {
      canvas.drawCircle(pt(i), 5, Paint()..color = Colors.white);
      canvas.drawCircle(
          pt(i),
          5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = _kOrange);
    }
    if (labels != null) {
      final n = math.min(labels!.length, v.length);
      for (int i = 0; i < n; i++) {
        tp.text = TextSpan(
            text: labels![i],
            style: const TextStyle(fontSize: 12, color: _kGray));
        tp.layout();
        final x = (pt(i).dx - tp.width / 2)
            .clamp(0.0, size.width - tp.width)
            .toDouble();
        tp.paint(canvas, Offset(x, size.height - 16));
      }
    }
  }

  @override
  bool shouldRepaint(_TrendPainter o) => true;
}
// ============================================================
// PASTE THIS BLOCK AT THE VERY END of EnvisionDashboard
// (after the _TrendPainter class, before the final "// Set your widget
// name..." comment). It adds: Add Workout sheet (Coach Workouts + Create
// Your Own) and the workout logger. No new imports needed.
// ============================================================

// Exercise photos: coach-uploaded thumbnail_url first, else the shared 876-exercise library image
// (free-exercise-db, pinned commit \u2014 same source the Envision web dashboard uses).
const String _kExImgBase =
    'https://cdn.jsdelivr.net/gh/yuhonas/free-exercise-db@f00c92c7dcf1216a928a52c3706c7ce8e2f71ed5/exercises';

String _exImage(Map<String, dynamic>? row) {
  if (row == null) return '';
  final t = (row['thumbnail_url'] ?? '').toString();
  if (t.startsWith('http')) return t;
  final c = (row['catalog_id'] ?? '').toString();
  if (c.isEmpty || !RegExp(r"^[A-Za-z0-9_().,'-]+$").hasMatch(c)) return '';
  return '$_kExImgBase/${Uri.encodeComponent(c)}/0.jpg';
}

// ---------------- Workout logger ----------------
const String _kTimes = '\u00D7';
const String _kDot = '\u00B7';
const String _kDash = '\u2014';
String _numStr(num v) =>
    v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
double? _asD(dynamic v) => v is num ? v.toDouble() : null;
int? _asI(dynamic v) => v is num ? v.round() : null;
DocumentReference? _asRef(dynamic v) => v is DocumentReference ? v : null;
String _mmss(int s) {
  if (s < 0) s = 0;
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, r = s % 60;
  final rr = r.toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$rr' : '$m:$rr';
}

String _stampLong(DateTime d) {
  const mo = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${mo[d.month - 1]} ${d.day} $_kDot $h:${d.minute.toString().padLeft(2, '0')} ${d.hour >= 12 ? 'PM' : 'AM'}';
}

Future<T?> _showEnvSheet<T>(
    BuildContext context, Widget Function(BuildContext) builder,
    {double maxHeight = 0.92}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withAlpha(115),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * maxHeight),
        child: Container(
          decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
          padding: EdgeInsets.fromLTRB(
              20, 12, 20, MediaQuery.of(ctx).padding.bottom + 16),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                    child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                            color: const Color(0xFFD9D9DE),
                            borderRadius: BorderRadius.circular(4)))),
                Flexible(child: builder(ctx)),
              ]),
        ),
      ),
    ),
  );
}

// ----- In-app banner (one at a time, below the status bar). kind: success | info | warning | error -----
OverlayEntry? _bannerEntry;
Timer? _bannerTimer;
String _bannerKey = '';
void _hideEnvBanner() {
  _bannerTimer?.cancel();
  _bannerEntry?.remove();
  _bannerEntry = null;
  _bannerKey = '';
}

void _envBanner(BuildContext context, String kind, String title,
    {String message = '', String? actionLabel, VoidCallback? onAction}) {
  final key = '$kind|$title|$message';
  if (_bannerEntry != null && _bannerKey == key) return;
  _hideEnvBanner();
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  final Color c = switch (kind) {
    'success' => _kOrange,
    'warning' => const Color(0xFFB7791F),
    'error' => const Color(0xFFD32F2F),
    _ => _kInk
  };
  final IconData icon = switch (kind) {
    'success' => Icons.check_circle,
    'warning' => Icons.warning_amber_rounded,
    'error' => Icons.error_outline,
    _ => Icons.info_outline
  };
  _bannerKey = key;
  _bannerEntry = OverlayEntry(
    builder: (ctx) => Positioned(
      top: MediaQuery.of(ctx).padding.top + 8,
      left: 12,
      right: 12,
      child: Material(
        color: Colors.transparent,
        child: Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 2, 8),
            decoration: BoxDecoration(
                color: const Color(0xFFFFFBF7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _kLine),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 16,
                      offset: Offset(0, 4))
                ]),
            child: Row(children: [
              Icon(icon, color: c, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: _kInk)),
                        if (message.isNotEmpty)
                          Text(message,
                              style: const TextStyle(
                                  fontSize: 13, height: 1.3, color: _kGray)),
                      ]),
                ),
              ),
              if (actionLabel != null)
                TextButton(
                  onPressed: () {
                    _hideEnvBanner();
                    if (onAction != null) onAction();
                  },
                  child: Text(actionLabel,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _kOrange)),
                ),
              IconButton(
                  onPressed: _hideEnvBanner,
                  tooltip: 'Dismiss',
                  icon: const Icon(Icons.close, size: 18, color: _kGray),
                  constraints:
                      const BoxConstraints(minWidth: 44, minHeight: 44)),
            ]),
          ),
        ),
      ),
    ),
  );
  overlay.insert(_bannerEntry!);
  final secs = kind == 'error'
      ? 0
      : ((kind == 'warning' || actionLabel != null) ? 8 : 4);
  if (secs > 0) _bannerTimer = Timer(Duration(seconds: secs), _hideEnvBanner);
}

/// Circular countdown ring.
class _RestRingPainter extends CustomPainter {
  _RestRingPainter(this.frac, {this.done = false});
  final double frac;
  final bool done;
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 6;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..color = const Color(0xFFEAE5E0);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..color = _kOrange;
    canvas.drawCircle(c, r, track);
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 2,
        2 * math.pi * (done ? 1.0 : frac.clamp(0.0, 1.0)), false, arc);
  }

  @override
  bool shouldRepaint(_RestRingPainter o) => o.frac != frac || o.done != done;
}

enum _BtnKind { black, gray, orange, outline }

class _Btn extends StatelessWidget {
  const _Btn(this.label, this.onTap,
      {this.kind = _BtnKind.black,
      this.icon,
      this.height = 52,
      this.radius = 14,
      this.badge = false});
  final String label;
  final VoidCallback? onTap;
  final _BtnKind kind;
  final IconData? icon;
  final double height;
  final double radius;
  final bool badge;
  @override
  Widget build(BuildContext context) {
    final bg = switch (kind) {
      _BtnKind.black => _kInk,
      _BtnKind.orange => _kOrange,
      _BtnKind.gray => const Color(0xFFEDEDEF),
      _BtnKind.outline => Colors.white
    };
    final fg = (kind == _BtnKind.black || kind == _BtnKind.orange)
        ? Colors.white
        : _kInk;
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: height,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(radius),
              border: kind == _BtnKind.outline
                  ? Border.all(color: const Color(0xFFD9D9DE))
                  : null),
          child: Stack(clipBehavior: Clip.none, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: fg),
                  const SizedBox(width: 8)
                ],
                Text(label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700, color: fg)),
              ]),
            ),
            if (badge)
              Positioned(
                  right: -10,
                  top: -2,
                  child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                          color: _kOrange,
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: Colors.white, width: 1.5)))),
          ]),
        ),
      ),
    );
  }
}

class _SetRow {
  _SetRow(
      {required this.prescribedWeight,
      required this.prescribedReps,
      String weight = '',
      String reps = ''})
      : w = TextEditingController(text: weight),
        r = TextEditingController(text: reps);
  final double? prescribedWeight;
  final int? prescribedReps;
  final TextEditingController w, r;
  bool done = false;
  bool skipped = false;
  bool pr = false;
  int? rpe;
  DateTime? doneAt;
  int? restSeconds;
  int? restTaken;
  double? get weight => double.tryParse(w.text.trim().replaceAll(',', '.'));
  int? get reps => int.tryParse(r.text.trim());
  void dispose() {
    w.dispose();
    r.dispose();
  }
}

class _Ex {
  _Ex(this.row, this.ref, this.name);
  final Map<String, dynamic> row;
  final DocumentReference ref;
  final String name;
  final List<_SetRow> sets = [];
  int assigned = 0;
  bool bodyweight = false;
  String unit = 'lb';
  String prescribedUnit = '';
  int rest = 90;
  String note = '';
  int? noteSet;
  bool pain = false;
  int painReports = 0;
  bool modified = false;
  String modifiedReason = '';
  String replacedWith = '';
  String replacedId = '';
  String replacementInstructions = '';
  String skipped = '';
  int videos = 0;

  /// Timed exercises (planks, stretches, cardio): planned seconds per set, shown in sec or min.
  int? targetSec;
  int durUnit = 1;
  bool get timed => targetSec != null;
  DocumentReference? logRef;
  DocumentReference? videoRef;
  DocumentReference? painRef;
  String get lookup => replacedWith.isNotEmpty ? replacedWith : name;
  String get title {
    if (replacedWith.isNotEmpty) return replacedWith;
    final i = name.indexOf(' - ');
    return i > 0 ? name.substring(0, i).trim() : name;
  }

  String get variation {
    if (replacedWith.isNotEmpty) return '';
    final v = (row['variation'] ?? '').toString().trim();
    if (v.isNotEmpty) return v;
    final i = name.indexOf(' - ');
    return i > 0 ? name.substring(i + 3).trim() : '';
  }

  String get cue {
    for (final k in const ['coach_cue', 'cue', 'coach_notes']) {
      final v = (row[k] ?? '').toString().trim();
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  String get instructions =>
      replacedWith.isNotEmpty && replacementInstructions.isNotEmpty
          ? replacementInstructions
          : (row['instructions'] ?? '').toString().trim();
  String get thumb => replacedId.isNotEmpty
      ? _exImage({'catalog_id': replacedId})
      : _exImage(row);
  String get prescription =>
      '${row['sets'] ?? assigned} sets $_kTimes ${row['target_reps'] ?? '-'} reps';
  bool get complete =>
      skipped.isEmpty &&
      sets.isNotEmpty &&
      sets.every((s) => s.done || s.skipped) &&
      sets.any((s) => s.done);
  int get doneCount => sets.where((s) => s.done).length;
  int get remaining => sets.where((s) => !s.done && !s.skipped).length;
  int get activeIndex => sets.indexWhere((s) => !s.done && !s.skipped);
  void dispose() {
    for (final s in sets) {
      s.dispose();
    }
  }
}

class _Hist {
  List<List<double>> last = [];
  double bestWeight = 0;
  int bestReps = 0;
}

enum _Phase { logging, rest, exerciseDone, summary }

class _WorkoutLogger extends StatefulWidget {
  const _WorkoutLogger(
      {required this.plan,
      required this.exercises,
      required this.logs,
      required this.coach,
      required this.unit,
      this.coachName = '',
      this.coachPhoto = '',
      this.startIndex,
      this.preview = false,
      this.subs = const []});
  final Map<String, dynamic> plan;
  final List<Map<String, dynamic>> exercises;
  final List<Map<String, dynamic>> logs;
  final DocumentReference? coach;
  final String unit;
  final String coachName;
  final String coachPhoto;
  final int? startIndex;

  /// A future-dated workout: browse only, nothing is written.
  final bool preview;

  /// The client's form-video submissions (for per-exercise review status).
  final List<Map<String, dynamic>> subs;
  @override
  State<_WorkoutLogger> createState() => _WorkoutLoggerState();
}

class _WorkoutLoggerState extends State<_WorkoutLogger> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  late final DocumentReference _me = currentUserReference!;
  late final DocumentReference _plan =
      widget.plan['__ref'] as DocumentReference;
  late final DocumentReference _session =
      _db.collection('workout_sessions').doc('${_plan.id}_${_me.id}');
  final List<_Ex> _ex = [];
  final Map<String, _Hist> _hist = {};
  final List<DocumentReference> _createdLogs = [];
  final TextEditingController _overall = TextEditingController();
  int _cur = 0;
  _Phase _phase = _Phase.logging;
  DateTime _started = DateTime.now();
  DateTime? _restEnd;
  // V3-TIMING: active time = accumulated closed intervals + the open one. Persisted timestamps are the source of truth.
  int _activeBase = 0;
  DateTime? _activeSince;
  bool _paused = false;
  bool _legacyTiming = false;
  bool _restReady = false;
  int? _restLeftSaved;
  DateTime? _restBegan;
  int _restPausedMs = 0;
  DateTime? _restPausedAt;
  DateTime _lastBeat = DateTime.now();
  bool _leaving = false;
  int _failedWrites = 0;
  int _restTotal = 90;
  int _lastEx = -1, _lastSet = -1;
  Timer? _tick;
  Timer? _draftTimer;
  Timer? _toastTimer;
  String? _toast;
  int _pending = 0;
  bool _loading = true;
  bool _submitting = false;
  bool _flash = false;
  bool _existingSession = false;
  bool _partial = false;
  String get _unit => widget.unit == 'kg' ? 'kg' : 'lb';
  @override
  void initState() {
    super.initState();
    _buildExercises();
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted || _paused || _loading) return;
      final now = DateTime.now();
      // Only the clock labels listen to this; the screens are not rebuilt every tick.
      if (_restEnd != null && !_restEnd!.isAfter(now)) _restExpired();
      _timerTick(now);
      _clock.value = now.millisecondsSinceEpoch ~/ 1000;
      if (_activeSince != null && now.difference(_lastBeat).inSeconds >= 30) {
        _lastBeat = now;
        _session.set({'updated_at': Timestamp.now()},
            SetOptions(merge: true)).catchError((_) {});
      }
    });
    _init();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _draftTimer?.cancel();
    _toastTimer?.cancel();
    _overall.dispose();
    _rev.dispose();
    _clock.dispose();
    _planScroll.dispose();
    for (final e in _ex) {
      e.dispose();
    }
    super.dispose();
  }

  void _buildExercises() {
    for (final row in widget.exercises) {
      final ref = row['__ref'] as DocumentReference;
      final e = _Ex(row, ref, (row['exercise_name'] ?? 'Exercise').toString());
      e.assigned = (_asI(row['sets']) ?? 3).clamp(1, 12);
      e.rest = (_asI(row['rest_seconds']) ?? 90).clamp(10, 600);
      final tw = _asD(row['target_weight']) ?? 0;
      final unitRaw =
          (row['target_weight_unit'] ?? '').toString().toLowerCase();
      e.prescribedUnit = unitRaw;
      e.unit = _unit;
      e.bodyweight = unitRaw == 'bodyweight' ||
          (tw <= 0 &&
              RegExp(r'pull.?up|chin.?up|push.?up|dip|plank|sit.?up|crunch|burpee|bodyweight',
                      caseSensitive: false)
                  .hasMatch(e.name));
      final ts = _asI(row['duration_seconds']) ??
          _asI(row['target_seconds']) ??
          _durSec('${row['target_reps'] ?? ''}');
      if (ts != null && ts > 0) {
        e.targetSec = ts;
        e.durUnit = ts >= 60 && ts % 60 == 0 ? 60 : 1;
        e.bodyweight = true;
      }
      final reps = e.timed
          ? null
          : int.tryParse(RegExp(r'\d+')
                  .firstMatch('${row['target_reps'] ?? ''}')
                  ?.group(0) ??
              '');
      Map<String, dynamic>? log;
      for (final l in widget.logs) {
        final w = _asRef(l['workout_exercise']);
        if (w != null && w.id == ref.id) {
          log = l;
          break;
        }
      }
      final saved = (log?['sets'] is List)
          ? List<Map<String, dynamic>>.from((log!['sets'] as List)
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m)))
          : <Map<String, dynamic>>[];
      final legacyReps = (log?['actual_reps'] is List)
          ? log!['actual_reps'] as List
          : const [];
      final legacyW = (log?['actual_weights'] is List)
          ? log!['actual_weights'] as List
          : const [];
      final legacyDone = _asI(log?['completed_sets']) ?? 0;
      final count = [e.assigned, saved.length, legacyReps.length]
          .reduce(math.max)
          .clamp(1, 20);
      for (int i = 0; i < count; i++) {
        final s = _SetRow(
            prescribedWeight: tw > 0 ? tw : null,
            prescribedReps: reps,
            weight: tw > 0 ? _numStr(tw) : '',
            reps: e.timed
                ? _numStr(e.targetSec! / e.durUnit)
                : (reps?.toString() ?? ''));
        if (i < saved.length) {
          final m = saved[i];
          s.done = m['completed'] == true;
          s.skipped = m['skipped'] == true;
          s.pr = m['pr'] == true;
          s.rpe = _asI(m['rpe']);
          s.restSeconds = _asI(m['rest_seconds']);
          final d = m['completed_at'];
          s.doneAt = d is Timestamp ? d.toDate() : null;
          if (_asD(m['actual_weight']) != null)
            s.w.text = _numStr(_asD(m['actual_weight'])!);
          if (_asI(m['actual_reps']) != null)
            s.r.text = '${_asI(m['actual_reps'])}';
          final ad = _asI(m['actual_duration_sec']);
          if (e.timed && ad != null) s.r.text = _numStr(ad / e.durUnit);
        } else if (i < legacyDone && i < legacyReps.length) {
          s.done = true;
          s.r.text = '${_asI(legacyReps[i]) ?? ''}';
          final lw = i < legacyW.length ? _asD(legacyW[i]) : null;
          if (lw != null && lw > 0) s.w.text = _numStr(lw);
        }
        e.sets.add(s);
      }
      if (log != null) {
        e.logRef = _asRef(log['__ref']);
        e.note = (log['note'] ?? '').toString();
        e.noteSet = _asI(log['note_set']);
        e.pain = log['pain_flag'] == true;
        e.modified = log['modified'] == true;
        e.modifiedReason = (log['modified_reason'] ?? '').toString();
        e.replacedWith = (log['replaced_with'] ?? '').toString();
        e.replacedId = (log['replacement_catalog_id'] ?? '').toString();
        e.replacementInstructions =
            (log['replacement_instructions'] ?? '').toString();
        e.skipped = (log['skipped_reason'] ?? '').toString();
        e.videoRef = _asRef(log['video_submission']);
        e.videos = e.videoRef != null ? 1 : 0;
        e.painRef = _asRef(log['pain_report']);
        e.painReports = e.painRef != null ? 1 : 0;
      }
      _ex.add(e);
    }
    final start = widget.startIndex;
    if (start != null && start >= 0 && start < _ex.length) {
      _cur = start;
    } else {
      final first = _ex.indexWhere((e) => !e.complete && e.skipped.isEmpty);
      _cur = first < 0 ? 0 : first;
    }
  }

  Future<void> _init() async {
    Map<String, dynamic>? d;
    try {
      final snap = await _session.get().timeout(const Duration(seconds: 3));
      d = snap.data() as Map<String, dynamic>?;
    } catch (_) {}
    final now = DateTime.now();
    final st = (d?['status'] ?? '').toString();
    if (st == 'abandoned') d = null; // a discarded attempt starts fresh
    var resume = false;
    if (d != null) {
      _existingSession = true;
      final ft = d['first_started_at'] ?? d['started_at'];
      _hadFirst = d['first_started_at'] is Timestamp;
      if (ft is Timestamp) _started = ft.toDate();
      final a = _asI(d['active_seconds']);
      if (a != null) {
        _activeBase = a;
        final since = d['active_since'];
        final beat = d['updated_at'];
        // The app was closed without Save & Exit: credit the open interval only up to the last write we know about.
        if (since is Timestamp &&
            beat is Timestamp &&
            beat.toDate().isAfter(since.toDate())) {
          _activeBase += beat.toDate().difference(since.toDate()).inSeconds;
        }
      } else if ((_asI(d['sets_completed']) ?? 0) > 0) {
        _legacyTiming = true;
      }
      if (d['timing_legacy'] == true) _legacyTiming = true;
      _finished = st == 'completed' || st == 'partial';
      if (_finished) _finStatus = st;
      resume =
          !_finished && st == 'in_progress' && d['active_since'] is Timestamp;
      if (widget.startIndex == null) {
        final ce = _asI(d['current_exercise']);
        if (ce != null && ce >= 0 && ce < _ex.length) _cur = ce;
      }
      final left = _asI(d['rest_left_sec']);
      final rx = _asI(d['rest_exercise']);
      final rs = _asI(d['rest_set']);
      if (resume &&
          left != null &&
          left > 0 &&
          rx != null &&
          rs != null &&
          rx >= 0 &&
          rx < _ex.length &&
          rs >= 0 &&
          rs < _ex[rx].sets.length &&
          _ex[rx].sets[rs].done) {
        _lastEx = rx;
        _lastSet = rs;
        _cur = rx;
        _restTotal = _asI(d['rest_total_sec']) ?? math.max(left, 30);
        _restEnd = now.add(Duration(seconds: left));
        _restBegan =
            now.subtract(Duration(seconds: math.max(0, _restTotal - left)));
        _phase = _ex[rx].activeIndex < 0 ? _Phase.exerciseDone : _Phase.rest;
      }
    }
    if (!_finished && (widget.plan['status'] ?? '').toString() == 'completed') {
      _finished = true;
    }
    unawaited(_loadHistory());
    unawaited(_loadCatalog());
    if (resume) _begin();
    if (mounted) {
      setState(() => _loading = false);
      if (resume && _setsDone > 0)
        _snack('Welcome back. Your workout is still running.');
    }
  }

  Future<void> _loadHistory() async {
    try {
      final names = _ex.map((e) => e.lookup.toLowerCase()).toSet();
      final mine = _ex.map((e) => e.ref.id).toSet();
      final past = widget.logs.where((l) {
        final w = _asRef(l['workout_exercise']);
        return w != null &&
            !mine.contains(w.id) &&
            (_asI(l['completed_sets']) ?? 0) > 0 &&
            l['logged_at'] is Timestamp;
      }).toList()
        ..sort((a, b) => (b['logged_at'] as Timestamp)
            .compareTo(a['logged_at'] as Timestamp));
      final seen = <String>{};
      var fetches = 0;
      for (final l in past) {
        String name = (l['exercise_name'] ?? '').toString();
        if (name.isEmpty) {
          if (fetches >= 40) continue;
          fetches++;
          try {
            final snap =
                await (l['workout_exercise'] as DocumentReference).get();
            name =
                ((snap.data() as Map<String, dynamic>?)?['exercise_name'] ?? '')
                    .toString();
          } catch (_) {}
        }
        final key = name.toLowerCase();
        if (key.isEmpty || !names.contains(key)) continue;
        final sets = _pairs(l);
        final h = _hist.putIfAbsent(key, () => _Hist());
        for (final p in sets) {
          h.bestWeight = math.max(h.bestWeight, p[0]);
          h.bestReps = math.max(h.bestReps, p[1].round());
        }
        if (seen.add(key)) h.last = sets;
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  List<List<double>> _pairs(Map<String, dynamic> l) {
    final out = <List<double>>[];
    if (l['sets'] is List) {
      for (final m in (l['sets'] as List).whereType<Map>()) {
        if (m['completed'] == true)
          out.add([_asD(m['actual_weight']) ?? 0, _asD(m['actual_reps']) ?? 0]);
      }
    } else {
      final r = l['actual_reps'] is List ? l['actual_reps'] as List : const [];
      final w =
          l['actual_weights'] is List ? l['actual_weights'] as List : const [];
      for (int i = 0; i < r.length; i++) {
        out.add([i < w.length ? (_asD(w[i]) ?? 0) : 0, _asD(r[i]) ?? 0]);
      }
    }
    return out;
  }

  void _write(DocumentReference ref, Map<String, dynamic> data) {
    setState(() => _pending++);
    ref.set(data, SetOptions(merge: true)).then((_) {}).catchError((_) {
      _failedWrites++;
    }).whenComplete(() {
      if (mounted) setState(() => _pending = math.max(0, _pending - 1));
    });
  }

  Map<String, dynamic> _setMap(_Ex e, int i) {
    final s = e.sets[i];
    return {
      'set_number': i + 1,
      'prescribed_weight': s.prescribedWeight,
      'prescribed_reps': s.prescribedReps,
      'prescribed_unit': e.prescribedUnit,
      'actual_weight': e.bodyweight && s.weight == null ? null : s.weight,
      'actual_reps': e.timed ? null : s.reps,
      if (e.timed) 'actual_duration_sec': _durOf(e, s),
      if (e.timed) 'prescribed_duration_sec': e.targetSec,
      'unit': e.bodyweight && s.weight == null ? 'bodyweight' : e.unit,
      'completed': s.done,
      'skipped': s.skipped,
      'pr': s.pr,
      'rpe': s.rpe,
      'completed_at': s.doneAt == null ? null : Timestamp.fromDate(s.doneAt!),
      'rest_seconds': s.restSeconds,
      'rest_taken_seconds': s.restTaken,
      'extra': i >= e.assigned,
    };
  }

  Map<String, dynamic> _exMap(_Ex e) {
    final isNew = e.logRef == null;
    e.logRef ??= _db.collection('exercise_logs').doc('${_plan.id}_${e.ref.id}');
    if (isNew) _createdLogs.add(e.logRef!);
    final done = <int>[
      for (int i = 0; i < e.sets.length; i++)
        if (e.sets[i].done) i
    ];
    return {
      'workout_exercise': e.ref,
      'exercise_name': e.name,
      'client': _me,
      'coach': widget.coach,
      'workout': _plan,
      'session': _session,
      'completed_sets': done.length,
      'actual_reps': [
        for (final i in done) e.timed ? 0 : (e.sets[i].reps ?? 0)
      ],
      if (e.timed)
        'actual_durations_sec': [
          for (final i in done) _durOf(e, e.sets[i]) ?? 0
        ],
      'actual_weights': [for (final i in done) e.sets[i].weight ?? 0],
      'completed': e.complete,
      'logged_at': Timestamp.now(),
      'sets': [for (int i = 0; i < e.sets.length; i++) _setMap(e, i)],
      'weight_unit': e.unit,
      'note': e.note,
      'note_set': e.noteSet,
      'pain_flag': e.pain,
      'modified': e.modified,
      'modified_reason': e.modifiedReason,
      'replaced_with': e.replacedWith,
      'replacement_catalog_id': e.replacedId,
      'replacement_instructions': e.replacementInstructions,
      'performed_exercise_name': e.lookup,
      'skipped_reason': e.skipped,
      if (e.videoRef != null) 'video_submission': e.videoRef,
      if (e.painRef != null) 'pain_report': e.painRef,
    };
  }

  void _persistExercise(_Ex e) {
    if (widget.preview) return;
    final m = _exMap(e);
    _write(e.logRef!, m);
  }

  void _draft(_Ex e) {
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) _persistExercise(e);
    });
  }

  int get _setsAssigned => _ex.fold(0, (a, e) => a + e.assigned);
  int get _setsDone => _ex.fold(0, (a, e) => a + e.doneCount);
  int get _extraDone => _ex.fold(
      0, (a, e) => a + e.sets.skip(e.assigned).where((x) => x.done).length);
  int get _setsPrescribedDone => _setsDone - _extraDone;
  int get _exercisesDone => _ex.where((e) => e.complete).length;
  double get _volume {
    var v = 0.0;
    for (final e in _ex) {
      for (final s in e.sets) {
        if (s.done && !e.timed && !(e.bodyweight && s.weight == null))
          v += (s.weight ?? 0) * (s.reps ?? 0);
      }
    }
    return v;
  }

  double? get _avgRpe {
    final r = [
      for (final e in _ex)
        for (final s in e.sets)
          if (s.done && s.rpe != null) s.rpe!
    ];
    return r.isEmpty ? null : r.reduce((a, b) => a + b) / r.length;
  }

  int get _prs =>
      _ex.fold(0, (a, e) => a + e.sets.where((s) => s.done && s.pr).length);
  int get _videoCount => _ex.fold(0, (a, e) => a + e.videos);
  int get _noteCount =>
      _ex.where((e) => e.note.trim().isNotEmpty).length +
      (_overall.text.trim().isNotEmpty ? 1 : 0);
  int get _painCount => _ex.fold(0, (a, e) => a + e.painReports);
  int get _skippedCount => _ex.where((e) => e.skipped.isNotEmpty).length;
  int get _skippedSets =>
      _ex.fold(0, (a, e) => a + e.sets.where((s) => s.skipped).length);
  int get _modifiedCount => _ex.where((e) => e.modified).length;
  int get _elapsed =>
      _activeBase +
      (_activeSince == null
          ? 0
          : DateTime.now().difference(_activeSince!).inSeconds);
  int? get _restLeftNow {
    if (_restEnd != null)
      return math.max(0, _restEnd!.difference(DateTime.now()).inSeconds);
    return _restLeftSaved;
  }

  Map<String, dynamic> _sessionMap(String status, {bool finished = false}) {
    final now = DateTime.now();
    final rl = _restLeftNow;
    final active = _elapsed;
    final span = now.difference(_started).inSeconds;
    return {
      'status': status,
      'exercises_total': _ex.length,
      'exercises_completed': _exercisesDone,
      'sets_assigned': _setsAssigned,
      'sets_completed': _setsPrescribedDone,
      'extra_sets': _extraDone,
      'skipped_sets': _skippedSets,
      'volume': _volume,
      'weight_unit': _unit,
      'avg_rpe': _avgRpe,
      'pr_count': _prs,
      'videos_uploaded': _videoCount,
      'notes_added': _noteCount,
      'pain_report_count': _painCount,
      'skipped_exercises': _skippedCount,
      'modified_exercises': _modifiedCount,
      'first_started_at': Timestamp.fromDate(_started),
      'active_seconds': active,
      'active_since':
          _activeSince == null ? null : Timestamp.fromDate(_activeSince!),
      'timing_legacy': _legacyTiming,
      'duration_sec': _legacyTiming ? null : active,
      'current_exercise': _cur,
      'rest_left_sec': (rl != null && rl > 0) ? rl : null,
      'rest_total_sec': (rl != null && rl > 0) ? _restTotal : null,
      'rest_exercise': (rl != null && rl > 0) ? _lastEx : null,
      'rest_set': (rl != null && rl > 0) ? _lastSet : null,
      'note': _overall.text.trim(),
      'updated_at': Timestamp.fromDate(now),
      if (finished) 'completed_at': Timestamp.fromDate(now),
      if (finished) 'ended_at': Timestamp.fromDate(now),
      if (finished) 'total_span_sec': span,
      if (finished && !_legacyTiming) 'paused_sec': math.max(0, span - active),
    };
  }

  void _persistSession(String status, {bool finished = false}) {
    if (widget.preview) return;
    // A finished workout stays finished when the client corrects a set afterwards.
    if (_finished && !finished && status == 'in_progress') status = _finStatus;
    _write(_session, _sessionMap(status, finished: finished));
  }

  // ----- clock control: every transition is guarded so retries / double taps cannot double-count -----
  void _closeInterval() {
    final since = _activeSince;
    if (since != null) {
      _activeBase += DateTime.now().difference(since).inSeconds;
      _activeSince = null;
    }
  }

  void _pauseClocks() {
    _closeInterval();
    if (_restEnd != null) {
      _restLeftSaved =
          math.max(0, _restEnd!.difference(DateTime.now()).inSeconds);
      _restEnd = null;
      _restPausedAt = DateTime.now();
    }
    _paused = true;
  }

  void _resumeClocks() {
    final now = DateTime.now();
    _activeSince ??= now;
    if (_restLeftSaved != null) {
      _restEnd = now.add(Duration(seconds: _restLeftSaved!));
      if (_restPausedAt != null)
        _restPausedMs += now.difference(_restPausedAt!).inMilliseconds;
      _restPausedAt = null;
      _restLeftSaved = null;
    }
    _lastBeat = now;
    _paused = false;
  }

  void _measureRest() {
    final b = _restBegan;
    _restBegan = null;
    if (b == null || _lastEx < 0 || _lastSet < 0 || _lastEx >= _ex.length) {
      _restPausedMs = 0;
      _restPausedAt = null;
      return;
    }
    final now = DateTime.now();
    var ms = now.difference(b).inMilliseconds - _restPausedMs;
    if (_restPausedAt != null)
      ms -= now.difference(_restPausedAt!).inMilliseconds;
    _restPausedMs = 0;
    _restPausedAt = null;
    final e = _ex[_lastEx];
    if (_lastSet < e.sets.length) {
      e.sets[_lastSet].restTaken = (ms / 1000).round().clamp(0, 3600);
      _persistExercise(e);
    }
  }

  void _restExpired() {
    _restEnd = null;
    HapticFeedback.mediumImpact();
    _flash = true;
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _flash = false);
    });
    if (_phase == _Phase.rest) {
      setState(() => _restReady = true);
    } else {
      _measureRest();
      setState(() {});
    }
  }

  void _snack(String m) {
    _toastTimer?.cancel();
    setState(() => _toast = m);
    _toastTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  void _logSet() {
    final e = _ex[_cur];
    final i = e.activeIndex;
    if (i >= 0) _logSetAt(e, i);
  }

  int? _durOf(_Ex e, _SetRow s) {
    final v = double.tryParse(s.r.text.trim().replaceAll(',', '.'));
    return v == null ? null : (v * e.durUnit).round();
  }

  /// Logs any set (sets can be checked off in any order). Logging the first set starts the session.
  void _logSetAt(_Ex e, int i) {
    if (widget.preview) return;
    final s = e.sets[i];
    if (e.timed) {
      final d = _durOf(e, s);
      if (d == null || d <= 0) return _snack('Enter the time');
    } else {
      if (s.reps == null || s.reps! <= 0) return _snack('Enter your reps');
      if (!e.bodyweight && (s.weight == null || s.weight! < 0))
        return _snack('Enter the weight');
    }
    _begin();
    final xi = _ex.indexOf(e);
    if (xi >= 0) _cur = xi;
    _draftTimer?.cancel();
    s.done = true;
    s.skipped = false;
    s.doneAt = DateTime.now();
    s.restSeconds = e.rest;
    final h = _hist[e.lookup.toLowerCase()];
    if (h != null && !e.timed) {
      if (e.bodyweight && s.weight == null) {
        s.pr = h.bestReps > 0 && s.reps! > h.bestReps;
      } else {
        s.pr = h.bestWeight > 0 && (s.weight ?? 0) > h.bestWeight;
      }
    }
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    _persistExercise(e);
    _persistSession('in_progress');
    _measureRest();
    _lastEx = _cur;
    _lastSet = i;
    _restTotal = e.rest;
    _restReady = false;
    _restBegan = DateTime.now();
    _restEnd = DateTime.now().add(Duration(seconds: e.rest));
    setState(
        () => _phase = e.activeIndex < 0 ? _Phase.exerciseDone : _Phase.rest);
  }

  void _endRest() {
    _measureRest();
    _restEnd = null;
    _restReady = false;
    if (_phase == _Phase.rest) setState(() => _phase = _Phase.logging);
    if (_phase == _Phase.exerciseDone) setState(() {});
  }

  void _reopenSet(_Ex e, int i) {
    final s = e.sets[i];
    if (!s.done && !s.skipped) return;
    _measureRest();
    setState(() {
      s.done = false;
      s.skipped = false;
      s.pr = false;
      _phase = _Phase.logging;
      _restEnd = null;
      _restReady = false;
    });
    _persistExercise(e);
    _persistSession('in_progress');
  }

  void _skipSet(_Ex e, int i) {
    final s = e.sets[i];
    if (s.done) return;
    setState(() {
      s.skipped = true;
      _phase = e.activeIndex < 0 && e.doneCount > 0
          ? _Phase.exerciseDone
          : _Phase.logging;
    });
    _persistExercise(e);
    _persistSession('in_progress');
  }

  Future<void> _setMenu(_Ex e, int i) async {
    final s = e.sets[i];
    final v = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Set ${i + 1}',
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w700, color: _kInk)),
            const SizedBox(height: 6),
            if (s.done || s.skipped)
              _menuRow(c, Icons.undo,
                  s.skipped ? 'Undo skip' : 'Mark as not done', 'reopen'),
            if (!s.done && !s.skipped)
              _menuRow(c, Icons.skip_next_outlined, 'Skip this set', 'skip'),
            if (!s.done && e.sets.length > 1)
              _menuRow(c, Icons.delete_outline, 'Remove this set', 'remove'),
          ]),
      maxHeight: 0.5,
    );
    if (v == 'reopen') _reopenSet(e, i);
    if (v == 'skip') _skipSet(e, i);
    if (v == 'remove') _removeSet(e, i);
  }

  void _addSet(_Ex e) {
    final last = e.sets.isNotEmpty ? e.sets.last : null;
    setState(() => e.sets.add(_SetRow(
        prescribedWeight: last?.prescribedWeight,
        prescribedReps: last?.prescribedReps,
        weight: last?.w.text ?? '',
        reps: last?.r.text ?? '')));
    if (_phase == _Phase.exerciseDone) setState(() => _phase = _Phase.logging);
    _persistExercise(e);
  }

  void _removeSet(_Ex e, int i) {
    if (e.sets.length <= 1 || e.sets[i].done) return;
    setState(() => e.sets.removeAt(i).dispose());
    _persistExercise(e);
  }

  void _goTo(int i) {
    _measureRest();
    setState(() {
      _cur = i;
      _phase = _ex[i].activeIndex < 0 && _ex[i].complete
          ? _Phase.exerciseDone
          : _Phase.logging;
      _restEnd = null;
      _restReady = false;
    });
  }

  int _nextOpen() {
    final next =
        _ex.indexWhere((e) => !e.complete && e.skipped.isEmpty, _cur + 1);
    return next >= 0
        ? next
        : _ex.indexWhere((e) => !e.complete && e.skipped.isEmpty);
  }

  void _toSummary() {
    _measureRest();
    _closeInterval(); // the completion screen shows the final time; going back resumes it
    _persistSession('in_progress');
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _phase = _Phase.summary;
      _restEnd = null;
      _restReady = false;
    });
  }

  Future<void> _finishTapped() async {
    final open =
        _ex.where((e) => e.skipped.isEmpty && e.remaining > 0).toList();
    if (open.isEmpty) return _toSummary();
    final sets = open.fold<int>(0, (a, e) => a + e.remaining);
    final choice = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Finish early?', style: _serif(28)),
            const SizedBox(height: 8),
            Text(
                '$sets ${sets == 1 ? 'set is' : 'sets are'} still open across ${open.length} ${open.length == 1 ? 'exercise' : 'exercises'}. Your coach will see this as a partial workout, with only what you logged.',
                style: const TextStyle(
                    fontSize: 15.5, height: 1.45, color: _kGray)),
            const SizedBox(height: 20),
            _Btn('Keep going', () => Navigator.pop(c, 'continue'),
                kind: _BtnKind.orange, height: 54, radius: 27),
            const SizedBox(height: 4),
            _plainAction('Finish as partial', () => Navigator.pop(c, 'partial'),
                color: _kInk),
          ]),
      maxHeight: 0.6,
    );
    if (choice == 'partial') {
      _partial = true;
      _toSummary();
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    // V3-EXIT: close the active interval, store the final end timestamp, finalise once (the session doc id is deterministic).
    _closeInterval();
    _restEnd = null;
    final all = !_partial &&
        _ex.isNotEmpty &&
        _ex.every((e) => e.complete || e.skipped.isNotEmpty);
    _persistSession(all ? 'completed' : 'partial', finished: true);
    _write(_plan, {
      'status': all ? 'completed' : 'in_progress',
      if (all) 'completed_at': Timestamp.now()
    });
    HapticFeedback.mediumImpact();
    if (mounted) _leave({'result': all ? 'completed' : 'partial'});
  }

  /// Awaited write used by Save & Exit: reports whether it reached the server, only reached the device queue, or failed.
  Future<String> _commit(String status) async {
    _draftTimer?.cancel();
    final futs = <Future<void>>[];
    for (final e in _ex) {
      if (e.doneCount > 0 ||
          e.logRef != null ||
          e.skipped.isNotEmpty ||
          e.note.trim().isNotEmpty) {
        final m = _exMap(e);
        futs.add(e.logRef!.set(m, SetOptions(merge: true)));
      }
    }
    futs.add(_session.set(_sessionMap(status), SetOptions(merge: true)));
    if (_setsDone > 0)
      futs.add(_plan.set({'status': 'in_progress'}, SetOptions(merge: true)));
    try {
      await Future.wait(futs).timeout(const Duration(seconds: 6));
      return 'synced';
    } on TimeoutException {
      return 'local';
    } catch (_) {
      return 'error';
    }
  }

  Future<void> _saveAndExit() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    final wasPaused = _paused;
    setState(_pauseClocks);
    final res = await _commit('saved');
    if (!mounted) return;
    if (res == 'error') {
      setState(() {
        if (!wasPaused) _resumeClocks();
        _leaving = false;
      });
      _envBanner(context, 'error', 'Couldn\u2019t save your workout',
          message:
              'Your sets are still here. Check your connection and try again.',
          actionLabel: 'Retry',
          onAction: _saveAndExit);
      return;
    }
    _leave({'result': res == 'synced' ? 'saved' : 'saved_local'});
  }

  Widget _exitSheet(BuildContext c) {
    final issue = _failedWrites > 0;
    final saving = _pending > 0;
    final body = issue
        ? 'Some changes may not be saved yet. Save & Exit will try again.'
        : (saving
            ? 'Saving your latest sets\u2026 Save & Exit makes sure they are stored.'
            : 'Your logged sets are saved. Save & Exit stops the timer so you can pick up later.');
    return SingleChildScrollView(
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Leave this workout?', style: _serif(28)),
            const SizedBox(height: 8),
            Text(body,
                style:
                    const TextStyle(fontSize: 16, height: 1.4, color: _kGray)),
            const SizedBox(height: 12),
            Text(
                '$_setsPrescribedDone of $_setsAssigned sets  $_kDot  ${_mmss(_elapsed)} active',
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600, color: _kInk)),
            const SizedBox(height: 20),
            _Btn('Continue Workout', () => Navigator.pop(c, 'continue'),
                kind: _BtnKind.orange, height: 54),
            const SizedBox(height: 10),
            _Btn('Save & Exit', () => Navigator.pop(c, 'save'),
                kind: _BtnKind.outline, height: 54),
            _plainAction('Discard Workout', () => Navigator.pop(c, 'discard'),
                color: const Color(0xFFD32F2F)),
          ]),
    );
  }

  Future<void> _discardFlow() async {
    final sets = _setsDone;
    final sure = await _showEnvSheet<bool>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Discard this workout?',
                textAlign: TextAlign.center, style: _serif(26)),
            const SizedBox(height: 8),
            Text(
                sets == 0
                    ? 'Nothing has been logged yet.'
                    : 'The $sets ${sets == 1 ? 'set' : 'sets'} you logged in this session will be deleted. This can\u2019t be undone.',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 16, height: 1.35, color: _kGray)),
            const SizedBox(height: 18),
            _Btn('Keep Workout', () => Navigator.pop(c, false), height: 56),
            const SizedBox(height: 10),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.pop(c, true),
              child: Container(
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFD32F2F))),
                  child: const Text('Discard Workout',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFD32F2F)))),
            ),
          ]),
      maxHeight: 0.6,
    );
    if (sure != true || !mounted) return;
    _draftTimer?.cancel();
    _closeInterval();
    _restEnd = null;
    for (final r in _createdLogs) {
      r.delete().catchError((_) {});
    }
    _write(_session, {
      'status': 'abandoned',
      'active_seconds': _activeBase,
      'active_since': null,
      'updated_at': Timestamp.now()
    });
    if (mounted) _leave({'result': 'discarded'});
  }

  Future<void> _exitTapped() async {
    if (_leaving) return;
    if (_phase == _Phase.summary) {
      setState(() => _phase = _Phase.logging);
      _begin();
      return;
    }
    if (!_running) {
      _leave();
      return;
    }
    if (_setsDone == 0 && _freshStart) {
      _closeInterval();
      _write(_session, {
        'status': 'abandoned',
        'active_seconds': _activeBase,
        'active_since': null,
        'updated_at': Timestamp.now()
      });
      if (mounted) _leave();
      return;
    }
    final choice =
        await _showEnvSheet<String>(context, _exitSheet, maxHeight: 0.85);
    if (!mounted) return;
    if (choice == 'save') {
      await _saveAndExit();
    } else if (choice == 'discard') {
      await _discardFlow();
    }
  }

  Future<void> _showText(String title, String body) => _showEnvSheet(
        context,
        (c) => SingleChildScrollView(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w700, color: _kInk)),
            const SizedBox(height: 10),
            Text(body,
                style:
                    const TextStyle(fontSize: 16, height: 1.45, color: _kInk)),
            const SizedBox(height: 18),
            _Btn('Got it', () => Navigator.pop(c)),
          ]),
        ),
      );
  Widget _avatar(double size) {
    final n = widget.coachName.trim();
    final initial = n.isEmpty ? 'C' : n[0].toUpperCase();
    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: _kSubtle,
        alignment: Alignment.center,
        child: widget.coachPhoto.isNotEmpty
            ? Image.network(widget.coachPhoto,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Text(initial,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: _kInk)))
            : Text(initial,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, color: _kInk)),
      ),
    );
  }

  Future<void> _openNote(_Ex e) async {
    final ctl = TextEditingController(text: e.note);
    final saved = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Note for ${e.title}',
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w700, color: _kInk)),
            if (e.activeIndex >= 0)
              Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text('Attached to Set ${e.activeIndex + 1}',
                      style: const TextStyle(fontSize: 13, color: _kGray))),
            const SizedBox(height: 12),
            TextField(
              controller: ctl,
              autofocus: true,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                  hintText: 'How did it feel? Anything your coach should know?',
                  filled: true,
                  fillColor: _kSubtle,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none)),
            ),
            const SizedBox(height: 14),
            _Btn('Save note', () => Navigator.pop(c, ctl.text.trim())),
          ]),
    );
    ctl.dispose();
    if (saved == null) return;
    setState(() {
      e.note = saved;
      e.noteSet = saved.isEmpty || e.activeIndex < 0 ? null : e.activeIndex + 1;
    });
    _persistExercise(e);
    _persistSession('in_progress');
  }

  Future<void> _openPain(_Ex e) async {
    final res = await _showEnvSheet<Map<String, dynamic>>(
        context, (c) => _PainForm(exerciseName: e.title));
    if (res == null) return;
    final ref = _db.collection('exercise_pain_reports').doc();
    _write(ref, {
      'client': _me,
      'coach': widget.coach,
      'workout': _plan,
      'session': _session,
      'exercise': e.ref,
      'exercise_name': e.name,
      'set_number': e.activeIndex >= 0 ? e.activeIndex + 1 : null,
      'body_area': res['area'],
      'severity': res['severity'],
      'description': res['text'],
      'outcome': res['outcome'],
      'stopped': res['stopped'] == true,
      'modified': res['modified'] == true,
      'created_at': Timestamp.now(),
    });
    setState(() {
      e.pain = true;
      e.painRef = ref;
      e.painReports++;
      if (res['modified'] == true || res['stopped'] == true) {
        e.modified = true;
        e.modifiedReason = res['stopped'] == true
            ? 'stopped (pain / discomfort)'
            : 'modified (pain / discomfort)';
      }
    });
    _persistExercise(e);
    _persistSession('in_progress');
    _snack('Sent to your coach');
  }

  /// Upload Form: the upload keeps going if the client closes the sheet and keeps training.
  Future<void> _openVideo(_Ex e) async {
    if (widget.preview) return;
    final i = e.activeIndex < 0 ? e.sets.length : e.activeIndex + 1;
    await _showEnvSheet<DocumentReference>(
      context,
      (c) => _VideoUploader(
          plan: widget.plan,
          exercises: [e.row],
          exIndex: 0,
          setNumber: i,
          session: _session,
          coach: widget.coach,
          onStart: () {
            if (mounted) setState(() => _uploading.add(e.ref.id));
          },
          onUploaded: (ref) {
            if (!mounted) return;
            setState(() {
              _uploading.remove(e.ref.id);
              e.videoRef = ref;
              e.videos++;
            });
            _persistExercise(e);
            _persistSession('in_progress');
            _snack('Form video sent to your coach');
          },
          onFailed: () {
            if (!mounted) return;
            final was = _uploading.remove(e.ref.id);
            setState(() {});
            if (was) _snack('The form video didn\u2019t upload. Try again.');
          }),
    );
  }

  Future<void> _replaceExercise(_Ex e) async {
    final pick = await _showEnvSheet<Map<String, dynamic>>(
        context, (c) => _ReplacePicker(original: e.title),
        maxHeight: 0.92);
    if (pick == null) return;
    final nm = (pick['name'] ?? '').toString();
    if (nm.isEmpty) return;
    final eq = (pick['equipment'] ?? '').toString().toLowerCase();
    setState(() {
      e.replacedWith = nm;
      e.replacedId = (pick['id'] ?? '').toString();
      e.replacementInstructions = (pick['instructions'] ?? '').toString();
      e.modified = true;
      e.modifiedReason = 'replaced ${e.name} with $nm';
      e.bodyweight = eq.contains('body');
      for (final s in e.sets) {
        if (!s.done) s.w.text = '';
      }
    });
    _hist.clear();
    unawaited(_loadHistory());
    _persistExercise(e);
    _persistSession('in_progress');
    _snack('Replaced with $nm');
  }

  Future<void> _overflow(_Ex e) async {
    final v = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _menuRow(
                c,
                Icons.edit_note,
                e.note.trim().isEmpty
                    ? 'Add a note for your coach'
                    : 'Edit your note',
                'note'),
            _menuRow(
                c, Icons.healing_outlined, 'Report pain or discomfort', 'pain'),
            _menuRow(c, Icons.swap_horiz, 'Replace exercise', 'replace'),
            _menuRow(c, Icons.skip_next_outlined, 'Skip exercise', 'skip'),
            if (e.bodyweight && !e.timed)
              _menuRow(c, Icons.fitness_center, 'Add weight', 'weight'),
          ]),
      maxHeight: 0.6,
    );
    if (v == null) return;
    if (v == 'replace') {
      await _replaceExercise(e);
    } else if (v == 'note') {
      await _openNote(e);
    } else if (v == 'pain') {
      await _openPain(e);
    } else if (v == 'skip') {
      final reason = await _showEnvSheet<String>(
        context,
        (c) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Why are you skipping?', style: _serif(24)),
              const SizedBox(height: 10),
              for (final r in const [
                'No equipment',
                'Pain or discomfort',
                'Short on time',
                'Too tired',
                'Other'
              ])
                _menuRow(c, Icons.chevron_right, r, r),
            ]),
        maxHeight: 0.7,
      );
      if (reason == null) return;
      setState(() {
        e.skipped = reason;
        e.modified = true;
        e.modifiedReason = 'skipped: $reason';
      });
      _begin();
      _persistExercise(e);
      _persistSession('in_progress');
      _toPlan();
    } else if (v == 'weight') {
      setState(() => e.bodyweight = false);
    }
  }

  Widget _menuRow(BuildContext c, IconData icon, String label, String value) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.pop(c, value),
        child: Container(
          height: 54,
          alignment: Alignment.centerLeft,
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: _kLine))),
          child: Row(children: [
            Icon(icon, size: 22, color: _kInk),
            const SizedBox(width: 12),
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: _kInk)))
          ]),
        ),
      );
  final Set<String> _vidFail = {};
  Future<void> _playVideo(_Ex e, String url) async {
    var ok = false;
    try {
      ok =
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      if (ok) {
        _vidFail.remove(e.ref.id);
      } else {
        _vidFail.add(e.ref.id);
      }
    });
    if (!ok)
      _envBanner(context, 'warning', 'Video unavailable',
          message:
              'The demo video couldn\u2019t be opened. The written instructions are still available.',
          actionLabel: 'Retry',
          onAction: () => _playVideo(e, url));
  }

  // ================= Training v3 (2026-12-09) =================
  // Full-screen flow: Workout Plan (this route) -> Exercise (pushed route) -> Completion.
  // The exercise route rebuilds from this state through [_rev], so set logging, rest and
  // completion marks stay in one place and the plan keeps its scroll position underneath.
  final _Rev _rev = _Rev();
  final ValueNotifier<int> _clock = ValueNotifier<int>(0);
  final ScrollController _planScroll = ScrollController();
  int _exTab = 0;
  bool _finished = false;
  String _finStatus = 'completed';
  bool _hadFirst = false;
  bool _freshStart = false;
  final Set<String> _uploading = {};
  final Map<String, _CatEx> _cat = {};
  final Map<String, int> _srcIdx = {};
  final Map<String, String> _instr = {};
  final Set<String> _instrLoading = {};
  // Timed-set countdown (planks, stretches, cardio).
  int _runEx = -1, _runSet = -1;
  DateTime? _runEnd;

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _rev.bump();
  }

  bool get _running => _activeSince != null;
  bool get _allDone =>
      _ex.isNotEmpty && _ex.every((e) => e.complete || e.skipped.isNotEmpty);
  bool get _hasProgress => _running || _setsDone > 0 || _activeBase > 0;

  /// Starts (or resumes) the session clock. Opening the plan never does this on its own:
  /// only Start / Continue Workout or logging a set.
  void _begin() {
    if (_activeSince != null || widget.preview || _finished) return;
    final now = DateTime.now();
    if (!_existingSession) {
      _started = now;
      _freshStart = true;
    }
    _activeSince = now;
    _lastBeat = now;
    _paused = false;
    _write(_session, {
      'client': _me,
      'coach': widget.coach,
      'workout': _plan,
      'workout_name': (widget.plan['workout_name'] ?? 'Workout').toString(),
      'status': 'in_progress',
      'weight_unit': _unit,
      if (!_existingSession) 'started_at': Timestamp.fromDate(_started),
      if (!_hadFirst) 'first_started_at': Timestamp.fromDate(_started),
      'active_seconds': _activeBase,
      'active_since': Timestamp.fromDate(now),
      'timing_legacy': _legacyTiming,
      'updated_at': Timestamp.now(),
    });
    _existingSession = true;
    _hadFirst = true;
    _clock.value = now.millisecondsSinceEpoch ~/ 1000;
  }

  Future<void> _loadCatalog() async {
    try {
      final lib = await _Catalog.load();
      for (final x in lib) {
        _cat[x.id] = x;
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  /// Pops back to this plan route (closing an open exercise screen), then leaves the workout.
  void _leave([Object? result]) {
    final nav = Navigator.of(context);
    nav.popUntil((r) => r.settings.name == _kPlanRoute || r.isFirst);
    if (nav.canPop()) nav.pop(result);
  }

  void _toPlan() {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context)
        .popUntil((r) => r.settings.name == _kPlanRoute || r.isFirst);
    if (mounted) setState(() {});
  }

  Future<void> _openExercise(int i) async {
    if (i < 0 || i >= _ex.length) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _goTo(i);
    _exTab = 0;
    // Warm the next exercise's photo so the following screen opens instantly.
    final n = _ex.indexWhere((x) => !x.complete && x.skipped.isEmpty, i + 1);
    if (n >= 0 && _ex[n].thumb.isNotEmpty) {
      precacheImage(NetworkImage(_ex[n].thumb), context).catchError((_) {});
    }
    await Navigator.of(context).push(CupertinoPageRoute(
        builder: (_) => DefaultTextStyle.merge(
            style: const TextStyle(fontFamily: 'Geist'),
            child: ListenableBuilder(
                listenable: _rev, builder: (_, __) => _exerciseScreen(i)))));
    if (mounted) setState(() {});
  }

  void _primaryTapped() {
    if (_allDone) {
      _finishTapped();
      return;
    }
    _begin();
    final first = _ex.indexWhere((e) => !e.complete && e.skipped.isEmpty);
    _openExercise(first < 0 ? 0 : first);
  }

  String get _primaryLabel => _allDone
      ? 'Finish Workout'
      : (_hasProgress ? 'Continue Workout' : 'Start Workout');

  // ---------- exercise facts ----------
  String _muscleOf(_Ex e) {
    final mg = e.row['muscle_groups'];
    if (mg is List && mg.isNotEmpty) {
      return _muscle(mg.first.toString().trim().toLowerCase());
    }
    final m = (e.row['muscle_group'] ?? e.row['primary_muscle'] ?? '')
        .toString()
        .trim();
    if (m.isNotEmpty) return _muscle(m.toLowerCase());
    final c = _cat[e.replacedId.isNotEmpty
        ? e.replacedId
        : (e.row['catalog_id'] ?? '').toString()];
    if (c != null && c.primary.isNotEmpty) return _muscle(c.primary.first);
    return '';
  }

  String _durLabel(int s) {
    if (s >= 60 && s % 60 == 0) return '${s ~/ 60} min';
    if (s > 90) return '${_mmss(s)} min';
    return '$s sec';
  }

  String _metaOf(_Ex e) {
    final n = e.assigned;
    final parts = <String>['$n ${n == 1 ? 'set' : 'sets'}'];
    if (e.timed) {
      parts.add(_durLabel(e.targetSec!));
    } else {
      final r = (e.row['target_reps'] ?? '').toString().trim();
      if (r.isNotEmpty) {
        parts.add(RegExp(r'^\d+(\s*[-–]\s*\d+)?$').hasMatch(r)
            ? '$r ${r == '1' ? 'rep' : 'reps'}'
            : r);
      }
      final tw = _asD(e.row['target_weight']) ?? 0;
      if (!e.bodyweight && tw > 0) {
        final u = e.prescribedUnit == 'kg' || e.prescribedUnit == 'lb'
            ? e.prescribedUnit
            : e.unit;
        parts.add('${_numStr(tw)} ${u == 'kg' ? 'kg' : 'lbs'}');
      }
    }
    return parts.join(' $_kDot ');
  }

  static final RegExp _warmRe = RegExp(
      r'warm.?up|jumping jack|dynamic|mobility|activation|high knee|arm circle|leg swing|jog',
      caseSensitive: false);
  static final RegExp _coolRe = RegExp(
      r'stretch|cool.?down|foam roll|child.?s pose|breathing',
      caseSensitive: false);

  /// 0 = Warm Up, 1 = Workout, 2 = Cool Down. An explicit `section` on the exercise wins;
  /// otherwise only a leading run of warm-up moves and a trailing run of stretches are split
  /// off, so the coach's order is never changed.
  List<int> _sections() {
    final n = _ex.length;
    final out = List<int>.filled(n, 1);
    String tag(_Ex e) =>
        (e.row['section'] ?? e.row['block'] ?? e.row['phase'] ?? '')
            .toString()
            .toLowerCase();
    if (_ex.any((e) => tag(e).isNotEmpty)) {
      for (var i = 0; i < n; i++) {
        final s = tag(_ex[i]);
        out[i] = s.contains('warm') ? 0 : (s.contains('cool') ? 2 : 1);
      }
      return out;
    }
    var a = 0;
    while (a < n && _warmRe.hasMatch(_ex[a].title)) {
      a++;
    }
    var b = n;
    while (b > a && _coolRe.hasMatch(_ex[b - 1].title)) {
      b--;
    }
    if (b <= a) return out;
    for (var i = 0; i < a; i++) {
      out[i] = 0;
    }
    for (var i = b; i < n; i++) {
      out[i] = 2;
    }
    return out;
  }

  String _longDate(DateTime d) {
    const wd = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    const mo = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${wd[d.weekday - 1]}, ${mo[d.month - 1]} ${d.day}';
  }

  String _initials(String s) {
    final w = s
        .split(RegExp(r'\s+'))
        .where((x) => x.isNotEmpty && RegExp(r'[A-Za-z]').hasMatch(x[0]))
        .toList();
    if (w.isEmpty) return '';
    return (w.length == 1 ? w[0][0] : '${w[0][0]}${w[1][0]}').toUpperCase();
  }

  String? _formStatus(_Ex e) {
    if (_uploading.contains(e.ref.id)) return 'Uploading form video…';
    final r = e.videoRef;
    if (r == null) return null;
    final sub = _subFor(r);
    switch ((sub?['review_status'] ?? '').toString()) {
      case 'reviewed':
        return 'Feedback available';
      case 'rerecord':
        return 'Your coach asked for a new video';
      default:
        return 'Form video sent · Awaiting feedback';
    }
  }

  Map<String, dynamic>? _subFor(DocumentReference r) {
    for (final s in widget.subs) {
      final x = s['__ref'];
      if (x is DocumentReference && x.id == r.id) return s;
    }
    return null;
  }

  // ---------- build ----------
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_running && _phase != _Phase.summary && !_leaving,
      onPopInvoked: (didPop) {
        if (!didPop) _exitTapped();
      },
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: 'Geist'),
        child: Scaffold(
          backgroundColor: Colors.white,
          body: _phase == _Phase.summary ? _completionView() : _planView(),
        ),
      ),
    );
  }

  Widget _circleBtn(IconData icon, String label, VoidCallback onTap,
          {bool shadow = false}) =>
      Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border:
                  shadow ? null : Border.all(color: const Color(0xFFE6E6E9)),
              boxShadow: shadow
                  ? const [
                      BoxShadow(
                          color: Color(0x2E000000),
                          blurRadius: 10,
                          offset: Offset(0, 2))
                    ]
                  : null,
            ),
            child: Icon(icon, size: 22, color: _kInk),
          ),
        ),
      );

  Widget _toastPill() => _toast == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                  color: _kInk, borderRadius: BorderRadius.circular(20)),
              child: Text(_toast!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
            ),
          ),
        );

  Widget _timerLabel({double size = 22}) => Semantics(
        label: 'Workout time',
        child: ValueListenableBuilder<int>(
          valueListenable: _clock,
          builder: (_, __, ___) =>
              Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.timer_outlined, size: size + 2, color: _kOrange),
            const SizedBox(width: 6),
            Text(_legacyTiming ? '—' : _mmss(_elapsed),
                style: TextStyle(
                    fontSize: size,
                    fontWeight: FontWeight.w700,
                    color: _kOrange,
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ]),
        ),
      );

  Widget _planView() {
    final mq = MediaQuery.of(context);
    final title = (widget.plan['workout_name'] ?? 'Workout').toString();
    final sd = widget.plan['scheduled_date'];
    final date = sd is Timestamp ? sd.toDate().toLocal() : null;
    final notes = (widget.plan['notes'] ?? '').toString().trim();
    final showBtn =
        !_loading && !widget.preview && !_finished && _ex.isNotEmpty;
    final rows = <Widget>[];
    if (_loading) {
      for (var i = 0; i < 4; i++) {
        rows.add(Padding(
          padding: EdgeInsets.only(top: i == 0 ? 26 : 12, bottom: 4),
          child: Row(children: [
            Container(
                width: 100,
                height: 76,
                decoration: BoxDecoration(
                    color: const Color(0xFFF1F1F3),
                    borderRadius: BorderRadius.circular(12))),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                        width: 160, height: 16, color: const Color(0xFFF1F1F3)),
                    const SizedBox(height: 8),
                    Container(
                        width: 70, height: 13, color: const Color(0xFFF4F4F5)),
                    const SizedBox(height: 8),
                    Container(
                        width: 110, height: 13, color: const Color(0xFFF4F4F5)),
                  ]),
            ),
          ]),
        ));
      }
    } else if (_ex.isEmpty) {
      rows.add(const Padding(
          padding: EdgeInsets.only(top: 40),
          child: Text('No exercises in this workout yet.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: _kGray))));
    } else {
      final secs = _sections();
      int? last;
      for (var i = 0; i < _ex.length; i++) {
        if (secs[i] != last) {
          rows.add(Padding(
            padding: EdgeInsets.only(top: i == 0 ? 24 : 22, bottom: 2),
            child: Semantics(
              header: true,
              child: Text(const ['Warm Up', 'Workout', 'Cool Down'][secs[i]],
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w700, color: _kInk)),
            ),
          ));
          last = secs[i];
        }
        final lastInSec = i == _ex.length - 1 || secs[i + 1] != secs[i];
        rows.add(_planRow(i, divider: !lastInSec));
      }
    }
    final early = !_loading &&
        !_finished &&
        !widget.preview &&
        !_allDone &&
        _setsDone > 0;
    return Stack(children: [
      ListView(
        controller: _planScroll,
        padding: EdgeInsets.fromLTRB(20, mq.padding.top + 8, 20,
            (showBtn ? 116 : 36) + mq.padding.bottom),
        children: [
          Align(
              alignment: Alignment.centerLeft,
              child: _circleBtn(
                  Icons.chevron_left, 'Back to Training', () => _exitTapped())),
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: Semantics(
                    header: true,
                    child: Text(title, style: _serif(34, height: 1.08)))),
            if (_running || _activeBase > 0)
              Padding(
                  padding: const EdgeInsets.only(left: 12, top: 8),
                  child: _timerLabel()),
          ]),
          if (date != null)
            Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(_longDate(date),
                    style: const TextStyle(fontSize: 16, color: _kGray))),
          if (_finished)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(children: [
                const Icon(Icons.check_circle, size: 18, color: _kOrange),
                const SizedBox(width: 6),
                Text(_finStatus == 'partial' ? 'Saved as partial' : 'Completed',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _kInk)),
              ]),
            ),
          if (widget.preview)
            Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                    date == null
                        ? 'You can start this workout on the day it’s scheduled.'
                        : 'You can start this workout on ${_longDate(date)}.',
                    style: const TextStyle(fontSize: 15, color: _kGray))),
          if (notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.chat_bubble_outline,
                        size: 18, color: _kOrange)),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(notes,
                        style: const TextStyle(
                            fontSize: 15.5, height: 1.45, color: _kInk))),
              ]),
            ),
          ...rows,
          if (early)
            Padding(
              padding: const EdgeInsets.only(top: 22),
              child: Center(
                child: TextButton(
                  onPressed: _finishTapped,
                  style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44), foregroundColor: _kGray),
                  child: const Text('Finish workout early',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
        ],
      ),
      if (showBtn)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(20, 26, 20, mq.padding.bottom + 12),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.3],
                  colors: [Color(0x00FFFFFF), Colors.white]),
            ),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _toastPill(),
                  _Btn(_primaryLabel, _primaryTapped,
                      kind: _BtnKind.orange, height: 56, radius: 28),
                ]),
          ),
        )
      else if (_toast != null)
        Positioned(
            left: 20,
            right: 20,
            bottom: mq.padding.bottom + 16,
            child: _toastPill()),
    ]);
  }

  Widget _thumbBox(_Ex e, double w, double h, {double radius = 12}) {
    final img = e.thumb;
    final ph = Container(
      color: const Color(0xFFF1F1F3),
      alignment: Alignment.center,
      child: Text(_initials(e.title),
          style: _serif(h * 0.32, color: const Color(0xFFA3A3AB))),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: w,
        height: h,
        child: img.isEmpty
            ? ph
            : Image.network(img,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => ph,
                frameBuilder: (_, child, frame, sync) => sync || frame != null
                    ? child
                    : Container(color: const Color(0xFFF1F1F3))),
      ),
    );
  }

  Widget _planRow(int i, {required bool divider}) {
    final e = _ex[i];
    final muscle = _muscleOf(e);
    final meta = _metaOf(e);
    final st =
        e.skipped.isNotEmpty ? 3 : (e.complete ? 2 : (e.doneCount > 0 ? 1 : 0));
    final stText =
        const ['Not started', 'In progress', 'Completed', 'Skipped'][st];
    Widget box;
    switch (st) {
      case 2:
        box = Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
                color: _kOrange, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.check, size: 18, color: Colors.white));
        break;
      case 1:
        box = Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _kOrange, width: 1.6)),
            child: Text('${e.doneCount}',
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _kOrange)));
        break;
      case 3:
        box = Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFDADADF), width: 1.6)),
            child: const Icon(Icons.remove, size: 16, color: _kGray));
        break;
      default:
        box = Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border:
                    Border.all(color: const Color(0xFFC9C9CF), width: 1.6)));
    }
    return Semantics(
      button: true,
      label: '${e.title}. ${muscle.isEmpty ? '' : '$muscle. '}$meta. $stText.',
      excludeSemantics: true,
      onTap: () => _openExercise(i),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openExercise(i),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              _thumbBox(e, 100, 76),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 17.5,
                              height: 1.2,
                              fontWeight: FontWeight.w600,
                              color: _kInk)),
                      if (muscle.isNotEmpty)
                        Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(muscle,
                                style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w500,
                                    color: _kOrange))),
                      Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(meta,
                              style: const TextStyle(
                                  fontSize: 15, color: _kGray))),
                    ]),
              ),
              const SizedBox(width: 12),
              box,
            ]),
          ),
          if (divider)
            const Padding(
                padding: EdgeInsets.only(left: 116),
                child: Divider(height: 1, thickness: 1, color: _kLine)),
        ]),
      ),
    );
  }

  // ---------- exercise screen ----------
  List<({String label, String url})> _demoSources(_Ex e) {
    final out = <({String label, String url})>[];
    final v = (e.row['video_url'] ?? '').toString().trim();
    if (v.startsWith('http')) out.add((label: 'Coach Demo', url: v));
    final extra = e.row['demo_videos'];
    if (extra is List) {
      for (final m in extra.whereType<Map>()) {
        final u = (m['url'] ?? '').toString().trim();
        if (u.startsWith('http') && !out.any((x) => x.url == u)) {
          out.add((label: (m['label'] ?? 'Demo').toString(), url: u));
        }
      }
    }
    return out;
  }

  bool _directVideo(String url) => !RegExp(
          r'youtu\.?be|vimeo\.com|instagram\.com|tiktok\.com|facebook\.com|loom\.com',
          caseSensitive: false)
      .hasMatch(url);

  Widget _exerciseScreen(int i) {
    if (i >= _ex.length) return const SizedBox.shrink();
    final e = _ex[i];
    final mq = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              _exMedia(e),
              Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: _exHeading(e)),
              const SizedBox(height: 10),
              _exTabBar(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                child: _exTab == 0 ? _setsView(e) : _instructionsView(e),
              ),
            ],
          ),
        ),
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(20, 8, 20,
              mq.viewInsets.bottom > 0 ? 10 : mq.padding.bottom + 12),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _toastPill(),
                _Btn(widget.preview ? 'Back to workout' : 'Finish Exercise',
                    () => _finishExercise(e),
                    kind: _BtnKind.orange,
                    icon: widget.preview ? null : Icons.check,
                    height: 56,
                    radius: 28),
              ]),
        ),
      ]),
    );
  }

  Widget _exMedia(_Ex e) {
    final top = MediaQuery.of(context).padding.top;
    final srcs = _demoSources(e);
    final sel = srcs.isEmpty
        ? null
        : srcs[(_srcIdx[e.ref.id] ?? 0).clamp(0, srcs.length - 1)];
    final more = _circleBtn(
        Icons.more_horiz, 'Exercise options', () => _overflow(e),
        shadow: true);
    if (sel == null && e.thumb.isEmpty) {
      // No demo and no photo: a compact header instead of an empty player.
      return Padding(
        padding: EdgeInsets.fromLTRB(16, top + 8, 16, 0),
        child: Row(children: [
          _circleBtn(Icons.arrow_back, 'Back to workout', _toPlan),
          const Spacer(),
          if (!widget.preview)
            _circleBtn(
                Icons.more_horiz, 'Exercise options', () => _overflow(e)),
        ]),
      );
    }
    Widget media;
    if (sel != null && _directVideo(sel.url)) {
      media = _ExerciseVideo(
          key: ValueKey(sel.url),
          url: sel.url,
          poster: e.thumb,
          title: e.title);
    } else if (sel != null) {
      final failed = _vidFail.contains(e.ref.id);
      media = Stack(fit: StackFit.expand, children: [
        if (e.thumb.isNotEmpty)
          Image.network(e.thumb,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink()),
        const ColoredBox(color: Color(0x59000000)),
        Center(
          child: Semantics(
            button: true,
            label: failed ? 'Demo video unavailable. Retry' : 'Play demo video',
            excludeSemantics: true,
            onTap: () => _playVideo(e, sel.url),
            child: GestureDetector(
              onTap: () => _playVideo(e, sel.url),
              child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                      color: Colors.white, shape: BoxShape.circle),
                  child: Icon(failed ? Icons.refresh : Icons.play_arrow_rounded,
                      size: 38, color: _kInk)),
            ),
          ),
        ),
      ]);
    } else {
      media = Image.network(e.thumb,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const SizedBox.shrink());
    }
    return Stack(children: [
      AspectRatio(
          aspectRatio: 1.3,
          child: ColoredBox(color: const Color(0xFF151517), child: media)),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: top + 76,
        child: const IgnorePointer(
          child: DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x66000000), Color(0x00000000)]))),
        ),
      ),
      Positioned(
          left: 16,
          top: top + 8,
          child: _circleBtn(Icons.arrow_back, 'Back to workout', _toPlan,
              shadow: true)),
      Positioned(
        right: 16,
        top: top + 8,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (srcs.length > 1 && sel != null)
            Semantics(
              button: true,
              label: 'Demo video: ${sel.label}. Change',
              excludeSemantics: true,
              onTap: () => _pickSource(e, srcs),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _pickSource(e, srcs),
                child: SizedBox(
                  height: 44,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(sel.label,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            shadows: [
                              Shadow(color: Color(0x80000000), blurRadius: 6)
                            ])),
                    const Icon(Icons.expand_more,
                        color: Colors.white, size: 22),
                  ]),
                ),
              ),
            ),
          if (!widget.preview) ...[const SizedBox(width: 10), more],
        ]),
      ),
    ]);
  }

  Future<void> _pickSource(
      _Ex e, List<({String label, String url})> srcs) async {
    final cur = _srcIdx[e.ref.id] ?? 0;
    final v = await _showEnvSheet<int>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Demo video', style: _serif(24)),
            const SizedBox(height: 6),
            for (var k = 0; k < srcs.length; k++)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.pop(c, k),
                child: Container(
                  height: 54,
                  decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: _kLine))),
                  child: Row(children: [
                    Expanded(
                        child: Text(srcs[k].label,
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: _kInk))),
                    if (k == cur)
                      const Icon(Icons.check, color: _kOrange, size: 22),
                  ]),
                ),
              ),
          ]),
      maxHeight: 0.6,
    );
    if (v != null) setState(() => _srcIdx[e.ref.id] = v);
  }

  Widget _exHeading(_Ex e) {
    final muscle = _muscleOf(e);
    final status = _formStatus(e);
    final upload = widget.preview
        ? const SizedBox.shrink()
        : Semantics(
            button: true,
            label: 'Upload a form video for ${e.title}',
            excludeSemantics: true,
            onTap: () => _openVideo(e),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openVideo(e),
              child: const SizedBox(
                height: 44,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.videocam_outlined, size: 24, color: _kInk),
                  SizedBox(width: 8),
                  Text('Upload Form',
                      style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                          color: _kInk)),
                ]),
              ),
            ),
          );
    final title = Semantics(
        header: true, child: Text(e.title, style: _serif(32, height: 1.08)));
    final muscleW = Text(muscle,
        style: const TextStyle(
            fontSize: 16, fontWeight: FontWeight.w500, color: _kOrange));
    final short = e.title.length <= 15;
    final fb = status == 'Feedback available' && e.videoRef != null
        ? _subFor(e.videoRef!)
        : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (short)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                title,
                if (muscle.isNotEmpty) ...[const SizedBox(height: 6), muscleW],
              ])),
          const SizedBox(width: 12),
          upload,
        ])
      else ...[
        title,
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: muscle.isEmpty ? const SizedBox.shrink() : muscleW),
          upload,
        ]),
      ],
      if (e.variation.isNotEmpty)
        Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(e.variation,
                style: const TextStyle(fontSize: 14.5, color: _kGray))),
      if (e.replacedWith.isNotEmpty)
        Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Replaces ${e.name}',
                style: const TextStyle(fontSize: 14.5, color: _kGray))),
      if (e.skipped.isNotEmpty)
        Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Skipped $_kDot ${e.skipped}',
                style: const TextStyle(fontSize: 14.5, color: _kGray))),
      if (status != null)
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: fb == null
              ? null
              : () => _showEnvSheet(context,
                  (c) => _FormReviewSheet(sub: fb, coachName: widget.coachName),
                  maxHeight: 0.92),
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(children: [
              Icon(
                  fb != null
                      ? Icons.mark_chat_unread_outlined
                      : (_uploading.contains(e.ref.id)
                          ? Icons.cloud_upload_outlined
                          : Icons.check_circle_outline),
                  size: 17,
                  color: fb != null ? _kOrange : _kGray),
              const SizedBox(width: 6),
              Flexible(
                  child: Text(status,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              fb != null ? FontWeight.w600 : FontWeight.w400,
                          color: fb != null ? _kOrange : _kGray))),
              if (fb != null)
                const Icon(Icons.chevron_right, size: 18, color: _kOrange),
            ]),
          ),
        ),
    ]);
  }

  Widget _exTabBar() {
    Widget tab(String t, int i) {
      final sel = _exTab == i;
      void go() => setState(() => _exTab = i);
      return Expanded(
        child: Semantics(
          button: true,
          selected: sel,
          label: t,
          excludeSemantics: true,
          onTap: go,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: go,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(t,
                      maxLines: 1,
                      style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                          color: sel ? _kInk : _kGray)),
                ),
                const SizedBox(height: 11),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 3,
                  decoration: BoxDecoration(
                      color: sel ? _kOrange : Colors.transparent,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _kLine))),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(children: [tab('Sets', 0), tab('Instructions', 1)]),
    );
  }

  Widget _valField(_Ex e, TextEditingController c,
          {required bool decimal, double width = 60, required String label}) =>
      Semantics(
        label: label,
        textField: true,
        child: SizedBox(
          width: width,
          height: 38,
          child: TextField(
            controller: c,
            enabled: !widget.preview,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.numberWithOptions(decimal: decimal),
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                  RegExp(decimal ? r'[0-9.,]' : r'[0-9]'))
            ],
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: _kInk,
                fontFeatures: [FontFeature.tabularFigures()]),
            onChanged: (_) => _draft(e),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: const Color(0xFFF4F4F5),
              contentPadding: const EdgeInsets.symmetric(vertical: 9),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none),
            ),
          ),
        ),
      );

  Widget _setsView(_Ex e) {
    final hist = _hist[e.lookup.toLowerCase()];
    final weighted = !e.timed && !e.bodyweight;
    const hs =
        TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _kGray);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (weighted)
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 2),
          child: Row(children: [
            const SizedBox(width: 44, child: Text('Set', style: hs)),
            const Expanded(child: Text('Previous', style: hs)),
            SizedBox(
                width: 76,
                child: Text(e.unit == 'kg' ? 'kg' : 'lbs',
                    textAlign: TextAlign.center, style: hs)),
            const SizedBox(
                width: 68,
                child: Text('Reps', textAlign: TextAlign.center, style: hs)),
            const SizedBox(width: 48),
          ]),
        ),
      for (var i = 0; i < e.sets.length; i++) _setLine(e, i, hist),
      if (!widget.preview)
        Semantics(
          button: true,
          label: 'Add set',
          excludeSemantics: true,
          onTap: () => _addSet(e),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _addSet(e),
            child: const SizedBox(
              height: 56,
              child: Row(children: [
                Icon(Icons.add, size: 24, color: _kOrange),
                SizedBox(width: 12),
                Text('Add Set',
                    style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w600,
                        color: _kOrange)),
              ]),
            ),
          ),
        ),
      _restBar(e),
      if (e.note.trim().isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: GestureDetector(
            onTap: () => _openNote(e),
            child: Text('Your note: ${e.note.trim()}',
                style: const TextStyle(
                    fontSize: 14.5, height: 1.4, color: _kGray)),
          ),
        ),
    ]);
  }

  Widget _setLine(_Ex e, int i, _Hist? hist) {
    final s = e.sets[i];
    final xi = _ex.indexOf(e);
    final muted = s.skipped;
    void toggle() {
      if (widget.preview) return;
      if (s.done || s.skipped) {
        _reopenSet(e, i);
      } else {
        _logSetAt(e, i);
      }
    }

    final check = Semantics(
      button: true,
      checked: s.done,
      label: s.done
          ? 'Set ${i + 1} done. Tap to undo'
          : (s.skipped
              ? 'Set ${i + 1} skipped. Tap to undo'
              : 'Mark set ${i + 1} done'),
      excludeSemantics: true,
      onTap: toggle,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: toggle,
        child: SizedBox(
          width: 48,
          height: 56,
          child: Align(
            alignment: Alignment.centerRight,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                  color: s.done ? _kOrange : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: s.done ? _kOrange : const Color(0xFFC9C9CF),
                      width: 1.6)),
              child: s.done
                  ? const Icon(Icons.check, size: 18, color: Colors.white)
                  : (s.skipped
                      ? const Icon(Icons.remove, size: 16, color: _kGray)
                      : null),
            ),
          ),
        ),
      ),
    );
    final num = Semantics(
      button: true,
      label: 'Set ${i + 1} options',
      excludeSemantics: true,
      onTap: () => _setMenu(e, i),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.preview ? null : () => _setMenu(e, i),
        child: SizedBox(
          width: 44,
          height: 56,
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${i + 1}',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: muted ? const Color(0xFFB8B8BF) : _kInk)),
                if (i >= e.assigned)
                  const Text('extra',
                      style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: _kOrange)),
              ]),
        ),
      ),
    );
    const unitStyle = TextStyle(fontSize: 16.5, color: _kInk);
    final List<Widget> mid;
    if (muted) {
      mid = const [
        Expanded(
            child: Text('Skipped',
                style: TextStyle(fontSize: 15.5, color: Color(0xFFB8B8BF))))
      ];
    } else if (e.timed) {
      final running = _runEx == xi && _runSet == i && _runEnd != null;
      mid = [
        if (running)
          ValueListenableBuilder<int>(
            valueListenable: _clock,
            builder: (_, __, ___) => Text(
                _mmss(math.max(
                    0, _runEnd!.difference(DateTime.now()).inSeconds + 1)),
                style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: _kOrange,
                    fontFeatures: [FontFeature.tabularFigures()])),
          )
        else ...[
          _valField(e, s.r,
              decimal: true, width: 64, label: 'Time for set ${i + 1}'),
          const SizedBox(width: 8),
          Text(e.durUnit == 60 ? 'min' : 'sec', style: unitStyle),
        ],
        const Spacer(),
        if (!s.done && !widget.preview)
          IconButton(
            onPressed: () => running ? _stopTimer() : _startTimer(e, i),
            tooltip: running ? 'Stop timer' : 'Start timer',
            icon: Icon(
                running
                    ? Icons.stop_circle_outlined
                    : Icons.play_circle_outline,
                size: 28,
                color: _kOrange),
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          ),
      ];
    } else if (e.bodyweight) {
      mid = [
        _valField(e, s.r,
            decimal: false, width: 56, label: 'Reps for set ${i + 1}'),
        const SizedBox(width: 8),
        const Text('reps', style: unitStyle),
        const Spacer(),
      ];
    } else {
      String prev = '—';
      if (hist != null && i < hist.last.length) {
        final p = hist.last[i];
        prev = p[0] == 0
            ? '${p[1].round()} reps'
            : '${_numStr(p[0])} $_kTimes ${p[1].round()}';
      }
      mid = [
        Expanded(
            child: Text(prev,
                style: const TextStyle(fontSize: 15, color: _kGray))),
        SizedBox(
            width: 76,
            child: Center(
                child: _valField(e, s.w,
                    decimal: true,
                    width: 64,
                    label: 'Weight for set ${i + 1}'))),
        SizedBox(
            width: 68,
            child: Center(
                child: _valField(e, s.r,
                    decimal: false,
                    width: 52,
                    label: 'Reps for set ${i + 1}'))),
      ];
    }
    return Row(children: [
      num,
      Expanded(
        child: Container(
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: _kLine))),
          child: Row(children: [...mid, check]),
        ),
      ),
    ]);
  }

  void _startTimer(_Ex e, int i) {
    final s = e.sets[i];
    final v = double.tryParse(s.r.text.trim().replaceAll(',', '.'));
    final secs = ((v ?? 0) * e.durUnit).round();
    if (secs <= 0) return _snack('Enter the time first');
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.selectionClick();
    _begin();
    setState(() {
      _runEx = _ex.indexOf(e);
      _runSet = i;
      _runEnd = DateTime.now().add(Duration(seconds: secs));
    });
  }

  void _stopTimer() => setState(() {
        _runEnd = null;
        _runEx = -1;
        _runSet = -1;
      });

  /// Called from the clock: a finished countdown logs that set with the planned time.
  void _timerTick(DateTime now) {
    final end = _runEnd;
    if (end == null || end.isAfter(now)) return;
    final xi = _runEx, si = _runSet;
    _stopTimer();
    HapticFeedback.mediumImpact();
    if (xi >= 0 && xi < _ex.length && si >= 0 && si < _ex[xi].sets.length) {
      final s = _ex[xi].sets[si];
      if (!s.done) _logSetAt(_ex[xi], si);
    }
  }

  Widget _restBar(_Ex e) {
    if (_restEnd == null || _lastEx != _ex.indexOf(e)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(children: [
        const Icon(Icons.timer_outlined, size: 20, color: _kGray),
        const SizedBox(width: 8),
        ValueListenableBuilder<int>(
          valueListenable: _clock,
          builder: (_, __, ___) => Text(
              _restEnd == null
                  ? 'Rest done'
                  : 'Rest ${_mmss(math.max(0, _restEnd!.difference(DateTime.now()).inSeconds + 1))}',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _kInk,
                  fontFeatures: [FontFeature.tabularFigures()])),
        ),
        const Spacer(),
        TextButton(
          onPressed: () => setState(() {
            _restEnd =
                (_restEnd ?? DateTime.now()).add(const Duration(seconds: 30));
            _restTotal += 30;
          }),
          style: TextButton.styleFrom(
              foregroundColor: _kInk, minimumSize: const Size(44, 44)),
          child: const Text('+30s',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ),
        TextButton(
          onPressed: _endRest,
          style: TextButton.styleFrom(
              foregroundColor: _kOrange, minimumSize: const Size(44, 44)),
          child: const Text('Skip',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  // ---------- instructions ----------
  String _instrKey(_Ex e) => '${e.ref.id}|${e.replacedId}';

  /// The coach's own written instructions first, else the exercise library's steps (loaded once).
  String _instrText(_Ex e) {
    final own = e.instructions;
    if (own.isNotEmpty) return own;
    final k = _instrKey(e);
    final cached = _instr[k];
    if (cached != null) return cached;
    if (_instrLoading.add(k)) unawaited(_loadInstr(e, k));
    return '';
  }

  Future<void> _loadInstr(_Ex e, String k) async {
    var body = '';
    try {
      final lib = await _Catalog.load();
      final id = e.replacedId.isNotEmpty
          ? e.replacedId
          : (e.row['catalog_id'] ?? '').toString();
      String norm(String s) =>
          s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      _CatEx? hit;
      for (final x in lib) {
        if (id.isNotEmpty && x.id == id) {
          hit = x;
          break;
        }
      }
      if (hit == null) {
        final n = norm(e.title);
        for (final x in lib) {
          if (norm(x.name) == n) {
            hit = x;
            break;
          }
        }
      }
      if (hit != null && hit.instructions.isNotEmpty) {
        body = hit.instructions.join('\n');
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() => _instr[k] = body);
  }

  List<String> _steps(String text) => text
      .split(RegExp(r'\n+'))
      .map((s) => s.trim().replaceFirst(RegExp(r'^(\d+[.)]|[-•])\s*'), ''))
      .where((s) => s.isNotEmpty)
      .toList();

  Widget _instructionsView(_Ex e) {
    final text = _instrText(e);
    final steps = _steps(text);
    final fromLibrary = e.instructions.isEmpty && steps.isNotEmpty;
    final loading = steps.isEmpty &&
        _instrLoading.contains(_instrKey(e)) &&
        !_instr.containsKey(_instrKey(e));
    const h =
        TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _kInk);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (e.cue.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(
            widget.coachName.trim().isEmpty
                ? 'From your coach'
                : 'From ${widget.coachName.trim()}',
            style: h),
        const SizedBox(height: 8),
        Text(e.cue,
            style: const TextStyle(fontSize: 16, height: 1.5, color: _kInk)),
      ],
      const SizedBox(height: 20),
      const Text('How to do it', style: h),
      const SizedBox(height: 10),
      if (loading)
        const Text('Loading instructions…',
            style: TextStyle(fontSize: 15.5, color: _kGray))
      else if (steps.isEmpty)
        const Text('No written instructions for this exercise yet.',
            style: TextStyle(fontSize: 15.5, height: 1.45, color: _kGray))
      else ...[
        for (var k = 0; k < steps.length; k++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                  width: 26,
                  child: Text('${k + 1}.',
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _kOrange))),
              Expanded(
                  child: Text(steps[k],
                      style: const TextStyle(
                          fontSize: 16, height: 1.5, color: _kInk))),
            ]),
          ),
        if (fromLibrary)
          const Text('From the Envision exercise library',
              style: TextStyle(fontSize: 13, color: _kGray)),
      ],
      if (e.note.trim().isNotEmpty) ...[
        const SizedBox(height: 20),
        const Text('Your note', style: h),
        const SizedBox(height: 8),
        Text(e.note.trim(),
            style: const TextStyle(fontSize: 16, height: 1.5, color: _kInk)),
      ],
    ]);
  }

  Widget _plainAction(String label, VoidCallback onTap,
          {Color color = _kGray}) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
            height: 52,
            child: Center(
                child: Text(label,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: color)))),
      );

  Future<void> _finishExercise(_Ex e) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (widget.preview) {
      _toPlan();
      return;
    }
    final open = e.sets.where((s) => !s.done && !s.skipped).length;
    if (e.skipped.isEmpty && open > 0) {
      final done = e.doneCount;
      final v = await _showEnvSheet<String>(
        context,
        (c) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  done == 0
                      ? 'No sets logged yet'
                      : '$open ${open == 1 ? 'set' : 'sets'} not checked off',
                  style: _serif(26)),
              const SizedBox(height: 8),
              Text(
                  done == 0
                      ? 'Finishing now marks this exercise as skipped. Nothing is saved as completed.'
                      : 'Only the $done ${done == 1 ? 'set' : 'sets'} you checked off are saved as done. The rest are marked skipped.',
                  style: const TextStyle(
                      fontSize: 15.5, height: 1.45, color: _kGray)),
              const SizedBox(height: 20),
              _Btn('Keep logging', () => Navigator.pop(c),
                  kind: _BtnKind.orange, height: 54, radius: 27),
              const SizedBox(height: 4),
              _plainAction(
                  done == 0
                      ? 'Skip exercise'
                      : 'Finish with $done ${done == 1 ? 'set' : 'sets'}',
                  () => Navigator.pop(c, 'finish'),
                  color: _kInk),
            ]),
        maxHeight: 0.6,
      );
      if (v != 'finish' || !mounted) return;
      _begin();
      setState(() {
        for (final s in e.sets) {
          if (!s.done) s.skipped = true;
        }
        if (done == 0) {
          e.skipped = 'Not done';
          e.modified = true;
          e.modifiedReason = 'skipped: Not done';
        }
      });
    }
    _draftTimer?.cancel();
    if (e.doneCount > 0 || e.skipped.isNotEmpty || e.logRef != null) {
      _persistExercise(e);
      _persistSession('in_progress');
    }
    HapticFeedback.lightImpact();
    _toPlan();
  }

  // ---------- completion ----------
  String _durText(int s) {
    if (s < 60) return '${s}s';
    final h = s ~/ 3600, m = (s % 3600) ~/ 60;
    return h > 0 ? '${h}h ${m.toString().padLeft(2, '0')}m' : '$m min';
  }

  Future<void> _editOverallNote() async {
    final ctl = TextEditingController(text: _overall.text);
    final v = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Note for your coach', style: _serif(24)),
            const SizedBox(height: 12),
            TextField(
              controller: ctl,
              autofocus: true,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                  hintText: 'How did the workout feel?',
                  filled: true,
                  fillColor: const Color(0xFFF4F4F5),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none)),
            ),
            const SizedBox(height: 14),
            _Btn('Save note', () => Navigator.pop(c, ctl.text.trim()),
                kind: _BtnKind.orange),
          ]),
    );
    ctl.dispose();
    if (v != null && mounted) setState(() => _overall.text = v);
  }

  Widget _completionView() {
    final mq = MediaQuery.of(context);
    final all = !_partial && _allDone;
    Widget stat(String v, String l) => Expanded(
          child: Semantics(
            label: '$l: $v',
            excludeSemantics: true,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(v, style: _serif(30))),
              const SizedBox(height: 2),
              Text(l, style: const TextStyle(fontSize: 14, color: _kGray)),
            ]),
          ),
        );
    final note = _overall.text.trim();
    return Padding(
      padding: EdgeInsets.fromLTRB(
          28, mq.padding.top + 8, 28, mq.padding.bottom + 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(
            alignment: Alignment.centerLeft,
            child: _circleBtn(
                Icons.chevron_left, 'Back to workout', () => _exitTapped())),
        const Spacer(flex: 3),
        Semantics(
            header: true,
            child: Text('You showed up.',
                style: _serif(46, height: 1.04, weight: FontWeight.w500))),
        const SizedBox(height: 14),
        const Text('Another step closer to who you envision.',
            style: TextStyle(fontSize: 18, height: 1.4, color: _kGray)),
        if (!all)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
                'Saved as a partial workout. Your coach sees exactly what you finished.',
                style: TextStyle(fontSize: 15, height: 1.4, color: _kGray)),
          ),
        const Spacer(flex: 4),
        const Divider(height: 1, color: _kLine),
        const SizedBox(height: 20),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          stat(_legacyTiming ? '—' : _durText(_elapsed), 'Duration'),
          stat('$_exercisesDone of ${_ex.length}', 'Exercises'),
          stat('$_setsDone',
              _setsDone == 1 ? 'Set completed' : 'Sets completed'),
        ]),
        const SizedBox(height: 18),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _editOverallNote,
          child: SizedBox(
            height: 46,
            child: Row(children: [
              Icon(note.isEmpty ? Icons.add : Icons.edit_note,
                  size: 20, color: note.isEmpty ? _kOrange : _kGray),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(note.isEmpty ? 'Add a note for your coach' : note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 15.5,
                          fontWeight:
                              note.isEmpty ? FontWeight.w600 : FontWeight.w400,
                          color: note.isEmpty ? _kOrange : _kInk))),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        _Btn(
            _submitting ? 'Saving\u2026' : 'Done', _submitting ? null : _submit,
            kind: _BtnKind.orange, height: 56, radius: 28),
      ]),
    );
  }
}

class _Rev extends ChangeNotifier {
  void bump() => notifyListeners();
}

const String _kPlanRoute = 'envision_workout_plan';

TextStyle _serif(double size,
        {Color color = _kInk,
        FontWeight weight = FontWeight.w600,
        double height = 1.12}) =>
    GoogleFonts.playfairDisplay(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: -0.3,
        fontFeatures: const [FontFeature.liningFigures()]);

/// Inline exercise demo: full-bleed, muted loop by default, with time, mute and full screen.
class _ExerciseVideo extends StatefulWidget {
  const _ExerciseVideo(
      {super.key,
      required this.url,
      required this.poster,
      required this.title});
  final String url;
  final String poster;
  final String title;
  @override
  State<_ExerciseVideo> createState() => _ExerciseVideoState();
}

class _ExerciseVideoState extends State<_ExerciseVideo> {
  VideoPlayerController? _c;
  bool _ready = false, _failed = false, _muted = true;

  @override
  void initState() {
    super.initState();
    _open();
  }

  void _open() {
    final c = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _c = c;
    c.addListener(_onTick);
    c.initialize().then((_) {
      if (!mounted || _c != c) return;
      c.setLooping(true);
      c.setVolume(0);
      c.play();
      setState(() => _ready = true);
    }).catchError((_) {
      if (mounted && _c == c) setState(() => _failed = true);
    });
  }

  void _onTick() {
    if (mounted) setState(() {});
  }

  void _retry() {
    final old = _c;
    old?.removeListener(_onTick);
    old?.dispose();
    setState(() {
      _ready = false;
      _failed = false;
    });
    _open();
  }

  @override
  void dispose() {
    _c?.removeListener(_onTick);
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final v = c?.value;
    final poster = widget.poster.isEmpty
        ? const SizedBox.shrink()
        : Image.network(widget.poster,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink());
    const shadow = [Shadow(color: Color(0x99000000), blurRadius: 6)];
    return Stack(fit: StackFit.expand, children: [
      if (!_ready) poster,
      if (_ready && c != null && v != null)
        GestureDetector(
          onTap: () => v.isPlaying ? c.pause() : c.play(),
          child: FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
                width: v.size.width,
                height: v.size.height,
                child: VideoPlayer(c)),
          ),
        ),
      if (!_ready && !_failed)
        const Center(
            child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))),
      if (_failed)
        Container(
          color: const Color(0x8C000000),
          alignment: Alignment.center,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.videocam_off_outlined,
                color: Colors.white70, size: 30),
            const SizedBox(height: 6),
            const Text('Demo video unavailable',
                style: TextStyle(color: Colors.white, fontSize: 15)),
            TextButton(
                onPressed: _retry,
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Retry',
                    style: TextStyle(fontWeight: FontWeight.w700))),
          ]),
        ),
      if (_ready && c != null && v != null && !v.isPlaying)
        Center(
          child: Semantics(
            button: true,
            label: 'Play demo video',
            excludeSemantics: true,
            onTap: c.play,
            child: GestureDetector(
              onTap: c.play,
              child: Container(
                  width: 60,
                  height: 60,
                  decoration: const BoxDecoration(
                      color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.play_arrow_rounded,
                      size: 36, color: _kInk)),
            ),
          ),
        ),
      if (_ready && c != null && v != null)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 24, 8, 6),
            decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0x73000000)])),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Text(
                    '${_mmss(v.position.inSeconds)} / ${_mmss(v.duration.inSeconds)}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        shadows: shadow,
                        fontFeatures: [FontFeature.tabularFigures()])),
                const Spacer(),
                IconButton(
                  onPressed: () {
                    setState(() => _muted = !_muted);
                    c.setVolume(_muted ? 0 : 1);
                  },
                  tooltip: _muted ? 'Unmute' : 'Mute',
                  icon: Icon(
                      _muted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      color: Colors.white,
                      size: 24),
                ),
                IconButton(
                  onPressed: () {
                    c.pause();
                    Navigator.of(context, rootNavigator: true).push(
                        MaterialPageRoute(
                            fullscreenDialog: true,
                            builder: (_) => _VideoPlayerPage(
                                url: widget.url, title: widget.title)));
                  },
                  tooltip: 'Full screen',
                  icon: const Icon(Icons.fullscreen_rounded,
                      color: Colors.white, size: 26),
                ),
              ]),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: VideoProgressIndicator(c,
                    allowScrubbing: true,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    colors: const VideoProgressColors(
                        playedColor: Colors.white,
                        bufferedColor: Color(0x66FFFFFF),
                        backgroundColor: Color(0x33FFFFFF))),
              ),
            ]),
          ),
        ),
    ]);
  }
}

/// A client's form-video submission: the video, its review status and the coach's published feedback.
class _FormReviewSheet extends StatefulWidget {
  const _FormReviewSheet(
      {required this.sub,
      required this.coachName,
      this.onDelete,
      this.onReplace,
      this.onReply});
  final Map<String, dynamic> sub;
  final String coachName;
  final VoidCallback? onDelete;
  final VoidCallback? onReplace;
  final void Function(String text)? onReply;
  @override
  State<_FormReviewSheet> createState() => _FormReviewSheetState();
}

class _FormReviewSheetState extends State<_FormReviewSheet> {
  VideoPlayerController? _c;
  bool _failed = false;
  List<Map<String, dynamic>> _fb = [];
  bool _fbLoading = true;
  bool _fbError = false;

  String get _status => (widget.sub['review_status'] ?? '').toString();

  @override
  void initState() {
    super.initState();
    _load();
    _loadFeedback();
  }

  Future<void> _load() async {
    try {
      final path = (widget.sub['video_path'] ?? '').toString();
      if (path.isEmpty) throw 'none';
      final url = await FirebaseStorage.instance.ref(path).getDownloadURL();
      final c = VideoPlayerController.networkUrl(Uri.parse(url));
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      c.addListener(() {
        if (mounted) setState(() {});
      });
      setState(() => _c = c);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _loadFeedback() async {
    final ref = widget.sub['__ref'];
    if (ref is! DocumentReference ||
        (_status != 'reviewed' && _status != 'rerecord')) {
      if (mounted) setState(() => _fbLoading = false);
      return;
    }
    try {
      final q = await FirebaseFirestore.instance
          .collection('exercise_feedback')
          .where('submission', isEqualTo: ref)
          .where('published', isEqualTo: true)
          .get();
      final l = q.docs
          .map((d) => Map<String, dynamic>.from(d.data()))
          .where((m) =>
              m['published'] != false &&
              (m['comment'] ?? '').toString().trim().isNotEmpty)
          .toList()
        ..sort((a, b) {
          final sa = a['is_summary'] == true ? 0 : 1;
          final sb = b['is_summary'] == true ? 0 : 1;
          if (sa != sb) return sa - sb;
          return (_asD(a['timestamp_seconds']) ?? -1)
              .compareTo(_asD(b['timestamp_seconds']) ?? -1);
        });
      if (mounted) {
        setState(() {
          _fb = l;
          _fbLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _fbLoading = false;
          _fbError = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = (widget.sub['exercise_name'] ?? 'Form check').toString();
    final up = widget.sub['uploaded_at'];
    final coach = widget.coachName.trim().isEmpty
        ? 'your coach'
        : widget.coachName.trim();
    final c = _c;
    final (String st, Color tone) = switch (_status) {
      'reviewed' => ('Feedback available', _kOrange),
      'rerecord' => ('New video requested', _kOrange),
      'in_review' => ('In review', _kGray),
      _ => ('Awaiting feedback', _kGray),
    };
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(name, style: _serif(26)),
        const SizedBox(height: 4),
        Text.rich(
            TextSpan(children: [
              if (up is Timestamp)
                TextSpan(text: '${_stampLong(up.toDate())}  $_kDot  '),
              TextSpan(
                  text: st,
                  style: TextStyle(color: tone, fontWeight: FontWeight.w600)),
            ]),
            style: const TextStyle(fontSize: 14.5, color: _kGray)),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: c != null && c.value.isInitialized
                ? c.value.aspectRatio.clamp(0.5, 1.9)
                : 16 / 9,
            child: ColoredBox(
              color: const Color(0xFF151517),
              child: _failed
                  ? const Center(
                      child: Text('Video unavailable',
                          style: TextStyle(color: Colors.white70)))
                  : (c == null
                      ? const Center(
                          child: SizedBox(
                              width: 26,
                              height: 26,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2)))
                      : GestureDetector(
                          onTap: () => c.value.isPlaying ? c.pause() : c.play(),
                          child: Stack(fit: StackFit.expand, children: [
                            VideoPlayer(c),
                            if (!c.value.isPlaying)
                              Center(
                                  child: Container(
                                      width: 56,
                                      height: 56,
                                      decoration: const BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle),
                                      child: const Icon(
                                          Icons.play_arrow_rounded,
                                          size: 34,
                                          color: _kInk))),
                            Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: VideoProgressIndicator(c,
                                    allowScrubbing: true,
                                    colors: const VideoProgressColors(
                                        playedColor: _kOrange))),
                          ]),
                        )),
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (_status == 'reviewed' || _status == 'rerecord') ...[
          Text('Feedback from $coach',
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w700, color: _kInk)),
          const SizedBox(height: 6),
          if (_fbLoading)
            const Text('Loading feedback…',
                style: TextStyle(fontSize: 15, color: _kGray))
          else if (_fbError)
            const Text('Couldn’t load the feedback. Check your connection.',
                style: TextStyle(fontSize: 15, color: _kGray))
          else if (_fb.isEmpty)
            Text(
                _status == 'rerecord'
                    ? '$coach asked you to record this one again.'
                    : '$coach reviewed this video.',
                style: const TextStyle(fontSize: 15, color: _kGray))
          else
            for (final f in _fb)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_asD(f['timestamp_seconds']) != null &&
                          f['is_summary'] != true)
                        GestureDetector(
                          onTap: c == null
                              ? null
                              : () {
                                  c.seekTo(Duration(
                                      milliseconds:
                                          (_asD(f['timestamp_seconds'])! * 1000)
                                              .round()));
                                  c.play();
                                },
                          child: SizedBox(
                            width: 52,
                            child: Text(
                                _mmss(_asD(f['timestamp_seconds'])!.round()),
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: _kOrange,
                                    fontFeatures: [
                                      FontFeature.tabularFigures()
                                    ])),
                          ),
                        ),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text((f['comment'] ?? '').toString(),
                                style: const TextStyle(
                                    fontSize: 15.5,
                                    height: 1.45,
                                    color: _kInk)),
                            if (widget.onReply != null)
                              _replyLink(() {
                                _c?.pause();
                                widget
                                    .onReply!((f['comment'] ?? '').toString());
                              }),
                          ])),
                    ]),
              ),
        ] else
          Text(
              'Waiting for $coach to review. You’ll be notified when feedback is ready.',
              style: const TextStyle(fontSize: 15, height: 1.4, color: _kGray)),
        if (widget.onReplace != null || widget.onDelete != null) ...[
          const SizedBox(height: 14),
          const Divider(height: 1, color: _kLine),
          Row(children: [
            if (widget.onReplace != null)
              TextButton(
                  onPressed: widget.onReplace,
                  style: TextButton.styleFrom(
                      foregroundColor: _kInk, minimumSize: const Size(44, 48)),
                  child: const Text('Replace video',
                      style: TextStyle(fontWeight: FontWeight.w600))),
            const Spacer(),
            if (widget.onDelete != null)
              TextButton(
                  onPressed: widget.onDelete,
                  style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFD32F2F),
                      minimumSize: const Size(44, 48)),
                  child: const Text('Delete',
                      style: TextStyle(fontWeight: FontWeight.w600))),
          ]),
        ],
      ]),
    );
  }
}

/// "30 sec", "45s", "1 min", "20 minutes", "1:30" -> seconds; anything else (e.g. "8-10") -> null.
int? _durSec(String t) {
  final m = RegExp(
          r'^\s*(\d+(?:\.\d+)?)\s*(s|sec|secs|second|seconds|m|min|mins|minute|minutes)\.?\s*$',
          caseSensitive: false)
      .firstMatch(t);
  if (m == null) {
    final c = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*$').firstMatch(t);
    return c == null ? null : int.parse(c[1]!) * 60 + int.parse(c[2]!);
  }
  final v = double.parse(m[1]!);
  return (m[2]!.toLowerCase().startsWith('m') ? v * 60 : v).round();
}

class _PainForm extends StatefulWidget {
  const _PainForm({required this.exerciseName});
  final String exerciseName;
  @override
  State<_PainForm> createState() => _PainFormState();
}

class _PainFormState extends State<_PainForm> {
  static const _areas = [
    'Neck',
    'Shoulder',
    'Elbow',
    'Wrist',
    'Upper back',
    'Lower back',
    'Chest',
    'Hip',
    'Knee',
    'Ankle',
    'Other'
  ];
  static const _levels = {
    1: 'Mild',
    2: 'Noticeable',
    3: 'Moderate',
    4: 'Strong',
    5: 'Severe'
  };
  static const _outcomes = {
    'continued': 'Continued',
    'modified': 'Modified',
    'stopped': 'Stopped'
  };
  String? _area;
  int? _sev;
  String _outcome = 'continued';
  final _text = TextEditingController();
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Widget _chip(String t, bool on, VoidCallback f) => GestureDetector(
        onTap: f,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
              color: on ? _kInk : _kSubtle,
              borderRadius: BorderRadius.circular(22)),
          child: Text(t,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: on ? Colors.white : _kInk)),
        ),
      );
  @override
  Widget build(BuildContext context) {
    final ok = _area != null && _sev != null;
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Pain / discomfort', style: _serif(24)),
                    Padding(
                        padding: const EdgeInsets.only(top: 2, bottom: 14),
                        child: Text(widget.exerciseName,
                            style:
                                const TextStyle(fontSize: 14, color: _kGray))),
                    const Text('Where?',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _kInk)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final a in _areas)
                        _chip(a, _area == a, () => setState(() => _area = a))
                    ]),
                    const SizedBox(height: 16),
                    const Text('How strong?',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _kInk)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final e in _levels.entries)
                        _chip('${e.key} $_kDot ${e.value}', _sev == e.key,
                            () => setState(() => _sev = e.key))
                    ]),
                    const SizedBox(height: 16),
                    const Text('What did you do?',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _kInk)),
                    const SizedBox(height: 8),
                    Row(children: [
                      for (final e in _outcomes.entries)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _outcome = e.key),
                            child: Container(
                              height: 46,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  color: _outcome == e.key ? _kInk : _kSubtle,
                                  borderRadius: BorderRadius.circular(12)),
                              child: Text(e.value,
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: _outcome == e.key
                                          ? Colors.white
                                          : _kInk)),
                            ),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _text,
                      minLines: 2,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                          hintText: 'Tell your coach more (optional)',
                          filled: true,
                          fillColor: _kSubtle,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none)),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                        'Your coach will see this. It isn\u2019t medical advice. If it\u2019s severe or doesn\u2019t go away, stop and speak to a health professional.',
                        style: TextStyle(
                            fontSize: 12, height: 1.4, color: _kGray)),
                  ]),
            ),
          ),
          const SizedBox(height: 12),
          _Btn(
              'Send to coach',
              ok
                  ? () => Navigator.pop(context, {
                        'area': _area,
                        'severity': _sev,
                        'text': _text.text.trim(),
                        'outcome': _outcome,
                        'stopped': _outcome == 'stopped',
                        'modified': _outcome == 'modified'
                      })
                  : null,
              kind: _BtnKind.black),
        ]);
  }
}

class _ReplacePicker extends StatefulWidget {
  const _ReplacePicker({required this.original});
  final String original;
  @override
  State<_ReplacePicker> createState() => _ReplacePickerState();
}

class _ReplacePickerState extends State<_ReplacePicker> {
  final _q = TextEditingController();
  List<_CatEx> _all = [];
  bool _loading = true;
  String? _err;
  @override
  void initState() {
    super.initState();
    _Catalog.load().then((l) {
      if (mounted) {
        setState(() {
          _all = l;
          _loading = false;
        });
      }
    }).catchError((_) {
      if (mounted) {
        setState(() {
          _err =
              'Couldn\u2019t load the exercise library. You can still type a name below.';
          _loading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  List<_CatEx> get _hits {
    final words = _q.text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return _all.take(30).toList();
    return _all
        .where((x) {
          final h =
              '${x.name} ${x.equipment} ${x.primary.join(' ')}'.toLowerCase();
          return words.every(h.contains);
        })
        .take(40)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final hits = _hits;
    final q = _q.text.trim();
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Replace ${widget.original}',
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w700, color: _kInk)),
          const SizedBox(height: 4),
          const Text(
              'Pick what you did instead. Your sets stay in this workout.',
              style: TextStyle(fontSize: 14, color: _kGray)),
          const SizedBox(height: 12),
          TextField(
            controller: _q,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, color: _kGray),
                hintText: 'Search exercises',
                filled: true,
                fillColor: _kSubtle,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none)),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: _loading
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                        child: CircularProgressIndicator(
                            color: _kOrange, strokeWidth: 2)))
                : ListView(shrinkWrap: true, children: [
                    if (_err != null)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(_err!,
                              style: const TextStyle(
                                  fontSize: 13, color: _kGray))),
                    for (final x in hits)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.pop(context, {
                          'name': x.name,
                          'id': x.id,
                          'equipment': x.equipment,
                          'instructions': x.instructions.join('\n')
                        }),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 56),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: const BoxDecoration(
                              border:
                                  Border(bottom: BorderSide(color: _kLine))),
                          child: Row(children: [
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(x.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: _kInk)),
                                    Text(
                                        '${x.equipment} $_kDot ${x.primary.join(', ')}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 12, color: _kGray)),
                                  ]),
                            ),
                            const Icon(Icons.chevron_right, color: _kGray),
                          ]),
                        ),
                      ),
                    if (q.isNotEmpty)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.pop(context, {
                          'name': q,
                          'id': '',
                          'equipment': '',
                          'instructions': ''
                        }),
                        child: Container(
                            height: 56,
                            alignment: Alignment.centerLeft,
                            child: Text('Use "$q" (not in the library)',
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: _kOrange))),
                      ),
                  ]),
          ),
        ]);
  }
}

enum _Up { idle, ready, uploading, failed }

class _VideoUploader extends StatefulWidget {
  const _VideoUploader(
      {required this.plan,
      required this.exercises,
      required this.exIndex,
      required this.coach,
      this.setNumber,
      this.session,
      this.onStart,
      this.onUploaded,
      this.onFailed});
  final VoidCallback? onStart;
  final void Function(DocumentReference ref)? onUploaded;
  final VoidCallback? onFailed;
  final Map<String, dynamic>? plan;
  final List<Map<String, dynamic>> exercises;
  final int exIndex;
  final int? setNumber;
  final DocumentReference? session;
  final DocumentReference? coach;
  @override
  State<_VideoUploader> createState() => _VideoUploaderState();
}

class _VideoUploaderState extends State<_VideoUploader> {
  _Up _state = _Up.idle;
  double _progress = 0;
  String? _error;
  XFile? _file;
  int _duration = 0;
  late int _ex = widget.exIndex
      .clamp(0, widget.exercises.isEmpty ? 0 : widget.exercises.length - 1);
  UploadTask? _task;
  DocumentReference? _doc;
  String? _path;
  VideoPlayerController? _prev;
  final TextEditingController _note = TextEditingController();
  @override
  void dispose() {
    _prev?.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource src) async {
    try {
      final x = await ImagePicker()
          .pickVideo(source: src, maxDuration: const Duration(minutes: 3));
      if (x == null) return;
      _file = x;
      _path = null;
      _doc = null;
      try {
        final c = VideoPlayerController.file(File(x.path));
        await c.initialize();
        _duration = c.value.duration.inSeconds;
        c.addListener(() {
          if (mounted) setState(() {});
        });
        _prev?.dispose();
        _prev = c;
      } catch (_) {}
      if (mounted)
        setState(() {
          _state = _Up.ready;
          _error = null;
        });
    } catch (_) {
      if (mounted)
        setState(() => _error =
            'Couldn\u2019t open the camera or library. Check Envision\u2019s permissions in Settings.');
    }
  }

  Future<void> _upload() async {
    final x = _file;
    final user = FirebaseAuth.instance.currentUser;
    if (x == null || user == null || _state == _Up.uploading) return;
    _prev?.pause();
    widget.onStart?.call();
    setState(() {
      _state = _Up.uploading;
      _progress = 0;
      _error = null;
    });
    try {
      final f = File(x.path);
      if (await f.length() >= 200 * 1024 * 1024)
        throw 'That video is over 200 MB. Trim it and try again.';
      final lower = x.path.toLowerCase();
      final mov = lower.endsWith('.mov');
      _path ??=
          'form_videos/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.${mov ? 'mov' : 'mp4'}';
      final task = FirebaseStorage.instance.ref(_path!).putFile(f,
          SettableMetadata(contentType: mov ? 'video/quicktime' : 'video/mp4'));
      _task = task;
      task.snapshotEvents.listen((s) {
        if (mounted && s.totalBytes > 0)
          setState(() => _progress = s.bytesTransferred / s.totalBytes);
      }, onError: (_) {});
      await task;
      final me = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final ex = widget.exercises.isEmpty ? null : widget.exercises[_ex];
      _doc ??= FirebaseFirestore.instance
          .collection('exercise_video_submissions')
          .doc();
      await _doc!.set({
        'client': me,
        'coach': widget.coach,
        'workout': widget.plan?['__ref'],
        'exercise': ex?['__ref'],
        'exercise_name': (ex?['exercise_name'] ?? 'Form check').toString(),
        if (widget.setNumber != null) 'set_number': widget.setNumber,
        if (widget.session != null) 'session': widget.session,
        'video_path': _path,
        'duration_sec': _duration,
        'review_status': 'pending',
        'uploaded_at': Timestamp.now(),
        if (_note.text.trim().isNotEmpty) 'client_note': _note.text.trim(),
      });
      widget.onUploaded?.call(_doc!);
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context, _doc);
    } on FirebaseException catch (e) {
      widget.onFailed?.call();
      if (!mounted) return;
      setState(() {
        _state = _Up.failed;
        _error = e.code == 'canceled'
            ? 'Upload canceled.'
            : (e.code == 'unauthorized'
                ? 'You can only upload videos to your own coach.'
                : 'The upload didn\u2019t finish. Check your connection and try again.');
      });
    } catch (e) {
      widget.onFailed?.call();
      if (!mounted) return;
      setState(() {
        _state = _Up.failed;
        _error = e is String
            ? e
            : 'The upload didn\u2019t finish. Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ex = widget.exercises.isEmpty ? null : widget.exercises[_ex];
    final p = _prev;
    Widget option(IconData i, String t, VoidCallback f) => Semantics(
          button: true,
          label: t,
          excludeSemantics: true,
          onTap: f,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: f,
            child: Container(
              height: 58,
              decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: _kLine))),
              child: Row(children: [
                Icon(i, size: 24, color: _kInk),
                const SizedBox(width: 14),
                Text(t,
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        color: _kInk)),
              ]),
            ),
          ),
        );
    Widget plain(String t, VoidCallback f, {Color color = _kGray}) =>
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: f,
          child: SizedBox(
              height: 50,
              child: Center(
                  child: Text(t,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: color)))),
        );
    final picking = _state == _Up.idle || _state == _Up.ready;
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Upload form video', style: _serif(26)),
        Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: Text(
                widget.coach == null
                    ? 'Join a coach to send videos.'
                    : 'Your coach will review it and leave feedback.',
                style: const TextStyle(fontSize: 15, color: _kGray))),
        if (widget.exercises.length > 1 && picking) ...[
          const Text('Which exercise?',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w600, color: _kInk)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (int i = 0; i < widget.exercises.length; i++)
              GestureDetector(
                onTap: () => setState(() => _ex = i),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                      color: _ex == i ? _kInk : Colors.white,
                      border: Border.all(
                          color: _ex == i ? _kInk : const Color(0xFFDDDDE1)),
                      borderRadius: BorderRadius.circular(22)),
                  child: Text(
                      (widget.exercises[i]['exercise_name'] ?? 'Exercise')
                          .toString(),
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _ex == i ? Colors.white : _kInk)),
                ),
              ),
          ]),
          const SizedBox(height: 14),
        ] else if (ex != null)
          Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                  '${ex['exercise_name'] ?? 'Exercise'}${widget.setNumber != null ? ' $_kDot Set ${widget.setNumber}' : ''}',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _kInk))),
        if (_state == _Up.uploading) ...[
          ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                  minHeight: 8,
                  backgroundColor: _kLine,
                  valueColor: const AlwaysStoppedAnimation(_kOrange))),
          const SizedBox(height: 10),
          Text('Uploading ${(_progress * 100).round()}%\u2026',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: _kGray)),
          const SizedBox(height: 16),
          if (widget.onUploaded != null) ...[
            _Btn('Keep training', () => Navigator.pop(context),
                kind: _BtnKind.orange, height: 52),
            const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('The upload continues in the background.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: _kGray))),
          ],
          plain('Cancel upload', () => _task?.cancel()),
        ] else if ((_state == _Up.ready || _state == _Up.failed) &&
            _file != null) ...[
          if (p != null && p.value.isInitialized)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: p.value.aspectRatio.clamp(0.5, 1.9),
                child: GestureDetector(
                  onTap: () => p.value.isPlaying ? p.pause() : p.play(),
                  child: Stack(fit: StackFit.expand, children: [
                    VideoPlayer(p),
                    if (!p.value.isPlaying)
                      Center(
                          child: Container(
                              width: 54,
                              height: 54,
                              decoration: const BoxDecoration(
                                  color: Colors.white, shape: BoxShape.circle),
                              child: const Icon(Icons.play_arrow_rounded,
                                  size: 32, color: _kInk))),
                  ]),
                ),
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
                hintText: 'Add a note for your coach (optional)',
                filled: true,
                fillColor: const Color(0xFFF4F4F5),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none)),
          ),
          if (_error != null)
            Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_error!,
                    style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFFD32F2F),
                        fontWeight: FontWeight.w600))),
          const SizedBox(height: 14),
          _Btn(_state == _Up.failed ? 'Retry upload' : 'Send to coach', _upload,
              kind: _BtnKind.orange, height: 54),
          plain(
              'Choose a different video',
              () => setState(() {
                    _prev?.dispose();
                    _prev = null;
                    _file = null;
                    _doc = null;
                    _path = null;
                    _error = null;
                    _state = _Up.idle;
                  })),
        ] else ...[
          if (_error != null)
            Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(_error!,
                    style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFFD32F2F),
                        fontWeight: FontWeight.w600))),
          if (widget.coach != null) ...[
            option(Icons.videocam_outlined, 'Record Video',
                () => _pick(ImageSource.camera)),
            option(Icons.video_library_outlined, 'Choose from Library',
                () => _pick(ImageSource.gallery)),
          ],
          plain('Cancel', () => Navigator.pop(context)),
        ],
      ]),
    );
  }
}

class _VideoPlayerPage extends StatefulWidget {
  const _VideoPlayerPage({required this.url, required this.title});
  final String url;
  final String title;
  @override
  State<_VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<_VideoPlayerPage> {
  late final VideoPlayerController _c =
      VideoPlayerController.networkUrl(Uri.parse(widget.url));
  bool _ready = false;
  @override
  void initState() {
    super.initState();
    _c.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      _c.play();
    });
    _c.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(widget.title, style: const TextStyle(fontSize: 16))),
        body: Center(
          child: !_ready
              ? const CircularProgressIndicator(color: _kOrange, strokeWidth: 2)
              : GestureDetector(
                  onTap: () => _c.value.isPlaying ? _c.pause() : _c.play(),
                  child: Stack(alignment: Alignment.center, children: [
                    AspectRatio(
                        aspectRatio: _c.value.aspectRatio,
                        child: VideoPlayer(_c)),
                    if (!_c.value.isPlaying)
                      Container(
                          width: 64,
                          height: 64,
                          decoration: const BoxDecoration(
                              color: Colors.white, shape: BoxShape.circle),
                          child: const Icon(Icons.play_arrow,
                              size: 40, color: _kInk)),
                  ]),
                ),
        ),
      );
}

class _VideoCard extends StatefulWidget {
  const _VideoCard(
      {super.key,
      required this.sub,
      required this.coachName,
      required this.onDelete,
      required this.onReplace});
  final Map<String, dynamic> sub;
  final String coachName;
  final VoidCallback onDelete;
  final VoidCallback onReplace;
  @override
  State<_VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<_VideoCard> {
  String? _url;
  VideoPlayerController? _thumb;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final path = (widget.sub['video_path'] ?? '').toString();
      if (path.isEmpty) return;
      final url = await FirebaseStorage.instance.ref(path).getDownloadURL();
      final c = VideoPlayerController.networkUrl(Uri.parse(url));
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _url = url;
        _thumb = c;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _thumb?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = (widget.sub['review_status'] ?? '').toString();
    final coach = widget.coachName.isEmpty ? 'your coach' : widget.coachName;
    final (String headline, String detail, Color tone) = switch (status) {
      'reviewed' => ('Reviewed', 'Feedback from $coach is ready', _kGreen),
      'rerecord' => (
          'New video needed',
          '$coach asked you to re-record',
          _kOrange
        ),
      _ => ('Uploaded', 'Waiting for $coach to review', _kOrange),
    };
    final secs = _asI(widget.sub['duration_sec']) ??
        (_thumb?.value.duration.inSeconds ?? 0);
    final name = (widget.sub['exercise_name'] ?? 'Form check').toString();
    final set = _asI(widget.sub['set_number']);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: _kSubtle, borderRadius: BorderRadius.circular(18)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        GestureDetector(
          onTap: _url == null
              ? null
              : () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => _VideoPlayerPage(url: _url!, title: name))),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 84,
              height: 84,
              child: Stack(fit: StackFit.expand, children: [
                Container(color: const Color(0xFF1B1B1E)),
                if (_thumb != null && _thumb!.value.isInitialized)
                  FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                          width: _thumb!.value.size.width,
                          height: _thumb!.value.size.height,
                          child: VideoPlayer(_thumb!))),
                Center(
                    child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                            color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.play_arrow,
                            size: 22, color: _kInk))),
                if (secs > 0)
                  Positioned(
                      right: 4,
                      bottom: 4,
                      child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                              color: Colors.black.withAlpha(170),
                              borderRadius: BorderRadius.circular(6)),
                          child: Text(_mmss(secs),
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700)))),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(set == null ? name : '$name $_kDot Set $set',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: _kInk)),
            const SizedBox(height: 4),
            Row(children: [
              Container(
                  width: 18,
                  height: 18,
                  decoration:
                      BoxDecoration(color: tone, shape: BoxShape.circle),
                  child:
                      const Icon(Icons.check, size: 13, color: Colors.white)),
              const SizedBox(width: 6),
              Text(headline,
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700, color: tone)),
            ]),
            const SizedBox(height: 2),
            Text(detail,
                style:
                    const TextStyle(fontSize: 13, color: _kGray, height: 1.3)),
          ]),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_horiz, color: _kInk),
          onSelected: (v) =>
              v == 'delete' ? widget.onDelete() : widget.onReplace(),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'replace', child: Text('Replace video')),
            PopupMenuItem(
                value: 'delete',
                child:
                    Text('Delete video', style: TextStyle(color: Colors.red)))
          ],
        ),
      ]),
    );
  }
}

class _CoachNoteSheet extends StatelessWidget {
  const _CoachNoteSheet(
      {required this.note,
      required this.coach,
      required this.coachRef,
      required this.avatar});
  final Map<String, dynamic> note;
  final Map<String, dynamic> coach;
  final DocumentReference? coachRef;
  final Widget avatar;

  @override
  Widget build(BuildContext context) {
    final n = note;
    final d = n['createdAt'] is Timestamp
        ? (n['createdAt'] as Timestamp).toDate()
        : (n['date'] is Timestamp ? (n['date'] as Timestamp).toDate() : null);
    final name = (coach['display_name'] ?? 'Your coach').toString();
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Coach Note', style: _serif(26)),
        const SizedBox(height: 14),
        Row(children: [
          avatar,
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700, color: _kInk)),
              if (d != null)
                Text(_stampLong(d),
                    style: const TextStyle(fontSize: 13, color: _kGray)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: _kSubtle, borderRadius: BorderRadius.circular(16)),
          child: Text((n['content'] ?? '').toString(),
              style: const TextStyle(fontSize: 16, height: 1.45, color: _kInk)),
        ),
        const SizedBox(height: 16),
        _Btn('Got it', () => Navigator.pop(context, 'read'),
            kind: _BtnKind.black),
        const SizedBox(height: 10),
        _Btn('Reply to Coach',
            coachRef == null ? null : () => Navigator.pop(context, 'reply'),
            kind: _BtnKind.gray),
      ]),
    );
  }
}

// =============================================================================
// FOOD SCAN SHEET (client app): the live camera IS the sheet. Edge to edge, controls float over it.
// Private classes for the EnvisionDashboard custom widget file. Needs: import 'package:camera/camera.dart';
// and the training block (_envBanner, _showEnvSheet, _Btn).
// There is no meal-analysis backend in this project, so after a photo the client reviews / enters the
// numbers themselves ("Use Photo" -> Add meal). Nothing here claims to analyse the picture.
// =============================================================================
class _FullBleedCamera extends StatefulWidget {
  const _FullBleedCamera(
      {required this.onCaptured,
      required this.onGallery,
      this.onManual,
      required this.onClose});
  final void Function(String path) onCaptured;
  final VoidCallback onGallery;

  /// Food scanning only ("Enter manually"); other photos leave it out.
  final VoidCallback? onManual;
  final VoidCallback onClose;
  @override
  State<_FullBleedCamera> createState() => _FullBleedCameraState();
}

// Remembered across openings: the camera list (slow to read, especially on web) and the last preview shape,
// so the second open is instant and the photo review keeps the exact card size.
List<CameraDescription>? _scanCamsCache;
double _scanAspect = 4 / 3; // height / width of the portrait preview

/// The scan card: a rounded camera card anchored to the bottom, with the app still visible above it
/// (dimmed slightly). Tapping above the card closes it. The card takes the camera's own shape, so the
/// preview is never cropped or zoomed to fill a different frame.
class _ScanLayout extends StatelessWidget {
  const _ScanLayout(
      {required this.viewport, required this.onClose, this.aspect});
  final Widget viewport;
  final VoidCallback onClose;
  final double? aspect;
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final pad = mq.padding;
    return Stack(children: [
      Positioned.fill(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onClose,
          child: const ColoredBox(color: Color(0x40000000)),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: LayoutBuilder(builder: (ctx, box) {
          final w = box.maxWidth;
          // 65% of the screen, edge to edge, flush with the bottom.
          final h = mq.size.height * 0.65;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            width: w,
            height: h,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFF101010),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 24,
                    offset: Offset(0, 8))
              ],
            ),
            child: viewport,
          );
        }),
      ),
    ]);
  }
}

/// Four subtle white corner brackets.
class _ScanCorners extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = const Color(0xE6FFFFFF)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const l = 26.0, r = 14.0;
    void corner(Offset o, double dx, double dy) {
      final path = Path()
        ..moveTo(o.dx, o.dy + dy * l)
        ..lineTo(o.dx, o.dy + dy * r)
        ..arcToPoint(Offset(o.dx + dx * r, o.dy),
            radius: const Radius.circular(r), clockwise: dx * dy > 0)
        ..lineTo(o.dx + dx * l, o.dy);
      canvas.drawPath(path, p);
    }

    corner(Offset.zero, 1, 1);
    corner(Offset(s.width, 0), -1, 1);
    corner(Offset(0, s.height), 1, -1);
    corner(Offset(s.width, s.height), -1, -1);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

Widget _scanRound(IconData i, VoidCallback? f, String label,
        {double size = 46}) =>
    Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: f == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                f();
              },
        child: Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
                color: Color(0x8C000000), shape: BoxShape.circle),
            child: Icon(i,
                color: f == null ? Colors.white38 : Colors.white,
                size: size * 0.46)),
      ),
    );

Widget _scanPill(String text, VoidCallback f) => GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        f();
      },
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: const Color(0x8C000000),
            borderRadius: BorderRadius.circular(18)),
        child: Text(text,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white)),
      ),
    );

class _FullBleedCameraState extends State<_FullBleedCamera>
    with WidgetsBindingObserver {
  CameraController? _c;
  List<CameraDescription> _cams = [];
  CameraLensDirection _dir = CameraLensDirection.back;
  String? _err;
  bool _switching = false;
  bool _shooting = false;
  bool _flashOk = false;
  bool _flashOn = false;
  bool _ready = false; // drives the preview fade-in
  final _tools = ValueNotifier<bool>(
      false); // toolbar open/closed; never rebuilds the camera
  double _aspect = _scanAspect;
  double _zoom = 1;
  double _base = 1;
  double _minZ = 1;
  double _maxZ = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  bool get _hasFront =>
      _cams.any((c) => c.lensDirection == CameraLensDirection.front);
  bool get _hasBack =>
      _cams.any((c) => c.lensDirection == CameraLensDirection.back);

  /// The camera for a direction. For the back, prefer the standard wide-angle lens: iOS also lists
  /// ultra-wide / telephoto lenses as separate "back" cameras, which is what made switching look like zoom.
  CameraDescription? _pick(CameraLensDirection d) {
    final list = _cams.where((c) => c.lensDirection == d).toList();
    if (list.isEmpty) return null;
    if (d == CameraLensDirection.back) {
      for (final c in list) {
        final n = c.name.toLowerCase();
        if (n.endsWith(':0') ||
            (n.contains('back camera') &&
                !n.contains('ultra') &&
                !n.contains('tele'))) return c;
      }
      for (final c in list) {
        final n = c.name.toLowerCase();
        if (!n.contains('ultra') &&
            !n.contains('tele') &&
            !n.contains('dual') &&
            !n.contains('triple')) return c;
      }
    }
    return list.first;
  }

  String _camError(Object e) {
    final code = e is CameraException ? e.code.toLowerCase() : '';
    if (code.contains('denied') ||
        code.contains('access') ||
        code.contains('permission')) {
      return 'Camera access is off. Turn it on in Settings to scan meals, or pick a photo or enter the meal manually.';
    }
    return 'The camera is not available here. You can pick a photo or enter the meal manually.';
  }

  Future<void> _init() async {
    try {
      _cams = _scanCamsCache ?? await availableCameras();
      if (_cams.isEmpty) {
        if (mounted)
          setState(() => _err =
              'No camera is available here. You can pick a photo or enter the meal manually.');
        return;
      }
      _scanCamsCache = _cams;
      _dir = _hasBack ? CameraLensDirection.back : _cams.first.lensDirection;
      await _start();
    } catch (e) {
      _scanCamsCache = null;
      if (mounted) setState(() => _err = _camError(e));
    }
  }

  /// Opens the camera for [_dir], releasing the previous one first (on web this stops the old media stream
  /// before the new facingMode is requested).
  Future<void> _start() async {
    final desc = _pick(_dir);
    if (desc == null)
      throw CameraException('unavailable', 'No camera for this direction');
    final old = _c;
    if (mounted)
      setState(() {
        _c = null;
        _ready = false;
      });
    await old?.dispose();
    final c = CameraController(desc, ResolutionPreset.high,
        enableAudio: false, imageFormatGroup: ImageFormatGroup.jpeg);
    await c.initialize();
    var minZ = 1.0, maxZ = 1.0;
    try {
      minZ = await c.getMinZoomLevel();
      maxZ = await c.getMaxZoomLevel();
    } catch (_) {}
    // Always start at the lens's normal 1x view (clamped to what it supports).
    final normal = 1.0.clamp(minZ, maxZ).toDouble();
    try {
      await c.setZoomLevel(normal);
    } catch (_) {}
    var flash = false;
    if (desc.lensDirection == CameraLensDirection.back) {
      try {
        await c.setFlashMode(FlashMode.off);
        flash = true;
      } catch (_) {}
    }
    if (!mounted) {
      await c.dispose();
      return;
    }
    // Portrait shape of the stream, whichever way the platform reports it (web reports the real
    // orientation, native reports landscape), so the card matches it exactly.
    final ps = c.value.previewSize;
    final aspect = ps == null || ps.width <= 0 || ps.height <= 0
        ? _aspect
        : math.max(ps.width, ps.height) / math.min(ps.width, ps.height);
    _scanAspect = aspect;
    setState(() {
      _c = c;
      _err = null;
      _aspect = aspect;
      _minZ = minZ;
      _maxZ = maxZ;
      _zoom = normal;
      _flashOk = flash;
      _flashOn = false;
    });
    // Let the first frame land, then fade the preview in.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _c == c) setState(() => _ready = true);
    });
  }

  Future<void> _toggleFlash() async {
    final c = _c;
    if (c == null || !_flashOk || _switching) return;
    final on = !_flashOn;
    try {
      await c.setFlashMode(on ? FlashMode.always : FlashMode.off);
      if (mounted) setState(() => _flashOn = on);
    } catch (_) {
      if (mounted) setState(() => _flashOk = false);
    }
  }

  /// Strictly alternates front <-> back. Never cycles the camera list, never touches zoom as a substitute.
  Future<void> _flip() async {
    if (_switching || _shooting || !_hasFront || !_hasBack) return;
    final prev = _dir;
    setState(() {
      _switching = true;
      _dir = prev == CameraLensDirection.front
          ? CameraLensDirection.back
          : CameraLensDirection.front;
    });
    try {
      await _start();
    } catch (e) {
      _dir = prev;
      try {
        await _start();
      } catch (_) {
        if (mounted) setState(() => _err = _camError(e));
      }
    }
    if (mounted) setState(() => _switching = false);
  }

  Future<void> _shoot() async {
    final c = _c;
    if (c == null ||
        !c.value.isInitialized ||
        c.value.isTakingPicture ||
        _shooting ||
        _switching) return;
    _shooting = true;
    HapticFeedback.mediumImpact();
    try {
      final f = await c.takePicture();
      widget.onCaptured(f.path);
    } catch (_) {
      if (mounted)
        _envBanner(context, 'error', 'Could not take the photo',
            message: 'Try again, or pick one from your gallery.');
    }
    _shooting = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Release the camera whenever the app leaves the foreground; reopen it on return.
    if (s == AppLifecycleState.inactive || s == AppLifecycleState.paused) {
      final c = _c;
      if (c == null) return;
      _c = null;
      _ready = false;
      c.dispose();
      if (mounted) setState(() {});
    } else if (s == AppLifecycleState.resumed &&
        _c == null &&
        _err == null &&
        _cams.isNotEmpty &&
        !_switching) {
      _start().catchError((e) {
        if (mounted) setState(() => _err = _camError(e));
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tools.dispose();
    final c = _c;
    _c = null;
    c?.dispose();
    super.dispose();
  }

  Widget _preview() {
    final c = _c;
    if (_err != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.no_photography_outlined,
                size: 40, color: Colors.white70),
            const SizedBox(height: 12),
            Text(_err!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 15, height: 1.35, color: Colors.white)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                setState(() => _err = null);
                _init();
              },
              child: const Text('Try again',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFF6500))),
            ),
          ]),
        ),
      );
    }
    if (c == null || !c.value.isInitialized) return const SizedBox.expand();
    // The raw preview in a box of the stream's own portrait shape. The card has that same shape, so this
    // shows the full camera view (no extra crop, no zoom); cover only trims if the card had to be capped.
    final child = FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
            width: 1000, height: 1000 * _aspect, child: c.buildPreview()));
    return AnimatedOpacity(
        opacity: _ready ? 1 : 0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
        child: SizedBox.expand(child: child));
  }

  Widget _toolbar() => ValueListenableBuilder<bool>(
        valueListenable: _tools,
        builder: (ctx, open, _) {
          final items = <Widget>[
            if (widget.onManual != null)
              _scanRound(Icons.edit_note_rounded, () {
                _tools.value = false;
                widget.onManual!();
              }, 'Enter manually'),
            if (_flashOk)
              _scanRound(
                  _flashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                  _toggleFlash,
                  _flashOn
                      ? 'Flash on, tap to turn off'
                      : 'Flash off, tap to turn on'),
            if (_hasFront && _hasBack)
              _scanRound(
                  Icons.flip_camera_ios_outlined,
                  _switching ? null : _flip,
                  'Switch between front and back camera'),
          ];
          return Column(mainAxisSize: MainAxisSize.min, children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              alignment: Alignment.bottomCenter,
              child: open
                  ? Column(mainAxisSize: MainAxisSize.min, children: [
                      for (var i = 0; i < items.length; i++)
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: Duration(
                              milliseconds: 200 + 60 * (items.length - i)),
                          curve: Curves.easeOutBack,
                          builder: (_, t, child) => Opacity(
                              opacity: t.clamp(0.0, 1.0),
                              child: Transform.scale(
                                  scale: 0.6 + 0.4 * t, child: child)),
                          child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: items[i]),
                        ),
                    ])
                  : const SizedBox(width: 46),
            ),
            _scanRound(
                open ? Icons.close_rounded : Icons.more_horiz_rounded,
                () => _tools.value = !open,
                open ? 'Close camera options' : 'More camera options'),
          ]);
        },
      );

  @override
  Widget build(BuildContext context) {
    final canShoot = _c != null && _ready && !_switching && _err == null;
    return _ScanLayout(
      onClose: widget.onClose,
      aspect: _aspect,
      viewport: Stack(fit: StackFit.expand, children: [
        GestureDetector(
          onScaleStart: (_) => _base = _zoom,
          onScaleUpdate: (d) {
            // Pinch zoom only; independent of switching and flash.
            final cc = _c;
            if (cc == null ||
                !cc.value.isInitialized ||
                _switching ||
                d.pointerCount < 2) return;
            final z = (_base * d.scale).clamp(_minZ, _maxZ).toDouble();
            if ((z - _zoom).abs() < 0.01) return;
            _zoom = z;
            cc.setZoomLevel(z).catchError((_) {});
          },
          child: _preview(),
        ),
        Positioned(
          top: 14,
          left: 14,
          right: 14,
          child: Row(children: [
            const Spacer(),
            _scanRound(Icons.close_rounded, widget.onClose, 'Close camera',
                size: 38),
          ]),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 18 + MediaQuery.of(context).padding.bottom,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            _scanRound(Icons.photo_library_outlined, widget.onGallery,
                'Choose from gallery'),
            Expanded(
              child: Center(
                child: Semantics(
                  button: true,
                  label: 'Take photo',
                  child: GestureDetector(
                    onTap: canShoot ? _shoot : null,
                    child: AnimatedOpacity(
                      opacity: canShoot ? 1 : 0.5,
                      duration: const Duration(milliseconds: 200),
                      child: Container(
                        width: 74,
                        height: 74,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0x33FFFFFF),
                            border: Border.all(
                                color: const Color(0xCCFFFFFF), width: 2)),
                        child: Container(
                            decoration: const BoxDecoration(
                                color: Colors.white, shape: BoxShape.circle)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_err == null) _toolbar() else const SizedBox(width: 46),
          ]),
        ),
      ]),
    );
  }
}

Future<void> _openFoodSheet(BuildContext context, DateTime day) async {
  // Full-screen, immersive presentation (fade + slight rise, 280ms). Not opaque, so the review step can
  // still sit as a sheet over the dashboard; the camera itself paints solid black edge to edge.
  final result = await Navigator.of(context, rootNavigator: true)
      .push<String>(PageRouteBuilder<String>(
    opaque: false,
    barrierDismissible: false,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (ctx, a, b) => _FoodSheet(day: day),
    transitionsBuilder: (ctx, a, b, child) {
      final t = CurvedAnimation(
          parent: a,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic);
      return FadeTransition(
          opacity: t,
          child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.04), end: Offset.zero)
                  .animate(t),
              child: child));
    },
  ));
  if (result == 'queued' && context.mounted) {
    _envBanner(context, 'info', 'Saved on this device',
        message: 'It syncs to your coach when you’re back online.');
  } else if (result == 'logged' && context.mounted)
    _envBanner(context, 'success', 'Meal logged',
        message: 'It is on your day now.');
}

class _FoodSheet extends StatefulWidget {
  const _FoodSheet({required this.day});
  final DateTime day;
  @override
  State<_FoodSheet> createState() => _FoodSheetState();
}

class _FoodSheetState extends State<_FoodSheet> {
  String _mode = 'camera';
  XFile? _shot;
  bool _fromGallery = false;
  bool _saving = false;
  String? _err;
  DocumentReference? _mealDoc; // this meal’s log id, kept across retries
  String? _mealUploaded; // Storage path already uploaded for this meal
  Uint8List? _bytes; // the photo being analysed and saved
  final _name = TextEditingController();
  final _cal = TextEditingController();
  final _p = TextEditingController();
  final _cb = TextEditingController();
  final _f = TextEditingController();
  static const _orange = Color(0xFFF26B1D);

  @override
  void dispose() {
    _name.dispose();
    _cal.dispose();
    _p.dispose();
    _cb.dispose();
    _f.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _shot != null ||
      _name.text.isNotEmpty ||
      _cal.text.isNotEmpty ||
      _p.text.isNotEmpty ||
      _cb.text.isNotEmpty ||
      _f.text.isNotEmpty;

  Future<void> _pick() async {
    try {
      final f = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          imageQuality: 85,
          maxWidth: 1600,
          maxHeight: 1600);
      if (f != null && mounted) {
        setState(() {
          _shot = f;
          _fromGallery = true;
          _mode = 'photo';
        });
      }
    } catch (_) {
      if (mounted)
        _envBanner(context, 'warning', 'Could not open your gallery',
            message:
                'Check photo access in Settings, or enter the meal manually.');
    }
  }

  Future<void> _close() async {
    if (_mode == 'camera' || !_dirty) {
      Navigator.pop(context);
      return;
    }
    final ok = await _showEnvSheet<bool>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Discard this meal?',
                textAlign: TextAlign.center, style: _serif(26)),
            const SizedBox(height: 8),
            Text(
                _shot != null
                    ? 'Your photo and anything you entered will be lost.'
                    : 'What you entered will be lost.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: _kGray)),
            const SizedBox(height: 18),
            _Btn('Keep Editing', () => Navigator.pop(c, false), height: 56),
            const SizedBox(height: 10),
            _Btn('Discard', () => Navigator.pop(c, true),
                kind: _BtnKind.gray, height: 56),
          ]),
      maxHeight: 0.6,
    );
    if (ok == true && mounted) Navigator.pop(context);
  }

  /// Manual logging: search foods, pick servings, build the meal (works offline). Closes the camera when done.
  Future<void> _manualFlow() async {
    final r = await _openAddMeal(context, widget.day);
    if (r != null && r != 'discarded' && mounted) Navigator.pop(context, r);
  }

  /// Uploads this meal's photo once (fixed path per meal) and returns its Storage path, or '' without one.
  Future<String> _uploadMealPhoto(String uid, DocumentReference doc) async {
    final shot = _shot;
    if (shot == null) return '';
    final bytes = _bytes ?? await shot.readAsBytes();
    final png = bytes.length > 3 && bytes[0] == 0x89 && bytes[1] == 0x50;
    final path = 'meal_photos/${uid}/${doc.id}.${png ? 'png' : 'jpg'}';
    if (_mealUploaded == path) return path;
    if (bytes.length > 9 * 1024 * 1024) throw 'photo-too-large';
    await FirebaseStorage.instance
        .ref(path)
        .putData(
            bytes,
            SettableMetadata(
                contentType: png ? 'image/png' : 'image/jpeg',
                cacheControl: 'private, max-age=31536000'))
        .timeout(const Duration(seconds: 20));
    _mealUploaded = path;
    return path;
  }

  /// Writes this meal's food log. One fixed doc id per meal, so a retried save never adds a second log.
  Future<void> _writeMeal(
      Map<String, dynamic> fields, DateTime loggedAt) async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) throw 'signed-out';
    final db = FirebaseFirestore.instance;
    final ref = db.collection('users').doc(u.uid);
    final doc = _mealDoc ??= db.collection('food_logs').doc();
    // Offline the photo can't upload; the meal still saves (without it) and syncs later.
    var path = '';
    var dropped = false;
    try {
      path = await _uploadMealPhoto(u.uid, doc);
    } catch (e) {
      if (e == 'photo-too-large') rethrow;
      dropped = true;
    }
    final synced = await _queued(doc.set({
      ...fields,
      'client': ref,
      'created_by': ref,
      'image_url': '',
      'image_path': path,
      'logged_at': Timestamp.fromDate(loggedAt),
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    }));
    if (!mounted) return;
    if (dropped) {
      _envBanner(context, 'info', 'Meal saved without its photo',
          message: 'The photo couldn’t upload. Your meal is logged.');
    } else if (!synced) {
      _envBanner(context, 'info', 'Saved on this device',
          message: 'It syncs when you’re back online.');
    }
  }

  /// Save from the scan result page. Throws on failure so the page keeps every edit.
  Future<void> _saveScanned(_MealDraft d) async {
    await _writeMeal(d.toDoc(source: 'scan'), d.loggedAt);
    if (mounted) Navigator.pop(context, 'logged');
  }

  /// Calls the mealScanApi callable over HTTPS (callable protocol: {data} in, {result} or {error} out),
  /// signed in as the client. Errors come back as "[STATUS] message" for the page to show.
  Future<Map<String, dynamic>> _scanApi(Map<String, dynamic> data) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) throw '[UNAUTHENTICATED] Please sign in again.';
    final res = await http
        .post(
          Uri.parse(
              'https://us-central1-envision-8wd5is.cloudfunctions.net/mealScanApi'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token'
          },
          body: jsonEncode({'data': data}),
        )
        .timeout(const Duration(seconds: 75));
    dynamic body;
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      throw '[UNAVAILABLE] The meal scanner is busy. Try again, or enter the meal manually.';
    }
    if (body is Map && body['error'] is Map) {
      final e = body['error'] as Map;
      throw '[${e['status'] ?? 'ERROR'}] ${e['message'] ?? 'Request failed.'}';
    }
    final r = body is Map ? body['result'] : null;
    return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _name.text.trim();
    final cal = int.tryParse(_cal.text.trim());
    if (name.isEmpty || cal == null) {
      setState(() => _err = 'Add a name and calories.');
      return;
    }
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) {
      setState(() => _err = 'Please sign in again.');
      return;
    }
    setState(() {
      _saving = true;
      _err = null;
    });
    try {
      final now = DateTime.now();
      final at = DateTime(widget.day.year, widget.day.month, widget.day.day,
          now.hour, now.minute);
      await _writeMeal({
        'description': name,
        'meal_type': _mealTypeFor(at),
        'calories': cal,
        'protein': int.tryParse(_p.text.trim()) ?? 0,
        'carbs': int.tryParse(_cb.text.trim()) ?? 0,
        'fat': int.tryParse(_f.text.trim()) ?? 0,
        'servings': 1,
        'source': 'manual',
        'ai_estimated': false,
      }, at);
      if (mounted) Navigator.pop(context, 'logged');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _err = 'Could not save. Try again.';
      });
      _envBanner(context, 'error', 'Meal not saved',
          message: 'Your entries are still here.',
          actionLabel: 'Retry',
          onAction: _save);
    }
  }

  Widget _fld(String label, TextEditingController c, bool num) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          keyboardType: num ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(
              labelText: label,
              filled: true,
              fillColor: const Color(0xFFF5F5F5),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none)),
        ),
      );

  Widget _photo() {
    // Same card and size as the camera, so the shot stays exactly where it was taken.
    return _ScanLayout(
      onClose: _close,
      viewport: Stack(fit: StackFit.expand, children: [
        FutureBuilder<List<int>>(
          future: _shot!.readAsBytes(),
          builder: (c, s) => s.hasData
              ? Image.memory(Uint8List.fromList(s.data!),
                  fit: BoxFit.cover, gaplessPlayback: true)
              : const Center(child: CircularProgressIndicator(color: _orange)),
        ),
        Positioned(
          top: 14,
          right: 14,
          child: _scanRound(Icons.close_rounded, _close, 'Close', size: 38),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 18 + MediaQuery.of(context).padding.bottom,
          child: Row(children: [
            Expanded(
                child:
                    _scanPill(_fromGallery ? 'Choose another' : 'Retake', () {
              _fromGallery ? _pick() : setState(() => _mode = 'camera');
            })),
            const SizedBox(width: 12),
            Expanded(
                child: _Btn('Use Photo', () async {
              HapticFeedback.lightImpact();
              final shot = _shot;
              if (shot == null) return;
              final b = await shot.readAsBytes();
              if (!mounted) return;
              setState(() {
                _bytes = b;
                _mealUploaded =
                    null; // a new photo is uploaded on save, even after a failed save
                _mode = 'result';
              });
            }, kind: _BtnKind.orange, height: 46)),
          ]),
        ),
      ]),
    );
  }

  Widget _review() {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Column(children: [
      Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.only(top: 10, bottom: 6),
          decoration: BoxDecoration(
              color: const Color(0xFFD9D9DE),
              borderRadius: BorderRadius.circular(4))),
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
        child: Row(children: [
          IconButton(
              onPressed: () =>
                  setState(() => _mode = _shot != null ? 'photo' : 'camera'),
              icon: const Icon(Icons.arrow_back, color: _kInk),
              tooltip: 'Back'),
          Expanded(child: Text('Add meal', style: _serif(24))),
          GestureDetector(
              onTap: _close,
              child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                      color: Color(0xFFF0F0F0), shape: BoxShape.circle),
                  child: const Icon(Icons.close, size: 20))),
        ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_shot != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 140,
                    child: FutureBuilder<List<int>>(
                      future: _shot!.readAsBytes(),
                      builder: (c, s) => s.hasData
                          ? Image.memory(Uint8List.fromList(s.data!),
                              fit: BoxFit.cover, width: double.infinity)
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            _fld('Meal name', _name, false),
            _fld('Calories', _cal, true),
            Row(children: [
              Expanded(child: _fld('Protein (g)', _p, true)),
              const SizedBox(width: 10),
              Expanded(child: _fld('Carbs (g)', _cb, true)),
              const SizedBox(width: 10),
              Expanded(child: _fld('Fat (g)', _f, true)),
            ]),
            if (_err != null)
              Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(_err!,
                      style: const TextStyle(
                          color: Colors.red, fontWeight: FontWeight.w600))),
          ]),
        ),
      ),
      Container(
        padding: EdgeInsets.fromLTRB(20, 10, 20,
            MediaQuery.of(context).viewInsets.bottom > 0 ? 10 : bottom + 12),
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: _kLine))),
        child: _Btn(
            _saving ? 'Saving\u2026' : 'Add Meal', _saving ? null : _save,
            kind: _BtnKind.orange, height: 56),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final h = math.min(mq.size.height * 0.94,
        mq.size.height - mq.viewInsets.bottom - mq.padding.top - 6);
    Widget body;
    if (_mode == 'camera') {
      body = _FullBleedCamera(
          onCaptured: (p) => setState(() {
                _shot = XFile(p);
                _fromGallery = false;
                _mode = 'photo';
              }),
          onGallery: _pick,
          onManual: _manualFlow,
          onClose: _close);
    } else if (_mode == 'result' && _bytes != null) {
      body = _MealResultPage(
          photo: _bytes!,
          mimeType:
              _bytes!.length > 3 && _bytes![0] == 0x89 && _bytes![1] == 0x50
                  ? 'image/png'
                  : 'image/jpeg',
          day: widget.day,
          api: _scanApi,
          onSave: _saveScanned,
          onBack: () => setState(() => _mode = 'photo'),
          onManual: _manualFlow,
          onClose: _close);
    } else if (_mode == 'photo' && _shot != null) {
      body = _photo();
    } else {
      body = _review();
    }
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) _close();
      },
      child: _mode == 'review'
          ? ColoredBox(
              color: const Color(0x96000000),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
                  child: Container(
                    height: h,
                    clipBehavior: Clip.antiAlias,
                    decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(28))),
                    child: Material(color: Colors.transparent, child: body),
                  ),
                ),
              ),
            )
          : Material(color: Colors.transparent, child: body),
    );
  }
}

// =============================================================================
// PROFILE SCREEN (client app). Opened from the avatar at the top right of the dashboard.
// Every row reflects real app state: workouts logged (workout_sessions), meals logged (food_logs),
// progress photos, the client's goals, coach notes and coach. Nothing here is a placeholder.
// =============================================================================
class _ProfileAvatar extends StatefulWidget {
  const _ProfileAvatar(
      {required this.url,
      required this.name,
      this.size = 48,
      this.dark = false});
  final String url;
  final String name;
  final double size;
  final bool dark;
  @override
  State<_ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<_ProfileAvatar> {
  String _resolved = '';
  int _tries = 0;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant _ProfileAvatar old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) {
      _tries = 0;
      _resolve();
    }
  }

  /// Accepts a normal https URL as-is; a gs:// link or a bare Storage path is turned into a download URL first.
  Future<void> _resolve() async {
    final u = widget.url.trim();
    if (u.isEmpty || u.startsWith('http')) {
      if (mounted) setState(() => _resolved = u);
      return;
    }
    if (mounted) setState(() => _resolved = '');
    try {
      final ref = u.startsWith('gs://')
          ? FirebaseStorage.instance.refFromURL(u)
          : FirebaseStorage.instance.ref(u);
      final url = await ref.getDownloadURL();
      if (mounted && widget.url.trim() == u) setState(() => _resolved = url);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final initial =
        widget.name.trim().isEmpty ? '' : widget.name.trim()[0].toUpperCase();
    final fallback = Center(
        child: initial.isEmpty
            ? Icon(Icons.person, color: Colors.white, size: size * 0.5)
            : Text(initial,
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: size * 0.42)));
    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: const Color(0xFF3A2A20),
        child: _resolved.isEmpty
            ? fallback
            : Image.network(
                _resolved,
                key: ValueKey(_resolved),
                width: size,
                height: size,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                loadingBuilder: (c, child, p) => p == null ? child : fallback,
                errorBuilder: (_, __, ___) {
                  // one quiet retry (a just-uploaded file can take a moment to be served)
                  if (_tries < 2) {
                    _tries++;
                    Future.delayed(const Duration(seconds: 2), () {
                      if (mounted)
                        setState(() => _resolved =
                            '${_resolved.split('#r').first}#r$_tries');
                    });
                  }
                  return fallback;
                },
              ),
      ),
    );
  }
}

/// Daily nutrition goal editor. Pops {calories, protein, carbs, fat} (whole numbers).
class _GoalSheet extends StatefulWidget {
  const _GoalSheet(
      {required this.calories,
      required this.protein,
      required this.carbs,
      required this.fat});
  final int calories, protein, carbs, fat;
  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<_GoalSheet> {
  late final TextEditingController _cal = TextEditingController(
      text: widget.calories > 0 ? '${widget.calories}' : '');
  late final TextEditingController _p = TextEditingController(
      text: widget.protein > 0 ? '${widget.protein}' : '');
  late final TextEditingController _c =
      TextEditingController(text: widget.carbs > 0 ? '${widget.carbs}' : '');
  late final TextEditingController _f =
      TextEditingController(text: widget.fat > 0 ? '${widget.fat}' : '');
  String? _err;

  @override
  void dispose() {
    _cal.dispose();
    _p.dispose();
    _c.dispose();
    _f.dispose();
    super.dispose();
  }

  int _v(TextEditingController c) =>
      int.tryParse(c.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  void _save() {
    final cal = _v(_cal);
    if (cal < 500 || cal > 10000) {
      setState(() => _err = 'Enter calories between 500 and 10,000.');
      return;
    }
    Navigator.of(context).pop(<String, int>{
      'calories': cal,
      'protein': _v(_p),
      'carbs': _v(_c),
      'fat': _v(_f)
    });
  }

  Widget _field(String label, TextEditingController c, String unit,
      {bool big = false}) {
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: _kGray)),
        const SizedBox(height: 6),
        TextField(
          controller: c,
          keyboardType: TextInputType.number,
          maxLength: 5,
          onChanged: (_) => setState(() => _err = null),
          style: TextStyle(
              fontSize: big ? 24 : 18,
              fontWeight: FontWeight.w700,
              color: _kInk),
          decoration: InputDecoration(
            suffixText: unit,
            counterText: '',
            isDense: true,
            filled: true,
            fillColor: _kSubtle,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFEBEBED))),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFEBEBED))),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _kOrange, width: 2)),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 150),
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                      child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                              color: const Color(0xFFD9D9DE),
                              borderRadius: BorderRadius.circular(2)))),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(
                        child: Text('Daily nutrition goal', style: _serif(24))),
                    GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(Icons.close, color: _kGray))),
                  ]),
                  const SizedBox(height: 4),
                  const Text('Your target for every day until you change it.',
                      style: TextStyle(fontSize: 14, color: _kGray)),
                  const SizedBox(height: 16),
                  Row(children: [_field('Calories', _cal, 'kcal', big: true)]),
                  const SizedBox(height: 12),
                  Row(children: [
                    _field('Protein', _p, 'g'),
                    const SizedBox(width: 10),
                    _field('Carbs', _c, 'g'),
                    const SizedBox(width: 10),
                    _field('Fat', _f, 'g')
                  ]),
                  if (_err != null)
                    Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(_err!,
                            style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFFD32F2F),
                                fontWeight: FontWeight.w600))),
                  const SizedBox(height: 18),
                  GestureDetector(
                    onTap: _save,
                    child: Container(
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: _kOrange,
                          borderRadius: BorderRadius.circular(27)),
                      child: const Text('Save goal',
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                    ),
                  ),
                ]),
          ),
        ),
      ),
    );
  }
}

// ---------------- Profile (2026-12-10) ----------------
// Compact profile, My Coach, Account, Legal & Support, Log out. All data comes from the dashboard's live state.

/// Published legal / support pages. Empty until they are live: the rows then say so instead of opening a page.
const String _kPrivacyUrl = '';
const String _kTermsUrl = '';
const String _kSupportUrl = '';

/// App version label. Empty hides it; the custom widget can't read the build version without package_info_plus.
const String _kAppVersion = '';

class _ProfileScreen extends StatefulWidget {
  const _ProfileScreen({
    required this.user,
    required this.email,
    required this.providers,
    required this.coachName,
    required this.coachPhoto,
    required this.hasCoach,
    required this.goalLabel,
    required this.weightGoalLabel,
    required this.onCoach,
    required this.onNutritionGoals,
    required this.onWeightGoal,
    this.onEstimate,
    required this.units,
    required this.onUnits,
    required this.share,
    required this.onShare,
    required this.loadShare,
    required this.onLogout,
    required this.listen,
    this.onRestartSignup,
  });
  final Map<String, dynamic> Function() user;
  final String email;
  final List<String> providers;
  final String coachName, coachPhoto;
  final bool hasCoach;
  final String Function() goalLabel, weightGoalLabel;
  final Future Function()? onCoach;
  final Future<void> Function(BuildContext) onNutritionGoals, onWeightGoal;
  final Future<void> Function(BuildContext)? onEstimate;
  final (String, String) Function() units;
  final Future<void> Function(String, String) onUnits;
  final bool? Function() share;
  final Future<bool> Function(bool) onShare;
  final Future<void> Function() loadShare;
  final Future<bool> Function() onLogout;
  final Listenable listen;
  final Future Function()? onRestartSignup;
  @override
  State<_ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<_ProfileScreen> {
  bool _loggingOut = false;

  @override
  void initState() {
    super.initState();
    widget.listen.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.listen.removeListener(_changed);
    super.dispose();
  }

  Future<void> _push(Widget w) => Navigator.of(context).push(CupertinoPageRoute(
      builder: (_) => DefaultTextStyle.merge(
          style: const TextStyle(fontFamily: 'Geist'), child: w)));

  Future<void> _logout() async {
    if (_loggingOut) return;
    final ok = await _showEnvSheet<bool>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Log out?'),
            const SizedBox(height: 4),
            const Text('Everything you’ve logged stays saved to your account.',
                style: TextStyle(fontSize: 15.5, height: 1.4, color: _kGray)),
            const SizedBox(height: 18),
            _Btn('Log out', () => Navigator.pop(c, true),
                kind: _BtnKind.orange, height: 54),
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                style: TextButton.styleFrom(
                    foregroundColor: _kGray, minimumSize: const Size(44, 50)),
                child: const Text('Cancel',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          ]),
      maxHeight: 0.6,
    );
    if (ok != true || !mounted) return;
    setState(() => _loggingOut = true);
    final done = await widget.onLogout();
    if (!mounted) return;
    if (!done) {
      setState(() => _loggingOut = false);
      _envBanner(context, 'error', 'Could not log out',
          message: 'Check your connection and try again.');
    }
  }

  Future<void> _goals() async {
    final v = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Goals'),
            const SizedBox(height: 4),
            _SettingsRow(
                Icons.restaurant_outlined,
                'Nutrition',
                widget.goalLabel().isEmpty
                    ? 'Set your goals'
                    : widget.goalLabel(),
                () => Navigator.pop(c, 'n')),
            if (widget.onEstimate != null)
              _SettingsRow(
                  Icons.calculate_outlined,
                  'Estimate my calories',
                  'From your body, activity and goal',
                  () => Navigator.pop(c, 'e')),
            _SettingsRow(
                Icons.monitor_weight_outlined,
                'Weight goal',
                widget.weightGoalLabel().isEmpty
                    ? 'Not set'
                    : widget.weightGoalLabel(),
                () => Navigator.pop(c, 'w'),
                divider: false),
          ]),
      maxHeight: 0.6,
    );
    if (!mounted || v == null) return;
    if (v == 'n') await widget.onNutritionGoals(context);
    if (v == 'e') await widget.onEstimate?.call(context);
    if (v == 'w') await widget.onWeightGoal(context);
  }

  Future<void> _link(String url, String title) async {
    if (url.isEmpty) {
      await _showEnvSheet<void>(
        context,
        (c) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHead(c, title),
              const SizedBox(height: 6),
              const Text('This page isn’t published yet.',
                  style: TextStyle(fontSize: 15.5, height: 1.4, color: _kGray)),
              const SizedBox(height: 16),
            ]),
        maxHeight: 0.5,
      );
      return;
    }
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);
    } catch (_) {
      if (mounted) _envBanner(context, 'error', 'Couldn’t open $title');
    }
  }

  Future<void> _connectCoach() => _showEnvSheet<void>(
        context,
        (c) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHead(c, 'Connect with a coach'),
              const SizedBox(height: 6),
              const Text(
                  'Ask your coach for their invite code. Coaches connect with you through the code they send.',
                  style: TextStyle(fontSize: 15.5, height: 1.4, color: _kGray)),
              const SizedBox(height: 16),
            ]),
        maxHeight: 0.5,
      );

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final u = widget.user();
    final name = (u['display_name'] ?? '').toString().trim();
    final photo = (u['photo_url'] ?? '').toString();
    final goal = widget.goalLabel();
    Widget section(String t) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 4),
        child: Semantics(header: true, child: Text(t, style: _serif(26))));
    const divider = Padding(
        padding: EdgeInsets.only(top: 18),
        child: Divider(height: 1, color: _kLine));
    void edit() =>
        _push(_EditProfileScreen(user: widget.user, listen: widget.listen));
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(children: [
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      tooltip: 'Back',
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                      icon: const Icon(Icons.chevron_left_rounded,
                          size: 32, color: _kInk),
                      constraints:
                          const BoxConstraints(minWidth: 44, minHeight: 44)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Semantics(
                        header: true,
                        child: Text('Profile', style: _serif(32))),
                  ),
                ]),
                const SizedBox(height: 20),
                Row(children: [
                  Semantics(
                    button: true,
                    label: 'Edit profile photo',
                    excludeSemantics: true,
                    onTap: edit,
                    child: GestureDetector(
                        onTap: edit,
                        child:
                            _ProfileAvatar(url: photo, name: name, size: 84)),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name.isEmpty ? 'Your name' : name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 23,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: _kInk)),
                          const SizedBox(height: 2),
                          Text(
                              widget.hasCoach && widget.coachName.isNotEmpty
                                  ? 'Client $_kDot Coached by ${widget.coachName}'
                                  : 'Client',
                              maxLines: 2,
                              style: const TextStyle(
                                  fontSize: 15.5, color: _kGray)),
                          Semantics(
                            button: true,
                            label: 'Edit profile',
                            excludeSemantics: true,
                            onTap: edit,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: edit,
                              child: const SizedBox(
                                height: 40,
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text('Edit profile',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: _kOrange)),
                                      ),
                                      Icon(Icons.chevron_right_rounded,
                                          size: 22, color: _kOrange),
                                    ]),
                              ),
                            ),
                          ),
                        ]),
                  ),
                ]),
                divider,
                section('My Coach'),
                if (widget.hasCoach)
                  Semantics(
                    button: true,
                    label: 'Your coach, ${widget.coachName}',
                    excludeSemantics: true,
                    onTap:
                        widget.onCoach == null ? null : () => widget.onCoach!(),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onCoach == null
                          ? null
                          : () => widget.onCoach!(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(children: [
                          _ProfileAvatar(
                              url: widget.coachPhoto,
                              name: widget.coachName,
                              size: 48),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      widget.coachName.isEmpty
                                          ? 'Your coach'
                                          : widget.coachName,
                                      style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w600,
                                          color: _kInk)),
                                  const Text('Your coach',
                                      style: TextStyle(
                                          fontSize: 14.5, color: _kGray)),
                                ]),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              size: 24, color: _kInk),
                        ]),
                      ),
                    ),
                  )
                else
                  _SettingsRow(
                      Icons.person_add_alt_1_outlined,
                      'Connect with a coach',
                      'Use the invite code your coach sends you.',
                      _connectCoach,
                      divider: false),
                divider,
                section('Account'),
                _SettingsRow(
                    Icons.person_outline,
                    'Personal Information',
                    'Name, email and account details',
                    () => _push(_PersonalInfoScreen(
                        user: widget.user,
                        email: widget.email,
                        providers: widget.providers,
                        onEdit: edit,
                        onRestartSignup: widget.onRestartSignup))),
                _SettingsRow(Icons.track_changes, 'Goals',
                    goal.isEmpty ? 'Set your goals' : goal, _goals),
                _SettingsRow(
                    Icons.tune_rounded, 'Preferences', 'Units and privacy', () {
                  widget.loadShare();
                  _push(_PreferencesScreen(
                      units: widget.units,
                      onUnits: widget.onUnits,
                      hasCoach: widget.hasCoach,
                      share: widget.share,
                      onShare: widget.onShare,
                      listen: widget.listen));
                }, divider: false),
                divider,
                section('Legal & Support'),
                _SettingsRow(
                    Icons.verified_user_outlined,
                    'Privacy Policy',
                    'How we collect, use and protect your data',
                    () => _link(_kPrivacyUrl, 'Privacy Policy')),
                _SettingsRow(
                    Icons.description_outlined,
                    'Terms of Service',
                    'Our terms for using Envision',
                    () => _link(_kTermsUrl, 'Terms of Service')),
                _SettingsRow(
                    Icons.help_outline_rounded,
                    'Help & Support',
                    'Get help, report an issue or contact us',
                    () => _link(_kSupportUrl, 'Help & Support'),
                    divider: false),
              ]),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 28, 20, mq.padding.bottom + 14),
              child: Column(children: [
                const Spacer(),
                _Btn(_loggingOut ? 'Logging out…' : 'Log out',
                    _loggingOut ? null : _logout,
                    kind: _BtnKind.orange, height: 54),
                if (_kAppVersion.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('Envision v$_kAppVersion',
                        style: TextStyle(fontSize: 13.5, color: _kGray)),
                  ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

Widget _pageHead(BuildContext context, String title) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(children: [
        IconButton(
            onPressed: () => Navigator.pop(context),
            tooltip: 'Back',
            padding: EdgeInsets.zero,
            alignment: Alignment.centerLeft,
            icon:
                const Icon(Icons.chevron_left_rounded, size: 32, color: _kInk),
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44)),
        const SizedBox(width: 4),
        Expanded(
            child:
                Semantics(header: true, child: Text(title, style: _serif(30)))),
      ]),
    );

class _EditProfileScreen extends StatefulWidget {
  const _EditProfileScreen({required this.user, required this.listen});
  final Map<String, dynamic> Function() user;
  final Listenable listen;
  @override
  State<_EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<_EditProfileScreen> {
  late final TextEditingController _name = TextEditingController(
      text: (widget.user()['display_name'] ?? '').toString().trim());
  late String _photo = (widget.user()['photo_url'] ?? '').toString();
  bool _busy = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _changePhoto() async {
    if (_busy) return;
    final v = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Profile photo'),
            const SizedBox(height: 4),
            _SettingsRow(Icons.photo_camera_outlined, 'Take photo', '',
                () => Navigator.pop(c, 'cam')),
            _SettingsRow(Icons.photo_library_outlined, 'Choose from library',
                '', () => Navigator.pop(c, 'lib'),
                divider: _photo.isNotEmpty),
            if (_photo.isNotEmpty)
              _SettingsRow(Icons.delete_outline, 'Remove photo', '',
                  () => Navigator.pop(c, 'rm'),
                  divider: false,
                  color: const Color(0xFFD32F2F),
                  chevron: false),
          ]),
      maxHeight: 0.6,
    );
    if (v == null || !mounted) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final me = FirebaseFirestore.instance.collection('users').doc(uid);
    if (v == 'rm') {
      setState(() => _photo = '');
      try {
        await _queued(me.update({'photo_url': ''}));
      } catch (_) {}
      return;
    }
    final b =
        v == 'cam' ? await _cameraBytes(context) : await _libraryBytes(context);
    if (b == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final ref = FirebaseStorage.instance.ref(
          'users/$uid/profile_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref
          .putData(b, SettableMetadata(contentType: 'image/jpeg'))
          .timeout(const Duration(seconds: 40));
      final url = await ref.getDownloadURL();
      await _queued(me.update({'photo_url': url}));
      if (mounted) setState(() => _photo = url);
    } catch (_) {
      if (mounted) {
        _envBanner(context, 'error', 'Could not update your photo',
            message: 'Check your connection and try again.');
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _save() async {
    final n = _name.text.trim();
    if (n.isEmpty || _saving) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() => _saving = true);
    try {
      await _queued(FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'display_name': n}));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _envBanner(context, 'error', 'Profile not saved',
          message: 'Check your connection and try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              20, 4, 20, mq.viewInsets.bottom > 0 ? 10 : 14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _pageHead(context, 'Edit profile'),
            Expanded(
              child: ListView(children: [
                Center(
                  child: Stack(alignment: Alignment.center, children: [
                    _ProfileAvatar(url: _photo, name: _name.text, size: 96),
                    if (_busy)
                      const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                              color: _kOrange, strokeWidth: 2)),
                  ]),
                ),
                Center(
                  child: TextButton(
                      onPressed: _busy ? null : _changePhoto,
                      style: TextButton.styleFrom(
                          foregroundColor: _kOrange,
                          minimumSize: const Size(44, 44)),
                      child: const Text('Change photo',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600))),
                ),
                const SizedBox(height: 18),
                const Text('Name',
                    style: TextStyle(fontSize: 14.5, color: _kGray)),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 18, color: _kInk),
                  decoration: const InputDecoration(
                      enabledBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: Color(0xFFE2E2E6))),
                      focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: _kOrange))),
                ),
              ]),
            ),
            _Btn(_saving ? 'Saving…' : 'Save',
                _name.text.trim().isEmpty || _saving ? null : _save,
                kind: _BtnKind.orange, height: 54),
          ]),
        ),
      ),
    );
  }
}

class _PersonalInfoScreen extends StatelessWidget {
  const _PersonalInfoScreen(
      {required this.user,
      required this.email,
      required this.providers,
      required this.onEdit,
      this.onRestartSignup});
  final Map<String, dynamic> Function() user;
  final String email;
  final List<String> providers;
  final VoidCallback onEdit;
  final Future Function()? onRestartSignup;

  String get _method {
    if (providers.contains('apple.com')) return 'Apple';
    if (providers.contains('google.com')) return 'Google';
    if (providers.contains('password')) return 'Email and password';
    return providers.isEmpty ? 'Unknown' : providers.first;
  }

  Widget _kv(String k, String v, {String? note}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: _kLine))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: const TextStyle(fontSize: 14.5, color: _kGray)),
          const SizedBox(height: 2),
          Text(v,
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w500, color: _kInk)),
          if (note != null)
            Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(note,
                    style: const TextStyle(fontSize: 13.5, color: _kGray))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final name = (user()['display_name'] ?? '').toString().trim();
    final managed =
        providers.contains('apple.com') || providers.contains('google.com');
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              _pageHead(context, 'Personal Information'),
              GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onEdit,
                  child: _kv('Name', name.isEmpty ? 'Not set' : name,
                      note: 'Tap to edit')),
              _kv('Email', email.isEmpty ? 'Not set' : email,
                  note: managed ? 'Managed by your $_method account.' : null),
              _kv('Signed in with', _method),
              const SizedBox(height: 26),
              _SettingsRow(
                  null,
                  'Delete account',
                  'Permanently remove your account and data',
                  () => _showEnvSheet<void>(
                        context,
                        (c) => Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _sheetHead(c, 'Delete account'),
                              const SizedBox(height: 6),
                              const Text(
                                  'Deleting your account permanently removes your profile, meals, workouts, measurements, progress photos and their attachments, and ends your connection with your coach. This can’t be undone.',
                                  style: TextStyle(
                                      fontSize: 15.5,
                                      height: 1.45,
                                      color: _kInk)),
                              const SizedBox(height: 12),
                              const Text(
                                  'Account deletion isn’t available in the app yet. It will be added before the App Store release.',
                                  style: TextStyle(
                                      fontSize: 15,
                                      height: 1.4,
                                      color: _kGray)),
                              const SizedBox(height: 16),
                            ]),
                        maxHeight: 0.7,
                      ),
                  divider: false,
                  color: const Color(0xFFD32F2F)),
              if (onRestartSignup != null)
                _SettingsRow(null, 'Restart signup (test)', '', () {
                  Navigator.pop(context);
                  onRestartSignup!();
                }, divider: false),
            ]),
      ),
    );
  }
}

class _PreferencesScreen extends StatefulWidget {
  const _PreferencesScreen(
      {required this.units,
      required this.onUnits,
      required this.hasCoach,
      required this.share,
      required this.onShare,
      required this.listen});
  final (String, String) Function() units;
  final Future<void> Function(String, String) onUnits;
  final bool hasCoach;
  final bool? Function() share;
  final Future<bool> Function(bool) onShare;
  final Listenable listen;
  @override
  State<_PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<_PreferencesScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.listen.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.listen.removeListener(_changed);
    super.dispose();
  }

  Widget _unitRow(String label, Widget toggle) => Container(
        constraints: const BoxConstraints(minHeight: 64),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: _kLine))),
        child: Row(children: [
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: _kInk))),
          toggle,
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final (w, l) = widget.units();
    final share = widget.share();
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              _pageHead(context, 'Preferences'),
              Text('Units', style: _serif(24)),
              const SizedBox(height: 4),
              _unitRow(
                  'Weight',
                  _UnitToggle(
                      options: const ['lbs', 'kg'],
                      value: w == 'kg' ? 'kg' : 'lbs',
                      onChanged: (v) =>
                          widget.onUnits(v == 'kg' ? 'kg' : 'lb', l))),
              _unitRow(
                  'Body measurements',
                  _UnitToggle(
                      options: const ['in', 'cm'],
                      value: l == 'cm' ? 'cm' : 'in',
                      onChanged: (v) => widget.onUnits(w, v))),
              if (widget.hasCoach) ...[
                const SizedBox(height: 26),
                Text('Privacy', style: _serif(24)),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: _kLine))),
                  child: Row(children: [
                    const Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Share progress photos with my coach',
                                style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                    color: _kInk)),
                            SizedBox(height: 2),
                            Text(
                                'Measurement photos are shared one at a time, from Measurement history.',
                                style: TextStyle(
                                    fontSize: 14, height: 1.3, color: _kGray)),
                          ]),
                    ),
                    Switch.adaptive(
                      value: share == true,
                      activeColor: _kOrange,
                      onChanged: _busy || share == null
                          ? null
                          : (v) async {
                              setState(() => _busy = true);
                              await widget.onShare(v);
                              if (mounted) setState(() => _busy = false);
                            },
                    ),
                  ]),
                ),
              ],
            ]),
      ),
    );
  }
}

/// Last-known data, kept for the life of the app process so coming back to the dashboard is instant.
class _EnvMem {
  static String? uid;
  static Map<String, dynamic> user = {};
  static List<Map<String, dynamic>> food = [],
      goals = [],
      plans = [],
      meas = [],
      photos = [],
      elogs = [],
      vids = [],
      wsessions = [],
      notes = [],
      comments = [];
  static final Map<String, List<Map<String, dynamic>>> exercises = {};
  static final Map<String, Map<String, dynamic>> people = {};
  static final Set<String> ready = {};
  static void clear() {
    user = {};
    food = [];
    goals = [];
    plans = [];
    meas = [];
    photos = [];
    elogs = [];
    vids = [];
    wsessions = [];
    notes = [];
    comments = [];
    exercises.clear();
    people.clear();
    ready.clear();
  }
}

// =============================================================================
// HOME SCREEN REDESIGN (client app): compact header, premium nutrition card, empty meals state, floating action pill.
// Private widgets for the EnvisionDashboard custom widget file; all numbers are passed in from the existing state,
// nothing here is hard-coded. Needs _ProfileAvatar (profile block) and the colour constants.
// =============================================================================
const String _kLogoUrl =
    'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/envision-8wd5is/assets/wb945eu7k2ly/Three_Orange_Slashes_Logo.png';

class _HomeHeader extends StatelessWidget {
  const _HomeHeader(
      {required this.greeting,
      required this.name,
      required this.avatarUrl,
      required this.avatarName,
      required this.onCalendar,
      required this.onProfile,
      this.onNotifications,
      this.unread = false});
  final String greeting, name, avatarUrl, avatarName;
  final VoidCallback onCalendar, onProfile;
  final VoidCallback? onNotifications;
  final bool unread;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(children: [
        SizedBox(
          width: 40,
          height: 40,
          child: OverflowBox(
              maxWidth: 60,
              maxHeight: 54,
              child: Transform.scale(
                  scale: 1.9,
                  child: Image.network(_kLogoUrl,
                      width: 40,
                      height: 36,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.bolt, color: _kOrange, size: 30)))),
        ),
        // Reserved for a future header element (the "Good morning, <name>" greeting was removed 2026-12-07).
        const Spacer(),
        const SizedBox(width: 6),
        Semantics(
            button: true,
            label: 'Choose date',
            child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onCalendar,
                child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(Icons.calendar_today_outlined,
                        size: 25, color: _kInk)))),
        Semantics(
          button: true,
          label: unread ? 'Notifications, unread' : 'Notifications',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onNotifications,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Stack(alignment: Alignment.center, children: [
                const Icon(Icons.notifications_none, size: 28, color: _kInk),
                if (unread)
                  Positioned(
                      right: 10,
                      top: 9,
                      child: Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                              color: _kOrange, shape: BoxShape.circle))),
              ]),
            ),
          ),
        ),
        Semantics(
            button: true,
            label: 'Open profile',
            child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onProfile,
                child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                        child: _ProfileAvatar(
                            url: avatarUrl, name: avatarName, size: 44))))),
      ]),
    );
  }
}

class _NutritionSummaryCard extends StatelessWidget {
  const _NutritionSummaryCard(
      {required this.eaten,
      required this.goal,
      required this.protein,
      required this.proteinGoal,
      required this.carbs,
      required this.carbsGoal,
      required this.fat,
      required this.fatGoal,
      required this.onGoal,
      this.locked = false,
      this.loading = false});
  final bool locked;
  // True until today's meals have arrived: numbers show a soft placeholder instead of a misleading 0.
  final bool loading;
  final int eaten, goal;
  final double? protein, proteinGoal, carbs, carbsGoal, fat, fatGoal;
  final VoidCallback onGoal;

  static String _n(int v) {
    final s = v.abs().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return (v < 0 ? '-' : '') + b.toString();
  }

  static Widget _bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
          color: const Color(0xFFF0F0F2),
          borderRadius: BorderRadius.circular(h / 2)));

  @override
  Widget build(BuildContext context) {
    final hasGoal = goal > 0;
    final ratio = hasGoal ? eaten / goal : 0.0; // can exceed 1; the ring clamps
    final left = goal - eaten;
    Widget macro(IconData icon, String label, double? cur, double? tgt) {
      final c = (cur ?? 0).round();
      final t = (tgt ?? 0).round();
      final p = t <= 0 ? 0.0 : (c / t).clamp(0.0, 1.0);
      return Expanded(
        child: Semantics(
          label:
              '$label ${loading ? 'loading' : '$c grams'}${t > 0 ? ' of $t' : ''}',
          child: ExcludeSemantics(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, size: 16, color: _kGray),
                const SizedBox(width: 6),
                Expanded(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: _kGray))),
              ]),
              const SizedBox(height: 6),
              if (loading)
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: _bar(44, 16))
              else
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: '$c',
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: _kInk)),
                    TextSpan(
                        text: t > 0 ? ' / $t g' : ' g',
                        style: const TextStyle(fontSize: 13, color: _kGray)),
                  ])),
                ),
              const SizedBox(height: 8),
              ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: loading ? 0 : p),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => LinearProgressIndicator(
                        value: v,
                        minHeight: 4,
                        backgroundColor: const Color(0xFFF0F0F2),
                        valueColor: const AlwaysStoppedAnimation(_kOrange)),
                  )),
            ]),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0D000000), blurRadius: 18, offset: Offset(0, 6))
          ]),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Calories',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: _kGray)),
                const SizedBox(height: 6),
                if (loading)
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: _bar(120, 30))
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Semantics(
                      label: hasGoal
                          ? '${_n(eaten)} of ${_n(goal)} calories'
                          : '${_n(eaten)} calories',
                      child: ExcludeSemantics(
                        child: Text.rich(TextSpan(children: [
                          TextSpan(
                              text: _n(eaten),
                              style: const TextStyle(
                                  fontSize: 38,
                                  height: 1.1,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.5,
                                  color: _kInk)),
                          TextSpan(
                              text: hasGoal ? ' / ${_n(goal)} kcal' : ' kcal',
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: _kGray)),
                        ])),
                      ),
                    ),
                  ),
                if (hasGoal && !loading) ...[
                  const SizedBox(height: 2),
                  Text(
                      left >= 0
                          ? '${_n(left)} kcal left'
                          : '${_n(-left)} kcal over',
                      style: const TextStyle(fontSize: 14, color: _kGray)),
                ],
                const SizedBox(height: 12),
                if (locked)
                  Row(children: const [
                    Icon(Icons.lock_outline, size: 15, color: _kGray),
                    SizedBox(width: 6),
                    Flexible(
                        child: Text('Goal set by your coach',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: _kGray))),
                  ])
                else
                  Semantics(
                    button: true,
                    label: hasGoal ? 'Edit goal' : 'Set goal',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onGoal();
                      },
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.only(left: 14, right: 8),
                        decoration: BoxDecoration(
                            color: _kSubtle,
                            borderRadius: BorderRadius.circular(18)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(hasGoal ? 'Edit goal' : 'Set goal',
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: _kInk)),
                          const SizedBox(width: 2),
                          const Icon(Icons.chevron_right,
                              size: 18, color: _kInk),
                        ]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 112,
            height: 112,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                  end: loading ? 0.0 : ratio.clamp(0.0, 1.0).toDouble()),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => CustomPaint(
                painter: _RingPainter(v),
                child: Center(
                  child: hasGoal && !loading
                      ? Column(mainAxisSize: MainAxisSize.min, children: [
                          Text('${(ratio * 100).round()}%',
                              style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w600,
                                  color: _kInk)),
                          const Text('of goal',
                              style: TextStyle(fontSize: 12, color: _kGray)),
                        ])
                      : Text(loading ? '' : 'No goal',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: _kGray)),
                ),
              ),
            ),
          ),
        ]),
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, thickness: 1, color: Color(0xFFF0F0F2))),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            macro(Icons.hexagon_outlined, 'Protein', protein, proteinGoal),
            const VerticalDivider(
                width: 28, thickness: 1, color: Color(0xFFF0F0F2)),
            macro(Icons.bakery_dining_outlined, 'Carbs', carbs, carbsGoal),
            const VerticalDivider(
                width: 28, thickness: 1, color: Color(0xFFF0F0F2)),
            macro(Icons.water_drop_outlined, 'Fat', fat, fatGoal),
          ]),
        ),
      ]),
    );
  }
}

/// Empty meal state: sits directly on the page, no card.
class _MealsEmpty extends StatelessWidget {
  const _MealsEmpty();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 12),
      child: SizedBox(
        width: double.infinity,
        child: Column(mainAxisSize: MainAxisSize.min, children: const [
          Icon(Icons.restaurant_outlined, size: 24, color: Color(0xFFA9A9B1)),
          SizedBox(height: 12),
          Text('No meals logged yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.2,
                  color: _kInk)),
          SizedBox(height: 6),
          Text('Log a meal to start tracking your nutrition.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.4, color: _kGray)),
        ]),
      ),
    );
  }
}

/// Placeholder meal rows while meals are still arriving (instead of "No meals logged yet").
class _MealsLoading extends StatelessWidget {
  const _MealsLoading();
  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
            color: const Color(0xFFF0F0F2),
            borderRadius: BorderRadius.circular(6)));
    Widget row() => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            bar(56, 56),
            const SizedBox(width: 14),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              bar(150, 15),
              const SizedBox(height: 8),
              bar(90, 12),
            ]),
          ]),
        );
    return Semantics(
        label: 'Loading meals',
        child: ExcludeSemantics(
            child: _Pulse(child: Column(children: [row(), row()]))));
  }
}

/// Floating primary action: sits above the bottom navigation, never inside it or the scrolling content.
class _LogPill extends StatelessWidget {
  const _LogPill({required this.label, required this.onTap});
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 54,
            constraints: const BoxConstraints(minWidth: 170),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
                color: _kOrange,
                borderRadius: BorderRadius.circular(27),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x40FF6500),
                      blurRadius: 18,
                      offset: Offset(0, 6))
                ]),
            child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add, color: Colors.white, size: 24),
                  const SizedBox(width: 8),
                  Text(label,
                      maxLines: 1,
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ]),
          ),
        ),
      ),
    );
  }
}

class _HomeNav extends StatelessWidget {
  const _HomeNav({required this.onHome, required this.onCoach});
  final VoidCallback onHome, onCoach;
  @override
  Widget build(BuildContext context) {
    Widget item(IconData i, String label, VoidCallback f, bool active) =>
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: f,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(i, size: 26, color: active ? _kOrange : _kGray),
                const SizedBox(height: 2),
                Text(label,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: active ? _kOrange : _kGray)),
              ]),
            ),
          ),
        );
    return Container(
      decoration: const BoxDecoration(
          color: Colors.white, border: Border(top: BorderSide(color: _kLine))),
      child: Row(children: [
        item(Icons.home_rounded, 'Home', onHome, true),
        item(Icons.chat_bubble_outline, 'Coach', onCoach, false)
      ]),
    );
  }
}

class _Pulse extends StatefulWidget {
  final Widget child;
  const _Pulse({required this.child});
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1.0)
          .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: widget.child);
}

// ============================================================
// Workout Builder v2 (full-screen builder, exercise library,
// exercise details sheet) + meal photo fallback.
// Library: the same 876-exercise free-exercise-db catalog the coach
// web dashboard uses. Writes the existing workout_plans /
// workout_exercises shape (same fields as the web programsApi).
// ============================================================

const String _kWebBase = 'https://envision-coach.vercel.app';
const String _kCatalogUrl = '$_kWebBase/exercise-library/catalog.json';
const String _kCatalogFallback =
    'https://cdn.jsdelivr.net/gh/yuhonas/free-exercise-db@f00c92c7dcf1216a928a52c3706c7ce8e2f71ed5/dist/exercises.json';

String _catImg(String id, [int n = 0]) =>
    id.isEmpty ? '' : '$_kExImgBase/${Uri.encodeComponent(id)}/$n.jpg';

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

const Map<String, String> _kMuscleLabel = {
  'abdominals': 'Abs',
  'quadriceps': 'Quads',
  'middle back': 'Middle Back',
  'lower back': 'Lower Back',
};
String _muscle(String m) => _kMuscleLabel[m] ?? _cap(m);

const Map<String, List<String>> _kGroups = {
  'Chest': ['chest'],
  'Back': ['lats', 'middle back', 'lower back', 'traps'],
  'Legs': [
    'quadriceps',
    'hamstrings',
    'glutes',
    'calves',
    'adductors',
    'abductors'
  ],
  'Shoulders': ['shoulders', 'neck'],
  'Arms': ['biceps', 'triceps', 'forearms'],
  'Core': ['abdominals'],
};

String _equip(String e) {
  switch (e) {
    case 'body only':
    case '':
      return 'Bodyweight';
    case 'e-z curl bar':
      return 'EZ Bar';
    case 'kettlebells':
      return 'Kettlebell';
    default:
      return _cap(e);
  }
}

class _CatEx {
  _CatEx({
    required this.id,
    required this.name,
    required this.equipment,
    required this.category,
    required this.level,
    required this.primary,
    required this.secondary,
    required this.instructions,
  });
  final String id;
  final String name;
  final String equipment;
  final String category;
  final String level;
  final List<String> primary;
  final List<String> secondary;
  final List<String> instructions;

  factory _CatEx.fromJson(Map<String, dynamic> j) {
    List<String> l(dynamic v) =>
        v is List ? v.map((e) => e.toString()).toList() : <String>[];
    return _CatEx(
      id: (j['id'] ?? '').toString(),
      name: (j['name'] ?? '').toString(),
      equipment: (j['equipment'] ?? '').toString(),
      category: (j['category'] ?? '').toString(),
      level: (j['level'] ?? '').toString(),
      primary: l(j['primary'] ?? j['primaryMuscles']),
      secondary: l(j['secondary'] ?? j['secondaryMuscles']),
      instructions: l(j['instructions']),
    );
  }

  bool get bodyweight => equipment == 'body only' || equipment == '';
  String get muscles =>
      [...primary, ...secondary].take(2).map(_muscle).join(' \u00B7 ');
  String get subtitle => [
        if (muscles.isNotEmpty) muscles,
        _equip(equipment),
      ].join(' \u00B7 ');
  String get image => _catImg(id);
}

class _Catalog {
  static Future<List<_CatEx>>? _f;
  static Future<List<_CatEx>> load() {
    return _f ??= _guarded();
  }

  static Future<List<_CatEx>> _guarded() async {
    try {
      return await _fetch();
    } catch (e) {
      _f = null;
      rethrow;
    }
  }

  static Future<List<_CatEx>> _fetch() async {
    String raw;
    try {
      final r = await http.get(Uri.parse(_kCatalogUrl));
      if (r.statusCode != 200) throw Exception('catalog');
      raw = utf8.decode(r.bodyBytes);
    } catch (_) {
      final r = await http.get(Uri.parse(_kCatalogFallback));
      if (r.statusCode != 200) throw Exception('catalog');
      raw = utf8.decode(r.bodyBytes);
    }
    final d = jsonDecode(raw);
    final list = d is Map ? (d['exercises'] as List? ?? const []) : d as List;
    final out = list
        .whereType<Map>()
        .map((m) => _CatEx.fromJson(Map<String, dynamic>.from(m)))
        .where((e) => e.id.isNotEmpty && e.name.isNotEmpty)
        .toList();
    int rank(_CatEx e) =>
        (e.category == 'strength' ? 0 : 2) +
        (const ['barbell', 'dumbbell', 'body only', 'cable', 'machine']
                .contains(e.equipment)
            ? 0
            : 1);
    out.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : a.name.compareTo(b.name);
    });
    return out;
  }
}

int _bexSeq = 0;

class _BEx {
  _BEx(this.ex,
      {int sets = 3,
      int reps = 10,
      double? weight,
      int rest = 60,
      int dur = 30,
      bool? timed})
      : key = 'bex${_bexSeq++}',
        timed = timed ?? _isTimedEx(ex),
        dur = TextEditingController(text: '$dur'),
        sets = TextEditingController(text: '$sets'),
        reps = TextEditingController(text: '$reps'),
        weight = TextEditingController(
            text: weight == null || weight == 0 ? '' : _fmtW(weight)),
        rest = TextEditingController(text: '$rest');
  final String key;
  final _CatEx ex;
  final TextEditingController sets;
  final TextEditingController reps;
  final TextEditingController weight;
  final TextEditingController rest;
  final TextEditingController dur;
  bool timed;
  String notes = '';

  static String _fmtW(double w) =>
      w == w.roundToDouble() ? w.toInt().toString() : w.toStringAsFixed(1);

  int get setsN => int.tryParse(sets.text.trim()) ?? 0;
  int get repsN => int.tryParse(reps.text.trim()) ?? 0;
  int get restN => int.tryParse(rest.text.trim()) ?? 0;
  int get durN => int.tryParse(dur.text.trim()) ?? 0;
  double? get weightN => double.tryParse(weight.text.trim());
  bool get valid =>
      setsN >= 1 &&
      setsN <= 20 &&
      (timed ? (durN >= 5 && durN <= 3600) : (repsN >= 1 && repsN <= 100)) &&
      restN >= 0 &&
      restN <= 900 &&
      (weight.text.trim().isEmpty ||
          (weightN != null && weightN! >= 0 && weightN! <= 2000));

  _BEx copy() {
    final c = _BEx(ex,
        sets: setsN,
        reps: repsN,
        weight: weightN,
        rest: restN,
        dur: durN,
        timed: timed);
    c.notes = notes;
    return c;
  }

  void dispose() {
    sets.dispose();
    reps.dispose();
    weight.dispose();
    rest.dispose();
    dur.dispose();
  }
}

/// Unsaved workout kept for the session when the user leaves with "Keep draft".
class _Draft {
  static String name = '';
  static List<_BEx> items = [];
  static bool get has => name.isNotEmpty || items.isNotEmpty;
  static void clear() {
    name = '';
    items = [];
  }
}

Widget _thumb(String url, double w, double h, {double r = 12}) => ClipRRect(
      borderRadius: BorderRadius.circular(r),
      child: Container(
        width: w,
        height: h,
        color: _kSubtle,
        child: url.isEmpty
            ? const Icon(Icons.fitness_center, color: _kGray, size: 22)
            : Image.network(url,
                fit: BoxFit.cover,
                width: w,
                height: h,
                cacheWidth: (w * 3).round(),
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.fitness_center, color: _kGray, size: 22)),
      ),
    );

// ---------------- Meal photo ----------------
// A meal shows the client's own photo or a neutral icon, never a stock photo. Private photos are stored by
// path (image_path: meal_photos/{uid}/{mealId}.jpg); older meals may carry a plain URL in image_url.
String _mealImg(Map<String, dynamic> m) {
  final path = (m['image_path'] ?? '').toString();
  if (path.startsWith('meal_photos/')) return path;
  final own = (m['image_url'] ?? '').toString();
  return own.startsWith('http') && !own.contains('/food-library/photos/')
      ? own
      : '';
}

// Download URLs resolved this session (Storage rules are checked when each is resolved).
final Map<String, Future<String>> _kMealUrls = {};

Future<String> _mealPhotoUrl(String path) => _kMealUrls.putIfAbsent(path, () {
      final f = FirebaseStorage.instance.ref(path).getDownloadURL();
      f.catchError((_) {
        _kMealUrls.remove(path);
        return '';
      });
      return f;
    });

/// Meal thumbnail: the client's photo (Storage path or legacy URL) or a neutral food icon.
/// Decodes at thumbnail size so full-size photos are never held in memory for a card.
class _MealThumb extends StatelessWidget {
  const _MealThumb(
      {required this.src,
      this.cacheWidth = 210,
      this.fit = BoxFit.cover,
      this.generic = '',
      this.mealId = ''});
  final String src;

  /// Illustrative library image key (manual meals). Never shown as the client's own photo to the coach.
  final String generic;
  final String mealId;
  final int cacheWidth;
  final BoxFit fit;

  static const Widget _icon =
      Center(child: Icon(Icons.restaurant, color: _kGray));

  Widget _net(String url) => Image.network(url,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: cacheWidth,
      gaplessPlayback: true,
      frameBuilder: (_, child, frame, sync) => sync
          ? child
          : AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 180),
              child: child),
      errorBuilder: (_, __, ___) => _icon);

  @override
  Widget build(BuildContext context) {
    final local = _MediaQ.localFiles[mealId];
    if (src.isEmpty && local != null && !kIsWeb) {
      return Image.file(File(local),
          fit: fit,
          cacheWidth: cacheWidth,
          errorBuilder: (_, __, ___) => _icon);
    }
    if (src.isEmpty && generic.isNotEmpty) {
      return Semantics(
          label: 'Food illustration',
          image: true,
          child: _net('$_kFoodPhotoBase/$generic.jpg'));
    }
    if (src.isEmpty) return _icon;
    if (src.startsWith('http'))
      return Semantics(label: 'Meal photo', image: true, child: _net(src));
    return Semantics(
      label: 'Meal photo',
      image: true,
      child: FutureBuilder<String>(
        future: _mealPhotoUrl(src),
        builder: (c, s) {
          if (s.hasError ||
              (s.connectionState == ConnectionState.done &&
                  (s.data ?? '').isEmpty)) return _icon;
          if (!s.hasData) return const SizedBox.expand();
          return _net(s.data!);
        },
      ),
    );
  }
}

// SCAN RESULT PAGE (client app, EnvisionDashboard custom widget). Phase 2 of the food logging redesign.
// Private classes appended to the widget file. Uses the file's own design pieces: _kOrange/_kInk/_kGray/
// _kSubtle/_kLine, _Btn/_BtnKind, _envBanner, _showEnvSheet. No new fonts, colours or packages.
//
// Flow: camera/gallery photo -> "Use Photo" -> this page analyses it (mealScanApi "scan"), the user reviews,
// fixes in plain words (mealScanApi "fix"), edits servings / ingredients, and saves. Nothing is written to
// Firestore until Save Meal, and a failed save keeps every edit.
//
// Numbers: ingredients hold the amount for ONE serving. Totals per serving are the ingredient sum, unless
// the user typed totals themselves (_override). What was eaten = per serving x servings, computed from the
// unrounded base every time, so stepping servings up and down never drifts. Rounding is for display only.

const List<String> _kMealTypes = ['breakfast', 'lunch', 'dinner', 'snack'];

String _mealTypeFor(DateTime t) {
  final m = t.hour * 60 + t.minute;
  if (m >= 4 * 60 && m < 10 * 60 + 30) return 'breakfast';
  if (m < 15 * 60 && m >= 10 * 60 + 30) return 'lunch';
  if (m >= 17 * 60 && m < 21 * 60 + 30) return 'dinner';
  return 'snack';
}

String _hmLabel(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}

String _num1(double v) {
  final r = (v * 10).round() / 10;
  return r == r.roundToDouble() ? r.toInt().toString() : r.toStringAsFixed(1);
}

double _dbl(dynamic v) => v is num && v.isFinite
    ? v.toDouble()
    : (double.tryParse('${v ?? ''}') ?? 0);

/// One food in the meal, for ONE serving.
class _MealIng {
  _MealIng(
      {required this.name,
      required this.grams,
      required this.kcal,
      required this.protein,
      required this.carbs,
      required this.fat,
      this.source = 'manual',
      this.usdaId,
      this.portion = '',
      this.count,
      this.unit = ''});
  String name;
  double grams, kcal, protein, carbs, fat;
  String source; // usda | estimate | manual
  String? usdaId;

  /// From the scanner: "4 drumsticks · ~88 g each · each about 4 in long". Cleared when the amount is edited.
  String portion;
  double? count;
  String unit;

  factory _MealIng.fromApi(Map m) => _MealIng(
        name: '${m['name'] ?? ''}'.trim(),
        grams: _dbl(m['grams']),
        kcal: _dbl(m['kcal']),
        protein: _dbl(m['protein']),
        carbs: _dbl(m['carbs']),
        fat: _dbl(m['fat']),
        source: '${m['source'] ?? 'estimate'}',
        usdaId: m['usda'] is Map ? '${(m['usda'] as Map)['id'] ?? ''}' : null,
        portion: '${m['portion'] ?? ''}'.trim(),
        count: m['count'] is num && (m['count'] as num) > 0
            ? (m['count'] as num).toDouble()
            : null,
        unit: '${m['unit'] ?? ''}'.trim(),
      );

  _MealIng copy() => _MealIng(
      name: name,
      grams: grams,
      kcal: kcal,
      protein: protein,
      carbs: carbs,
      fat: fat,
      source: source,
      usdaId: usdaId,
      portion: portion,
      count: count,
      unit: unit);

  Map<String, dynamic> toDoc() => {
        'name': name,
        'grams': (grams * 10).round() / 10,
        'calories': (kcal * 10).round() / 10,
        'protein': (protein * 10).round() / 10,
        'carbs': (carbs * 10).round() / 10,
        'fat': (fat * 10).round() / 10,
        'source': source,
        if (usdaId != null && usdaId!.isNotEmpty) 'usda_id': usdaId,
        if (portion.isNotEmpty) 'portion': portion,
        if (count != null) 'count': count,
        if (count != null && unit.isNotEmpty) 'unit': unit,
      };
}

/// Calories and macros. Unrounded; round only to show or store.
class _Macros {
  const _Macros(this.kcal, this.protein, this.carbs, this.fat);
  final double kcal, protein, carbs, fat;
  static const zero = _Macros(0, 0, 0, 0);
  _Macros times(double k) => _Macros(kcal * k, protein * k, carbs * k, fat * k);
  static _Macros sum(Iterable<_MealIng> l) => l.fold(
      zero,
      (a, i) => _Macros(a.kcal + i.kcal, a.protein + i.protein,
          a.carbs + i.carbs, a.fat + i.fat));
}

/// Everything the page edits. Pure logic, so it can be tested without any UI.
class _MealDraft {
  _MealDraft({required this.loggedAt, this.name = '', String? mealType})
      : mealType = mealType ?? _mealTypeFor(loggedAt);
  String name;
  String mealType;
  DateTime loggedAt;
  double servings = 1;
  List<_MealIng> ingredients = [];
  _Macros?
      override; // totals for ONE serving typed by the user; null = follow the ingredients
  bool aiEstimated = false;

  /// "A full dinner plate: 4 pieces of fried chicken, about 1.5 cups of rice". From the last scan or fix.
  String portionSummary = '';

  /// A saved food_logs doc, back into an editable draft. Meals saved before ingredients existed (manual or
  /// older logs) keep their stored totals as the per-serving override, so opening and saving changes nothing.
  factory _MealDraft.fromDoc(Map m) {
    final at = m['logged_at'] is Timestamp
        ? (m['logged_at'] as Timestamp).toDate()
        : DateTime.now();
    final t = '${m['meal_type'] ?? ''}';
    final d = _MealDraft(
        loggedAt: at,
        name: '${m['description'] ?? ''}'.trim(),
        mealType: _kMealTypes.contains(t) ? t : null);
    final s = _dbl(m['servings']);
    d.servings = s > 0 ? s.clamp(minServings, maxServings).toDouble() : 1;
    d.ingredients =
        (m['ingredients'] is List ? m['ingredients'] as List : const [])
            .whereType<Map>()
            .map((i) => _MealIng(
                  name: '${i['name'] ?? ''}'.trim(),
                  grams: _dbl(i['grams']),
                  kcal: _dbl(i['calories'] ?? i['kcal']),
                  protein: _dbl(i['protein']),
                  carbs: _dbl(i['carbs']),
                  fat: _dbl(i['fat']),
                  source: '${i['source'] ?? 'manual'}',
                  usdaId: i['usda_id'] == null ? null : '${i['usda_id']}',
                  portion: '${i['portion'] ?? ''}'.trim(),
                  count:
                      i['count'] is num ? (i['count'] as num).toDouble() : null,
                  unit: '${i['unit'] ?? ''}'.trim(),
                ))
            .where((i) => i.name.isNotEmpty)
            .toList();
    final b = m['base_nutrition'];
    if (m['nutrition_overridden'] == true && b is Map) {
      d.override = _Macros(_dbl(b['calories']), _dbl(b['protein']),
          _dbl(b['carbs']), _dbl(b['fat']));
    } else if (d.ingredients.isEmpty) {
      final k = d.servings;
      d.override = _Macros(_dbl(m['calories']) / k, _dbl(m['protein']) / k,
          _dbl(m['carbs']) / k, _dbl(m['fat']) / k);
    }
    d.aiEstimated = m['ai_estimated'] == true;
    return d;
  }

  _Macros get perServing => override ?? _Macros.sum(ingredients);
  _Macros get eaten => perServing.times(servings);

  static const double minServings = 0.25, maxServings = 20;
  void stepServings(int dir) {
    final step = servings < 1 || (servings == 1 && dir < 0) ? 0.25 : 0.5;
    servings = (((servings + dir * step) / 0.25).round() * 0.25)
        .clamp(minServings, maxServings)
        .toDouble();
  }

  /// Replaces the breakdown with an analysis (scan or fix). Results describe what was eaten, so servings
  /// go back to 1 and the user's own totals give way to the new ingredients.
  void applyResult(Map res) {
    final items = (res['items'] is List ? res['items'] as List : const [])
        .whereType<Map>()
        .map(_MealIng.fromApi)
        .where((i) => i.name.isNotEmpty)
        .toList();
    ingredients = items;
    servings = 1;
    override = null;
    aiEstimated = true;
    final n = '${res['mealName'] ?? ''}'.trim();
    if (n.isNotEmpty) name = n;
    portionSummary = '${res['portionSummary'] ?? ''}'.trim();
  }

  /// The ingredients as eaten (x servings), for the "fix" request.
  List<Map<String, dynamic>> eatenItems() => ingredients
      .map((i) => {
            'name': i.name,
            'grams': i.grams * servings,
            'kcal': i.kcal * servings,
            'protein': i.protein * servings,
            'carbs': i.carbs * servings,
            'fat': i.fat * servings,
            if (i.count != null) 'count': i.count! * servings,
            if (i.count != null && i.unit.isNotEmpty) 'unit': i.unit,
          })
      .toList();

  /// Fields written to food_logs (besides client / photo / timestamps, which the caller owns).
  Map<String, dynamic> toDoc({required String source}) {
    final e = eaten, b = perServing;
    double r1(double v) => (v * 10).round() / 10;
    return {
      'description': name.trim(),
      'meal_type': mealType,
      'calories': e.kcal.round(),
      'protein': e.protein.round(),
      'carbs': e.carbs.round(),
      'fat': e.fat.round(),
      'servings': servings,
      'base_nutrition': {
        'calories': r1(b.kcal),
        'protein': r1(b.protein),
        'carbs': r1(b.carbs),
        'fat': r1(b.fat)
      },
      'ingredients': ingredients.map((i) => i.toDoc()).toList(),
      'nutrition_overridden': override != null,
      'source': source,
      'ai_estimated': aiEstimated,
    };
  }
}

/// Full-screen scan result. [api] calls mealScanApi; [onSave] uploads the photo and writes the log (throws on failure).
/// With [existing] (a saved food_logs doc) it is the saved-meal screen instead: no analysis, the stored photo
/// ([photoSrc]), Save Changes, Duplicate / Delete, and the coach's feedback.
class _MealResultPage extends StatefulWidget {
  const _MealResultPage(
      {required this.photo,
      required this.mimeType,
      required this.day,
      required this.api,
      required this.onSave,
      required this.onBack,
      required this.onManual,
      required this.onClose,
      this.photoSrc = '',
      this.existing,
      this.onDuplicate,
      this.onDelete,
      this.feedback = const [],
      this.toFeedback = false,
      this.onReply});
  final Uint8List? photo;
  final String
      photoSrc; // Storage path or URL of a saved meal's photo ('' = none)
  final Map<String, dynamic>? existing;
  final Future<void> Function(_MealDraft draft)? onDuplicate;
  final Future<void> Function()? onDelete;
  final List<List<String>> feedback; // [author first name, text], newest first
  final bool toFeedback; // start at the coach's comments
  final void Function(String text)?
      onReply; // answer a comment in the coach chat
  final String mimeType;
  final DateTime day;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> data) api;
  final Future<void> Function(_MealDraft draft) onSave;
  final VoidCallback onBack; // back to the photo (retake / choose another)
  final VoidCallback onManual; // switch to the manual form
  final VoidCallback onClose;
  @override
  State<_MealResultPage> createState() => _MealResultPageState();
}

class _MealResultPageState extends State<_MealResultPage> {
  late final _MealDraft _d;
  bool _analyzing = true, _saving = false, _editingName = false;
  bool get _saved => widget.existing != null;
  String? _analyzeErr;
  late final TextEditingController _nameC;
  final _nameF = FocusNode();
  final _feedbackKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    if (ex != null) {
      _d = _MealDraft.fromDoc(ex);
      if (_d.name.isEmpty) _d.name = _cap(_d.mealType);
      _nameC = TextEditingController(text: _d.name);
      _analyzing = false;
      if (widget.toFeedback) {
        // After the page has slid in, so the scroll is seen.
        Future.delayed(const Duration(milliseconds: 350), () {
          final c = _feedbackKey.currentContext;
          if (c != null && c.mounted) {
            Scrollable.ensureVisible(c,
                alignment: 0.5,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic);
          }
        });
      }
      return;
    }
    final now = DateTime.now();
    _d = _MealDraft(
        loggedAt: DateTime(widget.day.year, widget.day.month, widget.day.day,
            now.hour, now.minute));
    _nameC = TextEditingController();
    _analyze();
  }

  @override
  void dispose() {
    _nameC.dispose();
    _nameF.dispose();
    super.dispose();
  }

  String _msg(Object e, String fallback) {
    final s = e.toString();
    final m = RegExp(r'\] (.+)$')
        .firstMatch(s); // FirebaseFunctionsException: [code] message
    return (m != null && m.group(1)!.length < 160) ? m.group(1)! : fallback;
  }

  Future<void> _analyze() async {
    setState(() {
      _analyzing = true;
      _analyzeErr = null;
    });
    try {
      final photo = widget.photo;
      if (photo == null) throw 'no-photo';
      final res = await widget.api({
        'action': 'scan',
        'imageBase64': base64Encode(photo),
        'mimeType': widget.mimeType
      });
      if (!mounted) return;
      final items = res['items'] is List ? res['items'] as List : const [];
      if (items.isEmpty) {
        setState(() {
          _analyzing = false;
          _analyzeErr =
              'We couldn’t find food in this photo. Retake it, or enter the meal manually.';
        });
        return;
      }
      setState(() {
        _d.applyResult(res);
        if (_d.name.isEmpty) _d.name = 'Meal';
        _nameC.text = _d.name;
        _analyzing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _analyzeErr = _msg(e,
            'We couldn’t analyze this photo. Check your connection and try again.');
      });
    }
  }

  void _changed(VoidCallback f) => setState(f);
  /* The original photo for a fix: the fresh shot, or a saved meal's stored photo, read once. */ Uint8List?
      _seen;
  Future<bool> _seePhoto(Uint8List? fresh) async {
    _seen ??= fresh;
    final src = widget.photoSrc;
    if (_seen == null && src.isNotEmpty) {
      try {
        if (src.startsWith('http')) {
          final r = await http
              .get(Uri.parse(src))
              .timeout(const Duration(seconds: 15));
          if (r.statusCode == 200) _seen = r.bodyBytes;
        } else {
          _seen = await FirebaseStorage.instance
              .ref(src)
              .getData(10 * 1024 * 1024)
              .timeout(const Duration(seconds: 15));
        }
      } catch (e) {
        debugPrint('Meal photo could not be read for a fix: ${e.runtimeType}');
      }
    }
    return _seen != null;
  }

  /* The note goes with the meal it corrects, so foods it doesn't mention stay. The scanner takes up to 500 characters. */ String
      _fixText(String note) {
    const keep =
        'Change only the foods I mentioned. Keep every other food and its amount.';
    final list = _d
        .eatenItems()
        .map((i) => '${i['name']} ${(i['grams'] as double).round()} g')
        .join(', ');
    for (final s in [
      '$note\n\nThis corrects my logged meal: $list. $keep',
      '$note\n\n$keep'
    ]) {
      if (list.isNotEmpty && s.length <= 500) return s;
    }
    return note;
  }

  // ---------- actions ----------

  Future<void> _fix() async {
    final c = TextEditingController();
    String? err;
    bool busy = false;
    final ok = await _showEnvSheet<bool>(
      context,
      (ctx) => StatefulBuilder(builder: (ctx, setS) {
        Future<void> send() async {
          final text = c.text.trim();
          if (text.length < 2 || busy) return;
          setS(() {
            busy = true;
            err = null;
          });
          try {
            final photo = widget.photo;
            final res = await widget.api({
              'action': 'fix',
              'correction': _fixText(text),
              'mealName': _d.name,
              'items': _d.eatenItems(),
              if (await _seePhoto(photo)) 'imageBase64': base64Encode(_seen!),
              if (_seen != null)
                'mimeType':
                    _seen!.length > 3 && _seen![0] == 0x89 && _seen![1] == 0x50
                        ? 'image/png'
                        : 'image/jpeg',
            });
            final items =
                res['items'] is List ? res['items'] as List : const [];
            if (items.isEmpty) throw 'empty';
            if (!mounted) return;
            setState(() {
              _d.applyResult(res);
              _nameC.text = _d.name;
            });
            if (ctx.mounted) Navigator.pop(ctx, true);
          } catch (e) {
            setS(() {
              busy = false;
              err = e == 'empty'
                  ? 'That left nothing in the meal. Try describing it differently.'
                  : _msg(e,
                      'Couldn’t update the results. Your meal is unchanged. Try again.');
            });
          }
        }

        return SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              Text('Fix results', style: _serif(24)),
              const SizedBox(height: 6),
              const Text(
                  'Describe what’s different and we’ll update the ingredients and nutrition.',
                  style: TextStyle(fontSize: 15, color: _kGray, height: 1.35)),
              const SizedBox(height: 14),
              TextField(
                controller: c,
                autofocus: true,
                minLines: 3,
                maxLines: 5,
                maxLength: 500,
                enabled: !busy,
                textInputAction: TextInputAction.newline,
                onChanged: (_) => setS(() {}),
                decoration: InputDecoration(
                  hintText:
                      'Tell us what we got wrong about your meal.\ne.g. “I only ate half the rice”',
                  filled: true,
                  fillColor: const Color(0xFFF5F5F5),
                  counterText: '',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none),
                ),
              ),
              if (err != null)
                Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(err!,
                        style: const TextStyle(
                            color: Color(0xFFD32F2F),
                            fontWeight: FontWeight.w600))),
              const SizedBox(height: 14),
              _Btn(busy ? 'Updating…' : 'Update Results',
                  busy || c.text.trim().length < 2 ? null : send,
                  kind: _BtnKind.orange,
                  icon: busy ? null : Icons.auto_awesome,
                  height: 54),
              const SizedBox(height: 8),
              _Btn('Cancel', busy ? null : () => Navigator.pop(ctx, false),
                  kind: _BtnKind.gray, height: 50),
            ]));
      }),
      maxHeight: 0.9,
    );
    // The controller is not disposed here: the sheet is still animating closed and its TextField would use it.
    if (ok == true && mounted)
      _envBanner(context, 'success', 'Results updated',
          message: _seen == null && widget.photoSrc.isNotEmpty
              ? 'Your photo couldn’t load, so we used your meal list and note.'
              : '');
  }

  Future<void> _pickType() async {
    final t = await _showEnvSheet<String>(
      context,
      (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Meal', style: _serif(24)),
            const SizedBox(height: 12),
            for (final m in _kMealTypes)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _Btn(_cap(m), () => Navigator.pop(ctx, m),
                    kind: m == _d.mealType ? _BtnKind.black : _BtnKind.gray,
                    height: 52),
              ),
          ]),
      maxHeight: 0.6,
    );
    if (t != null) _changed(() => _d.mealType = t);
  }

  /// Date and time eaten: iOS-style wheels in a sheet. Changes are a draft until the check is tapped.
  Future<void> _pickTime() async {
    final t = await _showEnvSheet<DateTime>(
        context, (ctx) => _MealTimeSheet(initial: _d.loggedAt),
        maxHeight: 0.7);
    if (t != null) _changed(() => _d.loggedAt = t);
  }

  Future<void> _editTotals() async {
    final b = _d.perServing;
    final cs = [
      b.kcal.round().toString(),
      _num1(b.protein),
      _num1(b.carbs),
      _num1(b.fat)
    ].map((v) => TextEditingController(text: v)).toList();
    final saved = await _showEnvSheet<bool>(
      context,
      (ctx) => SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            Text('Edit nutrition', style: _serif(24)),
            const SizedBox(height: 6),
            Text(
                _d.servings == 1
                    ? 'Your numbers replace the ingredient totals.'
                    : 'For 1 serving. Your numbers replace the ingredient totals.',
                style: const TextStyle(fontSize: 15, color: _kGray)),
            const SizedBox(height: 14),
            _MrField('Calories', cs[0]),
            Row(children: [
              Expanded(child: _MrField('Protein (g)', cs[1])),
              const SizedBox(width: 10),
              Expanded(child: _MrField('Carbs (g)', cs[2])),
              const SizedBox(width: 10),
              Expanded(child: _MrField('Fat (g)', cs[3])),
            ]),
            const SizedBox(height: 6),
            _Btn('Save', () => Navigator.pop(ctx, true),
                kind: _BtnKind.orange, height: 54),
            if (_d.override != null) ...[
              const SizedBox(height: 8),
              _Btn('Use ingredient totals', () => Navigator.pop(ctx, false),
                  kind: _BtnKind.gray, height: 50),
            ],
          ])),
    );
    // Controllers are left to the GC: the sheet is still animating closed and its fields read them.
    final v = cs
        .map((c) => double.tryParse(c.text.trim().replaceAll(',', '.')))
        .toList();
    if (saved == false) return _changed(() => _d.override = null);
    if (saved != true) return;
    if (v.any((x) => x == null || x < 0) ||
        v[0]! > 10000 ||
        v.skip(1).any((x) => x! > 1000)) {
      if (mounted)
        _envBanner(context, 'error', 'Check the numbers',
            message: 'Use positive numbers only.');
      return;
    }
    _changed(() => _d.override = _Macros(v[0]!, v[1]!, v[2]!, v[3]!));
  }

  Future<void> _editIngredient(int? index) async {
    final res = await _showEnvSheet<Object>(
        context,
        (ctx) => _IngredientSheet(
            initial: index == null ? null : _d.ingredients[index].copy(),
            perServing: _d.servings != 1,
            api: widget.api),
        maxHeight: 0.92);
    if (!mounted || res == null) return;
    final hadOverride = _d.override != null;
    _changed(() {
      if (res == 'delete' && index != null) {
        _d.ingredients.removeAt(index);
      } else if (res is _MealIng) {
        if (index == null) {
          _d.ingredients.add(res);
        } else {
          final old = _d.ingredients[index];
          if ((res.grams - old.grams).abs() > 0.05) {
            res.portion = '';
            res.count = null;
            res.unit = '';
          }
          _d.ingredients[index] = res;
        }
      }
      _d.portionSummary = '';
      _d.override = null;
    });
    if (hadOverride)
      _envBanner(context, 'info', 'Totals follow your ingredients again');
  }

  Future<void> _save() async {
    if (_saving || _analyzing) return;
    final name = _nameC.text.trim();
    if (name.isEmpty) {
      setState(() => _editingName = true);
      _nameF.requestFocus();
      _envBanner(context, 'error', 'Name your meal',
          message: 'Add a name before saving.');
      return;
    }
    _d.name = name;
    if (_d.eaten.kcal <= 0 && _d.ingredients.isEmpty) {
      _envBanner(context, 'error', 'Nothing to save yet',
          message: 'Add an ingredient or enter the nutrition.');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(_d);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _envBanner(context, 'error', 'Meal not saved',
          message: 'Your photo and edits are still here.',
          actionLabel: 'Retry',
          onAction: _save);
    }
  }

  /// Runs a saved-meal action (duplicate / delete) with the page locked; the callback closes the page on success.
  Future<void> _run(Future<void> Function() f, String failed) async {
    setState(() => _saving = true);
    try {
      await f();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _envBanner(context, 'error', failed,
          message: 'Check your connection and try again.');
    }
  }

  Future<void> _more() async {
    final a = await _showEnvSheet<String>(
      context,
      (ctx) => SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            Text('Meal options', style: _serif(24)),
            const SizedBox(height: 12),
            if (widget.onDuplicate != null) ...[
              _Btn('Duplicate Meal', () => Navigator.pop(ctx, 'dup'),
                  kind: _BtnKind.gray, icon: Icons.copy_outlined, height: 52),
              const SizedBox(height: 8),
            ],
            if (widget.onDelete != null)
              _Btn('Delete Meal', () => Navigator.pop(ctx, 'del'),
                  kind: _BtnKind.gray, icon: Icons.delete_outline, height: 52),
          ])),
      maxHeight: 0.7,
    );
    if (!mounted || a == null) return;
    if (a == 'dup') {
      final n = _nameC.text.trim();
      if (n.isNotEmpty) _d.name = n;
      return _run(() => widget.onDuplicate!(_d), 'Meal not duplicated');
    }
    final sure = await _showEnvSheet<bool>(
      context,
      (ctx) => SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            Text('Delete this meal?', style: _serif(24)),
            const SizedBox(height: 6),
            const Text(
                'It will be removed from your log and your coach won’t see it anymore. This can’t be undone.',
                style: TextStyle(fontSize: 15, color: _kGray, height: 1.35)),
            const SizedBox(height: 16),
            _Btn('Delete Meal', () => Navigator.pop(ctx, true),
                kind: _BtnKind.black, height: 54),
            const SizedBox(height: 8),
            _Btn('Cancel', () => Navigator.pop(ctx, false),
                kind: _BtnKind.gray, height: 50),
          ])),
      maxHeight: 0.7,
    );
    if (sure == true && mounted)
      return _run(widget.onDelete!, 'Meal not deleted');
  }

  void _preview() {
    Navigator.of(context, rootNavigator: true).push(PageRouteBuilder(
      opaque: false,
      pageBuilder: (c, a, b) => GestureDetector(
        onTap: () => Navigator.pop(c),
        child: ColoredBox(
          color: Colors.black,
          child: SafeArea(
              child: InteractiveViewer(
                  maxScale: 4,
                  child: widget.photo != null
                      ? Center(
                          child:
                              Image.memory(widget.photo!, fit: BoxFit.contain))
                      : SizedBox.expand(
                          child: _MealThumb(
                              src: widget.photoSrc,
                              cacheWidth: 1600,
                              fit: BoxFit.contain)))),
        ),
      ),
      transitionsBuilder: (c, a, b, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }

  // ---------- pieces ----------

  bool get _hasPhoto => widget.photo != null || widget.photoSrc.isNotEmpty;

  /// Full-bleed photo from the very top of the screen (behind the status bar), with a light scrim at the
  /// top so the overlaid back / close icons stay readable on any image.
  Widget _hero(MediaQueryData mq) {
    final photo = widget.photo;
    final h = (mq.size.width * 0.92).clamp(260.0, 460.0) + mq.padding.top * 0.5;
    return Semantics(
      label: 'Your meal photo. Double tap to view full screen.',
      button: true,
      child: GestureDetector(
        onTap: _analyzing ? null : _preview,
        child: SizedBox(
          height: h,
          child: Stack(fit: StackFit.expand, children: [
            if (photo != null)
              Image.memory(photo,
                  fit: BoxFit.cover, gaplessPlayback: true, cacheWidth: 1400)
            else
              ColoredBox(
                  color: _kSubtle,
                  child: _MealThumb(src: widget.photoSrc, cacheWidth: 1400)),
            IgnorePointer(
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  height: mq.padding.top + 72,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x59000000), Color(0x00000000)]),
                  ),
                ),
              ),
            ),
            if (_analyzing)
              Container(
                color: const Color(0x8C000000),
                alignment: Alignment.center,
                child: const Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(
                      width: 30,
                      height: 30,
                      child: CircularProgressIndicator(
                          strokeWidth: 3, color: Colors.white)),
                  SizedBox(height: 14),
                  Text('Analyzing your meal…',
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  SizedBox(height: 4),
                  Text('Identifying ingredients and estimating nutrition',
                      style: TextStyle(fontSize: 13, color: Colors.white70)),
                ]),
              ),
          ]),
        ),
      ),
    );
  }

  /// Back / close (or the saved-meal menu) placed directly over the photo.
  Widget _nav(MediaQueryData mq) {
    final onPhoto = _hasPhoto;
    final c = onPhoto ? Colors.white : _kInk;
    const shadow = [Shadow(color: Color(0x66000000), blurRadius: 8)];
    Widget btn(IconData i, String tip, VoidCallback? f) => IconButton(
          onPressed: _saving ? null : f,
          tooltip: tip,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(i, color: c, size: 24, shadows: onPhoto ? shadow : null),
        );
    return Padding(
      padding: EdgeInsets.fromLTRB(4, mq.padding.top + 2, 4, 0),
      child: Row(children: [
        btn(Icons.arrow_back_ios_new, _saved ? 'Back' : 'Back to photo',
            _saved ? widget.onClose : widget.onBack),
        const Spacer(),
        if (_saved && (widget.onDuplicate != null || widget.onDelete != null))
          btn(Icons.more_horiz, 'Meal options', _more)
        else
          btn(Icons.close, 'Close', widget.onClose),
      ]),
    );
  }

  Widget _pick(IconData icon, String text, VoidCallback onTap, String label) =>
      Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 19, color: _kGray),
              const SizedBox(width: 6),
              Flexible(
                  child: Text(text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _kInk))),
              const SizedBox(width: 2),
              const Icon(Icons.expand_more, size: 18, color: _kGray),
            ]),
          ),
        ),
      );

  static String _dayLabel(DateTime l) {
    final now = DateTime.now();
    final d = DateTime(l.year, l.month, l.day),
        t = DateTime(now.year, now.month, now.day);
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    if (d == t) return 'Today';
    if (d == t.subtract(const Duration(days: 1))) return 'Yesterday';
    return '${months[l.month - 1]} ${l.day}';
  }

  Widget _meta() {
    final l = _d.loggedAt;
    final when = '${_dayLabel(l)}, ${_hmLabel(l)}';
    return Row(children: [
      Flexible(
          child: _pick(Icons.restaurant, _cap(_d.mealType), _pickType,
              'Meal category: ${_cap(_d.mealType)}. Change')),
      Container(
          width: 1,
          height: 18,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          color: _kLine),
      Flexible(
          child: _pick(Icons.calendar_today_outlined, when, _pickTime,
              'Time eaten: $when. Change')),
    ]);
  }

  Widget _nameRow() {
    if (_editingName) {
      return TextField(
        controller: _nameC,
        focusNode: _nameF,
        autofocus: true,
        maxLength: 80,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(
            fontSize: 26, fontWeight: FontWeight.w700, color: _kInk),
        decoration: const InputDecoration(
            counterText: '',
            isDense: true,
            hintText: 'Meal name',
            border: InputBorder.none),
        onSubmitted: (v) => setState(() {
          _d.name = v.trim();
          _editingName = false;
        }),
        onTapOutside: (_) => setState(() {
          _d.name = _nameC.text.trim();
          _editingName = false;
          _nameF.unfocus();
        }),
      );
    }
    final n = _nameC.text.trim();
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _editingName = true),
          child: Text(n.isEmpty ? 'Name this meal' : n,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  letterSpacing: -0.3,
                  color: n.isEmpty ? _kGray : _kInk)),
        ),
      ),
      IconButton(
        onPressed: () => setState(() => _editingName = true),
        tooltip: 'Edit meal name',
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        icon: const Icon(Icons.edit_outlined, size: 21, color: _kGray),
      ),
    ]);
  }

  Widget _stepBtn(IconData i, VoidCallback? f, String label) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: f,
        child: InkResponse(
          onTap: f,
          radius: 24,
          child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(i,
                  size: 24,
                  color: f == null ? const Color(0xFFC4C4CA) : _kInk)),
        ),
      );

  Widget _servingsRow() {
    final s = _d.servings;
    return Row(children: [
      const Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Servings',
              style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w700, color: _kInk)),
          SizedBox(height: 2),
          Text('How much of this you ate',
              style: TextStyle(fontSize: 13, color: _kGray)),
        ]),
      ),
      _stepBtn(
          Icons.remove,
          s <= _MealDraft.minServings
              ? null
              : () => _changed(() => _d.stepServings(-1)),
          'Fewer servings'),
      SizedBox(
        width: 48,
        child: Text(_num1(s),
            textAlign: TextAlign.center,
            semanticsLabel: '${_num1(s)} servings',
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.w700, color: _kInk)),
      ),
      _stepBtn(
          Icons.add,
          s >= _MealDraft.maxServings
              ? null
              : () => _changed(() => _d.stepServings(1)),
          'More servings'),
    ]);
  }

  Widget _macro(String label, double g) => Expanded(
        child: Column(children: [
          Text('${g.round()}g',
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w700, color: _kInk)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 13, color: _kGray)),
        ]),
      );

  /// Calories, macros and the estimate note, directly on the page surface (no card).
  Widget _nutrition() {
    final e = _d.eaten;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Text('${e.kcal.round()}',
            style: const TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.w700,
                color: _kInk,
                height: 1,
                letterSpacing: -0.5)),
        const SizedBox(width: 6),
        const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text('kcal',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: _kGray))),
        const Spacer(),
        IconButton(
            onPressed: _editTotals,
            icon: const Icon(Icons.edit_outlined, size: 21, color: _kGray),
            tooltip: 'Edit nutrition'),
      ]),
      const SizedBox(height: 18),
      Row(children: [
        _macro('Protein', e.protein),
        _macro('Carbs', e.carbs),
        _macro('Fat', e.fat)
      ]),
      const SizedBox(height: 16),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Icons.info_outline, size: 15, color: _kGray)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
              _d.override != null
                  ? 'Using the nutrition you entered.'
                  : _d.aiEstimated
                      ? 'AI estimate from your photo. Amounts may not be exact.'
                      : 'Calculated from your ingredients.',
              style: const TextStyle(fontSize: 13, color: _kGray)),
        ),
      ]),
    ]);
  }

  Widget _ingredientRow(int i) {
    final g = _d.ingredients[i];
    final k = _d.servings;
    return Semantics(
      button: true,
      label:
          '${g.name}, ${_num1(g.grams * k)} grams, ${(g.kcal * k).round()} calories${g.portion.isNotEmpty && k == 1 ? ', ${g.portion}' : ''}. Edit',
      excludeSemantics: true,
      onTap: () => _editIngredient(i),
      child: InkWell(
        onTap: () => _editIngredient(i),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _kInk)),
                    const SizedBox(height: 2),
                    Text(
                        '${_num1(g.grams * k)} g — ${(g.kcal * k).round()} kcal',
                        style: const TextStyle(fontSize: 14, color: _kGray)),
                    if (g.portion.isNotEmpty && k == 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(g.portion,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, height: 1.3, color: _kInk)),
                      ),
                  ]),
            ),
            const Icon(Icons.chevron_right, color: _kGray, size: 22),
          ]),
        ),
      ),
    );
  }

  Widget _ingredients() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(
            child: Text('Ingredients',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700, color: _kInk))),
        TextButton.icon(
          onPressed: () => _editIngredient(null),
          icon: const Icon(Icons.add, size: 18, color: _kOrange),
          label: const Text('Add',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700, color: _kOrange)),
        ),
      ]),
      if (_d.portionSummary.isNotEmpty && _d.ingredients.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(_d.portionSummary,
              style:
                  const TextStyle(fontSize: 14.5, height: 1.4, color: _kGray)),
        ),
      if (_d.ingredients.isEmpty)
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text('No ingredients. Add what you ate.',
                style: TextStyle(fontSize: 14, color: _kGray)))
      else
        for (var i = 0; i < _d.ingredients.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: _kLine),
          _ingredientRow(i),
        ],
    ]);
  }

  Widget _feedback() {
    return Column(
        key: _feedbackKey,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Coach feedback',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w700, color: _kInk)),
          const SizedBox(height: 10),
          for (final f in widget.feedback)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                  color: const Color(0xFFFFF1E6),
                  borderRadius: BorderRadius.circular(14)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(
                            text:
                                '${f.isNotEmpty && f[0].trim().isNotEmpty ? f[0].trim() : 'Coach'}: ',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, color: _kOrange)),
                        TextSpan(text: f.length > 1 ? f[1] : ''),
                      ]),
                      style: const TextStyle(
                          fontSize: 15, height: 1.35, color: _kInk),
                    ),
                    if (widget.onReply != null && f.length > 1)
                      _replyLink(() => widget.onReply!(f[1])),
                  ]),
            ),
        ]);
  }

  Widget _failed() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: _kSubtle, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Couldn’t analyze this meal',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w700, color: _kInk)),
        const SizedBox(height: 6),
        Text(_analyzeErr ?? '',
            style: const TextStyle(fontSize: 15, color: _kGray, height: 1.35)),
        const SizedBox(height: 14),
        _Btn('Try Again', _analyze, kind: _BtnKind.orange, height: 50),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: _Btn('Enter Manually', widget.onManual,
                  kind: _BtnKind.gray, height: 48)),
          const SizedBox(width: 8),
          Expanded(
              child: _Btn('Retake', widget.onBack,
                  kind: _BtnKind.gray, height: 48)),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final ready = !_analyzing && _analyzeErr == null;
    final photo = _hasPhoto;
    return Material(
      color: Colors.white,
      child: Column(children: [
        Expanded(
          child: Stack(children: [
            SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (photo)
                      _hero(mq)
                    else
                      SizedBox(height: mq.padding.top + 52),
                    // One continuous surface, its rounded top lapping over the photo.
                    Transform.translate(
                      offset: Offset(0, photo ? -22 : 0),
                      child: Container(
                        decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.vertical(
                                top: Radius.circular(24))),
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_analyzeErr != null) _failed(),
                              if (_analyzing) const SizedBox(height: 120),
                              if (ready) ...[
                                _meta(),
                                const SizedBox(height: 10),
                                _nameRow(),
                                const SizedBox(height: 14),
                                _servingsRow(),
                                const Divider(height: 34, color: _kLine),
                                _nutrition(),
                                const Divider(height: 36, color: _kLine),
                                _ingredients(),
                                if (widget.feedback.isNotEmpty) ...[
                                  const SizedBox(height: 22),
                                  _feedback(),
                                ],
                              ],
                            ]),
                      ),
                    ),
                  ]),
            ),
            Positioned(left: 0, right: 0, top: 0, child: _nav(mq)),
          ]),
        ),
        if (ready)
          Container(
            padding: EdgeInsets.fromLTRB(20, 10, 20,
                mq.viewInsets.bottom > 0 ? 10 : mq.padding.bottom + 12),
            decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: _kLine))),
            child: Row(children: [
              Expanded(
                  flex: 2,
                  child: _Btn('Fix Results', _saving ? null : _fix,
                      kind: _BtnKind.outline,
                      icon: Icons.auto_awesome,
                      height: 54)),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: _Btn(
                    _saving
                        ? 'Saving…'
                        : (_saved ? 'Save Changes' : 'Save Meal'),
                    _saving ? null : _save,
                    kind: _BtnKind.orange,
                    height: 54),
              ),
            ]),
          ),
      ]),
    );
  }
}

/// iOS Clock-style time sheet: close · "Select Time" · orange check; a day row; hour / minute / AM-PM wheels
/// sharing one neutral selection band. Hours and minutes loop. Pops the chosen DateTime, or null.
class _MealTimeSheet extends StatefulWidget {
  const _MealTimeSheet({required this.initial});
  final DateTime initial;
  @override
  State<_MealTimeSheet> createState() => _MealTimeSheetState();
}

class _MealTimeSheetState extends State<_MealTimeSheet> {
  late DateTime _day =
      DateTime(widget.initial.year, widget.initial.month, widget.initial.day);
  late int _h12 =
      widget.initial.hour % 12 == 0 ? 12 : widget.initial.hour % 12; // 1..12
  late int _min = widget.initial.minute;
  late bool _pm = widget.initial.hour >= 12;
  late final _hc = FixedExtentScrollController(initialItem: _h12 - 1);
  late final _mc = FixedExtentScrollController(initialItem: _min);
  late final _pc = FixedExtentScrollController(initialItem: _pm ? 1 : 0);

  @override
  void dispose() {
    _hc.dispose();
    _mc.dispose();
    _pc.dispose();
    super.dispose();
  }

  /// 12 AM is midnight (0), 12 PM is noon (12). Local time, so the device's time zone and DST apply.
  DateTime get _value => DateTime(
      _day.year, _day.month, _day.day, (_h12 % 12) + (_pm ? 12 : 0), _min);

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  void _shiftDay(int d) {
    final next = DateTime(_day.year, _day.month, _day.day + d);
    if (next.isAfter(_today)) return;
    HapticFeedback.selectionClick();
    setState(() => _day = next);
  }

  Widget _wheel(
      {required FixedExtentScrollController c,
      required int count,
      required int sel,
      required bool loop,
      required String Function(int) label,
      required ValueChanged<int> onPick,
      required String name}) {
    return Semantics(
      label: name,
      child: SizedBox(
        width: 72,
        child: CupertinoPicker(
          scrollController: c,
          itemExtent: 42,
          looping: loop,
          squeeze: 1.1,
          diameterRatio: 1.4,
          selectionOverlay: const SizedBox.shrink(),
          onSelectedItemChanged: (i) {
            HapticFeedback.selectionClick();
            setState(() => onPick(i % count));
          },
          children: [
            for (var i = 0; i < count; i++)
              Center(
                child: Builder(builder: (_) {
                  final raw = (i - sel).abs();
                  final d =
                      loop ? (raw < count - raw ? raw : count - raw) : raw;
                  return Text(label(i),
                      style: TextStyle(
                        fontSize: d == 0 ? 24 : 21,
                        fontWeight: d == 0 ? FontWeight.w600 : FontWeight.w400,
                        color: d == 0
                            ? _kInk
                            : _kGray.withOpacity(d == 1
                                ? 0.7
                                : d == 2
                                    ? 0.42
                                    : 0.22),
                      ));
                }),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canForward = _day.isBefore(_today);
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              tooltip: 'Cancel',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: const Icon(Icons.close, color: _kInk, size: 24),
            ),
            const Expanded(
                child: Text('Select Time',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _kInk))),
            Semantics(
              button: true,
              label: 'Done',
              excludeSemantics: true,
              onTap: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context, _value);
              },
              child: Material(
                color: _kOrange,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(context, _value);
                  },
                  child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.check, color: Colors.white, size: 24)),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
                onPressed: () => _shiftDay(-1),
                tooltip: 'Previous day',
                icon: const Icon(Icons.chevron_left, color: _kInk)),
            SizedBox(
              width: 150,
              child: Text(_dayText(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: _kInk)),
            ),
            IconButton(
              onPressed: canForward ? () => _shiftDay(1) : null,
              tooltip: 'Next day',
              icon: Icon(Icons.chevron_right,
                  color: canForward ? _kInk : const Color(0xFFC4C4CA)),
            ),
          ]),
          const SizedBox(height: 6),
          SizedBox(
            height: 210,
            child: Stack(alignment: Alignment.center, children: [
              // One band across all three columns, like the iOS alarm picker.
              Container(
                height: 42,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                    color: const Color(0x0F0B0B0B),
                    borderRadius: BorderRadius.circular(12)),
              ),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _wheel(
                    c: _hc,
                    count: 12,
                    sel: _h12 - 1,
                    loop: true,
                    label: (i) => '${i + 1}',
                    onPick: (i) => _h12 = i + 1,
                    name: 'Hour'),
                _wheel(
                    c: _mc,
                    count: 60,
                    sel: _min,
                    loop: true,
                    label: (i) => i.toString().padLeft(2, '0'),
                    onPick: (i) => _min = i,
                    name: 'Minute'),
                _wheel(
                    c: _pc,
                    count: 2,
                    sel: _pm ? 1 : 0,
                    loop: false,
                    label: (i) => i == 0 ? 'AM' : 'PM',
                    onPick: (i) => _pm = i == 1,
                    name: 'AM or PM'),
              ]),
            ]),
          ),
          const SizedBox(height: 8),
        ]);
  }

  String _dayText() {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final base = '${months[_day.month - 1]} ${_day.day}';
    if (_day == _today) return 'Today, $base';
    if (_day == _today.subtract(const Duration(days: 1)))
      return 'Yesterday, $base';
    return '${days[_day.weekday - 1]}, $base';
  }
}

class _MrField extends StatelessWidget {
  const _MrField(this.label, this.c, {this.number = true, this.onChanged});
  final String label;
  final TextEditingController c;
  final bool number;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          onChanged: onChanged,
          keyboardType: number
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          textCapitalization:
              number ? TextCapitalization.none : TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            fillColor: const Color(0xFFF5F5F5),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none),
          ),
        ),
      );
}

/// Add or edit one ingredient. Pops a _MealIng, 'delete', or null. New ingredients can be looked up in the
/// USDA list (mealScanApi "search"); changing grams rescales the nutrition unless the user typed it.
class _IngredientSheet extends StatefulWidget {
  const _IngredientSheet(
      {this.initial, required this.perServing, required this.api});
  final _MealIng? initial;
  final bool perServing;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> data) api;
  @override
  State<_IngredientSheet> createState() => _IngredientSheetState();
}

class _IngredientSheetState extends State<_IngredientSheet> {
  late final TextEditingController _name, _grams, _kcal, _p, _c, _f;
  final _q = TextEditingController();
  // Nutrition per gram, used to rescale when grams change. Null once the user types nutrition themselves.
  _Macros? _perGram;
  String _source = 'manual';
  String? _usdaId;
  List<Map> _hits = [];
  bool _searching = false;
  String? _err;
  Timer? _debounce;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    String v(double x) => x == 0 && i == null ? '' : _num1(x);
    _name = TextEditingController(text: i?.name ?? '');
    _grams = TextEditingController(text: i == null ? '' : _num1(i.grams));
    _kcal =
        TextEditingController(text: i == null ? '' : i.kcal.round().toString());
    _p = TextEditingController(text: v(i?.protein ?? 0));
    _c = TextEditingController(text: v(i?.carbs ?? 0));
    _f = TextEditingController(text: v(i?.fat ?? 0));
    if (i != null && i.grams > 0)
      _perGram = _Macros(i.kcal / i.grams, i.protein / i.grams,
          i.carbs / i.grams, i.fat / i.grams);
    _source = i?.source ?? 'manual';
    _usdaId = i?.usdaId;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    for (final c in [_name, _grams, _kcal, _p, _c, _f, _q]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _n(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  void _onGrams(String _) {
    final g = _n(_grams);
    final pg = _perGram;
    if (g == null || g <= 0 || pg == null) return;
    _kcal.text = (pg.kcal * g).round().toString();
    _p.text = _num1(pg.protein * g);
    _c.text = _num1(pg.carbs * g);
    _f.text = _num1(pg.fat * g);
  }

  void _typedNutrition(String _) {
    _perGram = null;
    _source = 'manual';
  }

  void _search(String q) {
    _debounce?.cancel();
    if (q.trim().length < 2) return setState(() => _hits = []);
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final my = ++_seq;
      setState(() => _searching = true);
      try {
        final res = await widget.api({'action': 'search', 'query': q.trim()});
        if (!mounted || my != _seq) return;
        setState(() {
          _hits = (res['foods'] is List ? res['foods'] as List : const [])
              .whereType<Map>()
              .toList();
          _searching = false;
        });
      } catch (_) {
        if (!mounted || my != _seq) return;
        setState(() {
          _hits = [];
          _searching = false;
        });
      }
    });
  }

  void _pick(Map f) {
    final p = f['per100g'] is Map ? f['per100g'] as Map : const {};
    setState(() {
      _name.text = '${f['name'] ?? ''}';
      _perGram = _Macros(_dbl(p['kcal']) / 100, _dbl(p['protein']) / 100,
          _dbl(p['carbs']) / 100, _dbl(p['fat']) / 100);
      _source = 'usda';
      _usdaId = '${f['id'] ?? ''}';
      if ((_n(_grams) ?? 0) <= 0) _grams.text = '100';
      _onGrams('');
      _hits = [];
      _q.clear();
    });
  }

  void _done() {
    final name = _name.text.trim();
    final g = _n(_grams),
        k = _n(_kcal),
        p = _n(_p) ?? 0,
        c = _n(_c) ?? 0,
        f = _n(_f) ?? 0;
    String? e;
    if (name.isEmpty) {
      e = 'Name the ingredient.';
    } else if (g == null || g <= 0 || g > 5000) {
      e = 'Enter the amount in grams.';
    } else if (k == null ||
        k < 0 ||
        k > 10000 ||
        [p, c, f].any((x) => x < 0 || x > 1000)) {
      e = 'Enter calories and macros as positive numbers.';
    }
    if (e != null) return setState(() => _err = e);
    Navigator.pop(
        context,
        _MealIng(
            name: name,
            grams: g!,
            kcal: k!,
            protein: p,
            carbs: c,
            fat: f,
            source: _source,
            usdaId: _usdaId));
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.initial != null;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(editing ? 'Edit ingredient' : 'Add ingredient',
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w700, color: _kInk)),
            if (widget.perServing)
              const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text('Amounts for 1 serving.',
                      style: TextStyle(fontSize: 14, color: _kGray))),
            const SizedBox(height: 14),
            if (!editing) ...[
              TextField(
                controller: _q,
                onChanged: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search foods (e.g. avocado)',
                  prefixIcon: const Icon(Icons.search, color: _kGray),
                  suffixIcon: _searching
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: _kOrange)))
                      : null,
                  filled: true,
                  fillColor: const Color(0xFFF5F5F5),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none),
                ),
              ),
              for (final h in _hits.take(6))
                InkWell(
                  onTap: () => _pick(h),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                    child: Row(children: [
                      Expanded(
                          child: Text('${h['name']}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontSize: 15, color: _kInk))),
                      Text(
                          '${_dbl((h['per100g'] as Map?)?['kcal']).round()} kcal/100g',
                          style: const TextStyle(fontSize: 13, color: _kGray)),
                    ]),
                  ),
                ),
              const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text('Or enter it yourself',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _kGray))),
            ],
            _MrField('Name', _name, number: false),
            _MrField('Amount (g)', _grams, onChanged: _onGrams),
            _MrField('Calories', _kcal, onChanged: _typedNutrition),
            Row(children: [
              Expanded(
                  child:
                      _MrField('Protein (g)', _p, onChanged: _typedNutrition)),
              const SizedBox(width: 10),
              Expanded(
                  child: _MrField('Carbs (g)', _c, onChanged: _typedNutrition)),
              const SizedBox(width: 10),
              Expanded(
                  child: _MrField('Fat (g)', _f, onChanged: _typedNutrition)),
            ]),
            if (_err != null)
              Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_err!,
                      style: const TextStyle(
                          color: Color(0xFFD32F2F),
                          fontWeight: FontWeight.w600))),
            _Btn(editing ? 'Save Ingredient' : 'Add Ingredient', _done,
                kind: _BtnKind.orange, height: 54),
            if (editing) ...[
              const SizedBox(height: 8),
              _Btn('Remove Ingredient', () => Navigator.pop(context, 'delete'),
                  kind: _BtnKind.gray, height: 50),
            ],
          ]),
    );
  }
}

// SAVED MEAL SCREEN (client app, EnvisionDashboard). Phase 3 of the food logging redesign, 2026-12-07.
// Tapping a meal card opens the scan result page in saved-meal mode (meal_result_block.dart, `existing:`):
// photo, meal type / time, name, servings, nutrition, Fix Results, ingredients, coach feedback,
// Save Changes, and a menu with Duplicate / Delete. The live FlutterFlow code is the source of truth.
//
// Live edits besides appending the two functions below:
// 1. _mealRowBase: `onTap: w.onMealTap == null ? null : () => w.onMealTap!(),` -> `onTap: () => _openMeal(i),`
// 2. _EnvisionDashboardState gets _openMeal (below, after _mealRow).
// 3. _MealThumb gets `this.fit = BoxFit.cover` (used by the full-screen photo preview).
//
// The list refreshes by itself: food_logs is a live listener, so updates, copies and deletes show at once.

// ---- _EnvisionDashboardState, after _mealRow ----
//   Future<void> _openMeal(int i) async {
//     if (i >= _mealRefs.length) return;
//     final ref = _mealRefs[i];
//     final m = _food.firstWhere((f) => f['__ref'] is DocumentReference && (f['__ref'] as DocumentReference).id == ref.id,
//         orElse: () => <String, dynamic>{});
//     if (m.isEmpty) return;
//     final fb = _commentsFor(ref.id)
//         .map((c) => [_firstName(_person(c['authorRef'] ?? c['coachRef'])), (c['content'] ?? '').toString()])
//         .toList();
//     await _openSavedMeal(context, ref, m, fb);
//   }

/// mealScanApi over HTTPS with the signed-in user's ID token (callable protocol: {data} in, {result} or
/// {error} out). cloud_functions isn't available to FlutterFlow custom code.
Future<Map<String, dynamic>> _mealScanCall(Map<String, dynamic> data) async {
  final token = await FirebaseAuth.instance.currentUser?.getIdToken();
  if (token == null) throw '[UNAUTHENTICATED] Please sign in again.';
  final res = await http
      .post(
        Uri.parse(
            'https://us-central1-envision-8wd5is.cloudfunctions.net/mealScanApi'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: jsonEncode({'data': data}),
      )
      .timeout(const Duration(seconds: 75));
  dynamic body;
  try {
    body = jsonDecode(utf8.decode(res.bodyBytes));
  } catch (_) {
    throw '[UNAVAILABLE] The meal scanner is busy. Try again, or enter the meal manually.';
  }
  if (body is Map && body['error'] is Map) {
    final e = body['error'] as Map;
    throw '[${e['status'] ?? 'ERROR'}] ${e['message'] ?? 'Request failed.'}';
  }
  final r = body is Map ? body['result'] : null;
  return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
}

/// Opens one saved meal. Save updates the same doc; Duplicate logs a copy now (same photo); Delete removes
/// the log, and its photo too once no other log uses it.
Future<void> _openSavedMeal(BuildContext context, DocumentReference ref,
    Map<String, dynamic> m, List<List<String>> feedback,
    {bool toFeedback = false, void Function(String text)? onReply}) async {
  final at = m['logged_at'] is Timestamp
      ? (m['logged_at'] as Timestamp).toDate()
      : DateTime.now();
  final source = '${m['source'] ?? 'manual'}';
  final result = await Navigator.of(context, rootNavigator: true)
      .push<String>(PageRouteBuilder<String>(
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (ctx, a, b) => _MealResultPage(
      photo: null,
      photoSrc: _mealImg(m),
      existing: m,
      feedback: feedback,
      toFeedback: toFeedback,
      onReply: onReply,
      mimeType: 'image/jpeg',
      day: at,
      api: _mealScanCall,
      onSave: (d) async {
        await _queued(ref.update({
          ...d.toDoc(source: source),
          'logged_at': Timestamp.fromDate(d.loggedAt),
          'updated_at': FieldValue.serverTimestamp(),
        }));
        if (ctx.mounted) Navigator.pop(ctx, 'saved');
      },
      onDuplicate: (d) async {
        final now = DateTime.now();
        final copy = <String, dynamic>{
          for (final e in m.entries)
            if (!e.key.startsWith('__')) e.key: e.value,
          ...d.toDoc(source: source),
          'logged_at': Timestamp.fromDate(now),
          'meal_type': _mealTypeFor(now),
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        };
        await _queued(
            FirebaseFirestore.instance.collection('food_logs').doc().set(copy));
        if (ctx.mounted) Navigator.pop(ctx, 'duplicated');
      },
      onDelete: () async {
        await _queued(ref.delete());
        final path = '${m['image_path'] ?? ''}';
        if (path.startsWith('meal_photos/')) {
          try {
            final others = await FirebaseFirestore.instance
                .collection('food_logs')
                .where('client', isEqualTo: m['client'])
                .where('image_path', isEqualTo: path)
                .limit(1)
                .get();
            if (others.docs.isEmpty) {
              await FirebaseStorage.instance.ref(path).delete();
              _kMealUrls.remove(path);
            }
          } catch (_) {} // the log is gone either way; a leftover photo stays private
        }
        if (ctx.mounted) Navigator.pop(ctx, 'deleted');
      },
      onBack: () => Navigator.pop(ctx),
      onManual: () => Navigator.pop(ctx),
      onClose: () => Navigator.pop(ctx),
    ),
    transitionsBuilder: (ctx, a, b, child) {
      final t = CurvedAnimation(
          parent: a,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic);
      return FadeTransition(
          opacity: t,
          child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.04), end: Offset.zero)
                  .animate(t),
              child: child));
    },
  ));
  if (!context.mounted) return;
  if (result == 'saved') _envBanner(context, 'success', 'Meal updated');
  if (result == 'duplicated')
    _envBanner(context, 'success', 'Meal duplicated',
        message: 'Logged again for today.');
  if (result == 'deleted') _envBanner(context, 'success', 'Meal deleted');
}

/// Meal card subtitle: "Lunch · 12:42 PM · 42g P · 65g C · 18g F".
String _mealLine(Map<String, dynamic> m) {
  final parts = <String>[];
  final t = (m['meal_type'] ?? '').toString();
  if (t.isNotEmpty && t != 'meal') parts.add(_cap(t));
  final at = m['logged_at'];
  if (at is Timestamp) parts.add(_hmLabel(at.toDate()));
  int g(String k) => m[k] is num ? (m[k] as num).round() : 0;
  parts.add('${g('protein')}g P · ${g('carbs')}g C · ${g('fat')}g F');
  return parts.join(' · ');
}

/// One logged meal in a list: the client's photo, name and calories, category · time, and protein / carbs / fat
/// with the Nutrition dashboard's own macro icons. The whole card opens the meal. Reads a food_logs row as
/// stored; values that are missing show as "—", never 0. Reusable for any list of meals (history, coach view).
class _MealLogCard extends StatelessWidget {
  const _MealLogCard(
      {required this.meal, required this.onTap, this.comments = 0});
  final Map<String, dynamic> meal;
  final VoidCallback onTap;
  final int
      comments; // coach comments on this meal; shown only when there are some

  static String _g(dynamic v) => v is num ? '${v.round()}g' : '—';

  @override
  Widget build(BuildContext context) {
    final m = meal;
    final type = (m['meal_type'] ?? '').toString();
    final desc = (m['description'] ?? '').toString().trim();
    final name = desc.isNotEmpty
        ? desc
        : (type.isEmpty || type == 'meal' ? 'Meal' : _cap(type));
    final kcal = m['calories'] is num
        ? '${(m['calories'] as num).round()} kcal'
        : '— kcal';
    final at = m['logged_at'];
    final sub = [
      if (type.isNotEmpty && type != 'meal') _cap(type),
      if (at is Timestamp) _hmLabel(at.toDate()),
    ].join(' · ');
    Widget macro(IconData icon, dynamic v, String label) => Semantics(
          label: '$label ${_g(v)}',
          excludeSemantics: true,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 16, color: _kInk),
            const SizedBox(width: 4),
            Text(_g(v),
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: _kInk)),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          highlightColor: const Color(0x0A000000),
          splashColor: const Color(0x08000000),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFEDEDF0))),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                    width: 76,
                    height: 76,
                    child: ColoredBox(
                        color: _kSubtle,
                        child: _MealThumb(
                            src: _mealImg(m),
                            generic: '${m['image_key'] ?? ''}',
                            mealId: m['__ref'] is DocumentReference
                                ? (m['__ref'] as DocumentReference).id
                                : ''))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                          child: Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: _kInk)),
                        ),
                        const SizedBox(width: 8),
                        Text(kcal,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: _kInk)),
                        const Icon(Icons.chevron_right,
                            size: 20, color: _kGray),
                      ]),
                      const SizedBox(height: 2),
                      Row(children: [
                        Expanded(
                            child: Text(sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 13.5, color: _kGray))),
                        if (comments > 0)
                          Semantics(
                            label:
                                '$comments coach ${comments == 1 ? 'comment' : 'comments'}',
                            excludeSemantics: true,
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.chat_bubble_outline,
                                  size: 15, color: _kGray),
                              const SizedBox(width: 3),
                              Text('$comments',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: _kGray)),
                              const SizedBox(width: 6),
                            ]),
                          ),
                      ]),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          macro(
                              Icons.hexagon_outlined, m['protein'], 'Protein'),
                          const SizedBox(width: 14),
                          macro(Icons.bakery_dining_outlined, m['carbs'],
                              'Carbs'),
                          const SizedBox(width: 14),
                          macro(Icons.water_drop_outlined, m['fat'], 'Fat'),
                        ]),
                      ),
                    ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ================= Progress (v2, 2026-12-09) =================
// Calculations live here (one place, unit-tested), the screen only formats them.

class _WPoint {
  const _WPoint(this.t, this.kg);
  final DateTime t;
  final double kg;
}

/// Weigh-ins from body_measurements, oldest first, in kg. Rows without a real weight are ignored.
List<_WPoint> _pWeights(List<Map<String, dynamic>> rows) {
  final out = <_WPoint>[];
  for (final m in rows) {
    final at = m['measured_at'];
    final w = m['weight'];
    if (at is! Timestamp || w is! num || w <= 0) continue;
    final kg =
        (m['weight_unit'] ?? 'lb').toString().toLowerCase().startsWith('k')
            ? w.toDouble()
            : w / 2.20462;
    out.add(_WPoint(at.toDate(), kg));
  }
  out.sort((a, b) => a.t.compareTo(b.t));
  return out;
}

/// Change over the last [days] (0 = all time): from the last weigh-in at or before the window start
/// (else the first one inside it) to the latest. Null without two real weigh-ins.
({double from, double to})? _pChange(
    List<_WPoint> pts, int days, DateTime now) {
  if (pts.length < 2) return null;
  _WPoint base = pts.first;
  if (days > 0) {
    final start =
        DateTime(now.year, now.month, now.day).subtract(Duration(days: days));
    final before = pts.where((p) => !p.t.isAfter(start)).toList();
    if (before.isNotEmpty) {
      base = before.last;
    } else {
      base =
          pts.firstWhere((p) => !p.t.isBefore(start), orElse: () => pts.first);
    }
  }
  if (identical(base, pts.last)) return null;
  return (from: base.kg, to: pts.last.kg);
}

/// -1 = lose, 1 = gain, 0 = maintain (target within 0.5 kg of the start), null = no goal.
int? _pGoalDir(double startKg, double? targetKg) {
  if (targetKg == null) return null;
  final d = targetKg - startKg;
  if (d.abs() <= 0.5) return 0;
  return d < 0 ? -1 : 1;
}

/// Share of the way from the starting weight to the target (0..1). Maintenance: 1 at target, 0 at 2 kg off.
double _pGoalFraction(double startKg, double curKg, double targetKg) {
  final dir = _pGoalDir(startKg, targetKg);
  if (dir == 0) return (1 - (curKg - targetKg).abs() / 2).clamp(0.0, 1.0);
  return ((curKg - startKg) / (targetKg - startKg)).clamp(0.0, 1.0);
}

/// Whether a weight change moved toward the user's own goal. No goal: never shown as progress.
bool _pIsProgress(double deltaKg, int? dir, double? targetKg, double nowKg) {
  if (dir == null || targetKg == null) return false;
  if (dir == 0) return (nowKg - targetKg).abs() <= 1.0;
  return deltaKg * dir > 0;
}

/// BMI from a real weight and height; null when either is missing or implausible.
double? _pBmi(double kg, double? cm) {
  if (cm == null || cm < 100 || cm > 250 || kg <= 0) return null;
  final m = cm / 100;
  return kg / (m * m);
}

/// Firestore applies a write to the device right away and syncs it when the network is back; offline the
/// future only completes on the server ack. Wait briefly, then count the write as queued (false).
/// Real rejections (rules, bad data) still throw.
Future<bool> _queued(Future<void> f,
    {Duration wait = const Duration(seconds: 3)}) async {
  try {
    await f.timeout(wait);
    return true;
  } on TimeoutException {
    f.catchError((_) {});
    return false;
  }
}

/// Weight trend: straight segments between real weigh-ins (no smoothing that invents values),
/// a soft orange fill, weights on the right, dates below. Drag to inspect any weigh-in.
class _WeightChart extends StatefulWidget {
  const _WeightChart(
      {super.key,
      required this.times,
      required this.values,
      required this.unit,
      required this.from,
      required this.to,
      this.weekLabels = false});
  final List<DateTime> times;
  final List<double> values;
  final String unit;
  final DateTime from, to;
  final bool weekLabels;
  @override
  State<_WeightChart> createState() => _WeightChartState();
}

class _WeightChartState extends State<_WeightChart> {
  int? _sel;

  int _nearest(double dx, double width) {
    final g = _ChartGeom(widget, Size(width, 200));
    var best = 0;
    var bd = double.infinity;
    for (var i = 0; i < widget.times.length; i++) {
      final d = (g.x(widget.times[i]) - dx).abs();
      if (d < bd) {
        bd = d;
        best = i;
      }
    }
    return best;
  }

  void _pick(double dx, double width) {
    final i = _nearest(dx, width);
    if (i != _sel) {
      HapticFeedback.selectionClick();
      setState(() => _sel = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = widget.values.length - 1;
    return LayoutBuilder(builder: (c, box) {
      final w = box.maxWidth;
      return Semantics(
        label:
            'Weight chart. Latest ${_numStr(double.parse(widget.values[last].toStringAsFixed(1)))} ${widget.unit}. Drag to see each weigh-in.',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _pick(d.localPosition.dx, w),
          onTapUp: (_) => setState(() => _sel = null),
          onHorizontalDragStart: (d) => _pick(d.localPosition.dx, w),
          onHorizontalDragUpdate: (d) => _pick(d.localPosition.dx, w),
          onHorizontalDragEnd: (_) => setState(() => _sel = null),
          onHorizontalDragCancel: () => setState(() => _sel = null),
          child: CustomPaint(
            size: Size(w, 200),
            painter: _WeightChartPainter(widget, _sel),
          ),
        ),
      );
    });
  }
}

class _ChartGeom {
  _ChartGeom(this.c, this.size) {
    final lo0 = c.values.reduce(math.min), hi0 = c.values.reduce(math.max);
    final span = math.max(hi0 - lo0, 2.0);
    final mid = (hi0 + lo0) / 2;
    lo = mid - span * 0.65;
    hi = mid + span * 0.65;
    var start = c.from;
    if (c.times.first.isBefore(start)) start = c.times.first;
    t0 = start.millisecondsSinceEpoch.toDouble();
    t1 = math.max(c.to.millisecondsSinceEpoch.toDouble(),
        c.times.last.millisecondsSinceEpoch.toDouble());
    if (t1 - t0 < 3600000) t0 = t1 - 86400000;
  }
  final _WeightChart c;
  final Size size;
  final double top = 30, bottom = 26, right = 46, left = 6;
  late double lo, hi, t0, t1;
  double get plotW => size.width - left - right;
  double get plotH => size.height - top - bottom;
  double x(DateTime t) =>
      left + (t.millisecondsSinceEpoch - t0) / (t1 - t0) * plotW;
  double y(double v) => top + (1 - (v - lo) / (hi - lo)) * plotH;
}

class _WeightChartPainter extends CustomPainter {
  _WeightChartPainter(this.c, this.sel);
  final _WeightChart c;
  final int? sel;

  static const _mo = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  static const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  void _text(Canvas canvas, String s, Offset at, TextStyle st,
      {TextAlign align = TextAlign.left, double? maxX}) {
    final tp = TextPainter(
        text: TextSpan(text: s, style: st), textDirection: ui.TextDirection.ltr)
      ..layout();
    var dx = align == TextAlign.center
        ? at.dx - tp.width / 2
        : (align == TextAlign.right ? at.dx - tp.width : at.dx);
    if (maxX != null) dx = dx.clamp(0.0, maxX - tp.width);
    tp.paint(canvas, Offset(dx, at.dy));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final g = _ChartGeom(c, size);
    const label = TextStyle(fontSize: 11.5, color: _kGray);
    // Gridlines + weight labels on the right.
    final grid = Paint()
      ..color = const Color(0xFFEFEFF1)
      ..strokeWidth = 1;
    for (var k = 0; k < 3; k++) {
      final v = g.lo + (g.hi - g.lo) * (0.2 + 0.3 * k);
      final yy = g.y(v);
      canvas.drawLine(Offset(g.left, yy), Offset(g.left + g.plotW, yy), grid);
      _text(canvas, v.toStringAsFixed(0), Offset(size.width - 2, yy - 8), label,
          align: TextAlign.right);
    }
    // Date labels: start, middle, end of the range.
    for (var k = 0; k < 3; k++) {
      final t = DateTime.fromMillisecondsSinceEpoch(
          (g.t0 + (g.t1 - g.t0) * k / 2).round());
      final s =
          c.weekLabels ? _wd[t.weekday - 1] : '${_mo[t.month - 1]} ${t.day}';
      _text(
          canvas, s, Offset(g.left + g.plotW * k / 2, size.height - 18), label,
          align: k == 0
              ? TextAlign.left
              : (k == 2 ? TextAlign.right : TextAlign.center));
    }
    final pts = [
      for (var i = 0; i < c.values.length; i++)
        Offset(g.x(c.times[i]), g.y(c.values[i]))
    ];
    if (pts.length > 1) {
      final line = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        line.lineTo(p.dx, p.dy);
      }
      final fill = Path.from(line)
        ..lineTo(pts.last.dx, g.top + g.plotH)
        ..lineTo(pts.first.dx, g.top + g.plotH)
        ..close();
      canvas.drawPath(
          fill,
          Paint()
            ..shader = const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x33FF6500), Color(0x00FF6500)])
                .createShader(Rect.fromLTWH(0, g.top, size.width, g.plotH)));
      canvas.drawPath(
          line,
          Paint()
            ..color = _kOrange
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round);
    }
    final dot = Paint()..color = _kOrange;
    final ring = Paint()..color = Colors.white;
    canvas.drawCircle(pts.last, 6, ring);
    canvas.drawCircle(pts.last, 4.2, dot);
    final s = sel;
    if (s != null && s >= 0 && s < pts.length) {
      final p = pts[s];
      canvas.drawLine(
          Offset(p.dx, g.top - 4),
          Offset(p.dx, g.top + g.plotH),
          Paint()
            ..color = const Color(0xFFD6D6DB)
            ..strokeWidth = 1);
      canvas.drawCircle(p, 7, ring);
      canvas.drawCircle(p, 5, dot);
      final t = c.times[s];
      _text(
          canvas,
          '${_mo[t.month - 1]} ${t.day} · ${c.values[s].toStringAsFixed(1)} ${c.unit}',
          Offset(p.dx, 2),
          const TextStyle(
              fontSize: 13.5, fontWeight: FontWeight.w600, color: _kInk),
          align: TextAlign.center,
          maxX: size.width);
    }
  }

  @override
  bool shouldRepaint(_WeightChartPainter o) =>
      o.sel != sel || o.c.values != c.values || o.c.times != c.times;
}

/// A private progress photo. Storage paths are read with the signed-in user's credentials (no public
/// links); older rows that hold a full URL still show.
class _ProgressImage extends StatelessWidget {
  const _ProgressImage({required this.path});
  final String path;
  static final Map<String, Future<Uint8List?>> _cache = {};
  static void seed(String path, Uint8List bytes) =>
      _cache[path] = Future.value(bytes);

  @override
  Widget build(BuildContext context) {
    const ph = ColoredBox(color: Color(0xFFF1F1F3));
    if (path.startsWith('http')) {
      return Image.network(path,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const ColoredBox(
              color: Color(0xFFF1F1F3),
              child: Center(
                  child: Icon(Icons.broken_image_outlined, color: _kGray))));
    }
    final f = _cache.putIfAbsent(path, () async {
      try {
        return await FirebaseStorage.instance
            .ref(path)
            .getData(10 * 1024 * 1024);
      } catch (_) {
        _cache.remove(path);
        return null;
      }
    });
    return FutureBuilder<Uint8List?>(
      future: f,
      builder: (_, s) {
        final b = s.data;
        if (b == null) {
          return s.connectionState == ConnectionState.done
              ? const ColoredBox(
                  color: Color(0xFFF1F1F3),
                  child: Center(
                      child: Icon(Icons.broken_image_outlined, color: _kGray)))
              : ph;
        }
        return Image.memory(b, fit: BoxFit.cover, gaplessPlayback: true);
      },
    );
  }
}

class _PhotoGallery extends StatefulWidget {
  const _PhotoGallery(
      {required this.photos,
      required this.hasCoach,
      required this.share,
      required this.onShare,
      required this.onAdd,
      required this.onOpen,
      required this.listen});
  final List<Map<String, dynamic>> Function() photos;
  final bool hasCoach;
  final bool? Function() share;
  final Future<bool> Function(bool) onShare;
  final Future<void> Function() onAdd;
  final void Function(List<Map<String, dynamic>>, int) onOpen;
  final Listenable listen;
  @override
  State<_PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<_PhotoGallery> {
  int _tab = 0;
  bool _busy = false;
  static const _tabs = ['All', 'Front', 'Side', 'Back'];

  @override
  void initState() {
    super.initState();
    widget.listen.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.listen.removeListener(_changed);
    super.dispose();
  }

  String _angle(Map<String, dynamic> p) =>
      (p['angle'] ?? p['pose'] ?? '').toString().toLowerCase();

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final all = widget.photos().reversed.toList();
    final shown = _tab == 0
        ? all
        : all.where((p) => _angle(p) == _tabs[_tab].toLowerCase()).toList();
    final groups = <String, List<Map<String, dynamic>>>{};
    const mo = [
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
    for (final p in shown) {
      final t = (p['taken_at'] as Timestamp).toDate();
      groups
          .putIfAbsent('${mo[t.month - 1]} ${t.day}, ${t.year}', () => [])
          .add(p);
    }
    final share = widget.share();
    Widget circle(IconData i, String label, VoidCallback f) => Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          onTap: f,
          child: GestureDetector(
            onTap: f,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFE6E6E9))),
              child: Icon(i, size: 22, color: _kInk),
            ),
          ),
        );
    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            20, mq.padding.top + 8, 20, mq.padding.bottom + 24),
        children: [
          Row(children: [
            circle(Icons.chevron_left, 'Back', () => Navigator.pop(context)),
            const Spacer(),
            circle(Icons.add, 'Add progress photo', () => widget.onAdd()),
          ]),
          const SizedBox(height: 16),
          Semantics(
              header: true, child: Text('Progress Photos', style: _serif(34))),
          const SizedBox(height: 4),
          Text(
              '${all.length} ${all.length == 1 ? 'photo' : 'photos'} · private to you',
              style: const TextStyle(fontSize: 15, color: _kGray)),
          if (widget.hasCoach) ...[
            const SizedBox(height: 14),
            Row(children: [
              const Icon(Icons.lock_outline, size: 22, color: _kInk),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Share with my coach',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: _kInk)),
                      SizedBox(height: 2),
                      Text('Your coach sees your photos only while this is on.',
                          style: TextStyle(fontSize: 13.5, color: _kGray)),
                    ]),
              ),
              Switch.adaptive(
                value: share == true,
                activeColor: _kOrange,
                onChanged: _busy || share == null
                    ? null
                    : (v) async {
                        setState(() => _busy = true);
                        await widget.onShare(v);
                        if (mounted) setState(() => _busy = false);
                      },
              ),
            ]),
          ],
          const SizedBox(height: 18),
          Container(
            decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: _kLine))),
            child: Row(children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _tab = i),
                    child: Column(children: [
                      Text(_tabs[i],
                          style: TextStyle(
                              fontSize: 15.5,
                              fontWeight:
                                  i == _tab ? FontWeight.w600 : FontWeight.w500,
                              color: i == _tab ? _kInk : _kGray)),
                      const SizedBox(height: 10),
                      Container(
                          height: 3,
                          color: i == _tab ? _kOrange : Colors.transparent),
                    ]),
                  ),
                ),
            ]),
          ),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 28),
              child: Text(
                  all.isEmpty
                      ? 'No progress photos yet. Add one to start your record.'
                      : 'No ${_tabs[_tab].toLowerCase()} photos yet.',
                  style: const TextStyle(fontSize: 15.5, color: _kGray)),
            ),
          for (final e in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 22, bottom: 10),
              child: Text(e.key,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: _kInk)),
            ),
            LayoutBuilder(builder: (c, box) {
              const gap = 8.0;
              final w = (box.maxWidth - gap * 2) / 3;
              return Wrap(spacing: gap, runSpacing: gap, children: [
                for (final p in e.value)
                  GestureDetector(
                    onTap: () => widget.onOpen(shown, shown.indexOf(p)),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                          width: w,
                          height: w * 4 / 3,
                          child: _ProgressImage(
                              path: (p['photo_path'] ?? '').toString())),
                    ),
                  ),
              ]);
            }),
          ],
        ],
      ),
    );
  }
}

class _PhotoViewer extends StatefulWidget {
  const _PhotoViewer(
      {required this.photos, required this.index, required this.onDelete});
  final List<Map<String, dynamic>> photos;
  final int index;
  final Future<bool> Function(Map<String, dynamic>) onDelete;
  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final List<Map<String, dynamic>> _list = List.of(widget.photos);
  late final PageController _pc = PageController(initialPage: widget.index);
  late int _i = widget.index;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final p = _list[_i];
    final ok = await _showEnvSheet<bool>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Delete this photo?', style: _serif(26)),
            const SizedBox(height: 8),
            const Text(
                'It’s removed from your progress history. This can’t be undone.',
                style: TextStyle(fontSize: 15.5, height: 1.4, color: _kGray)),
            const SizedBox(height: 18),
            _Btn('Keep photo', () => Navigator.pop(c, false),
                kind: _BtnKind.orange, height: 54, radius: 27),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.pop(c, true),
              child: const SizedBox(
                  height: 52,
                  child: Center(
                      child: Text('Delete photo',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFD32F2F))))),
            ),
          ]),
      maxHeight: 0.6,
    );
    if (ok != true || !mounted) return;
    final done = await widget.onDelete(p);
    if (!mounted) return;
    if (!done) {
      _envBanner(context, 'error', 'Photo not deleted',
          message: 'Check your connection and try again.');
      return;
    }
    setState(() {
      _list.removeAt(_i);
      if (_i >= _list.length) _i = _list.length - 1;
    });
    if (_list.isEmpty) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (_list.isEmpty) return const Scaffold(backgroundColor: Colors.black);
    final p = _list[_i];
    final t = (p['taken_at'] as Timestamp).toDate();
    final a = (p['angle'] ?? p['pose'] ?? '').toString();
    const mo = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        PageView.builder(
          controller: _pc,
          itemCount: _list.length,
          onPageChanged: (i) => setState(() => _i = i),
          itemBuilder: (_, i) => InteractiveViewer(
            child: Center(
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: _ProgressImage(
                    path: (_list[i]['photo_path'] ?? '').toString()),
              ),
            ),
          ),
        ),
        Positioned(
          left: 8,
          right: 8,
          top: mq.padding.top + 4,
          child: Row(children: [
            IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: 'Close',
                icon: const Icon(Icons.close, color: Colors.white, size: 26)),
            Expanded(
              child: Text(
                  '${mo[t.month - 1]} ${t.day}, ${t.year}${a.isEmpty ? '' : ' · ${a[0].toUpperCase()}${a.substring(1)}'}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
            ),
            IconButton(
                onPressed: _delete,
                tooltip: 'Delete photo',
                icon: const Icon(Icons.delete_outline,
                    color: Colors.white, size: 24)),
          ]),
        ),
      ]),
    );
  }
}

// ================= Progress logging (2026-12-10) =================
// Log progress menu, weight / body composition / body measurement forms, optional photo attachments,
// measurement history. Everything writes to body_measurements (one row per entry, history kept).

/// Sheet title with the shared close button.
Widget _sheetHead(BuildContext c, String title, [String? sub]) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            Expanded(
                child: Semantics(
                    header: true, child: Text(title, style: _serif(28)))),
            IconButton(
                onPressed: () => Navigator.pop(c),
                tooltip: 'Close',
                icon: const Icon(Icons.close_rounded, size: 26, color: _kInk),
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44)),
          ]),
          if (sub != null)
            Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(sub,
                    style: const TextStyle(fontSize: 15.5, color: _kGray))),
        ]);

/// One settings / menu row: black icon, title, optional description, chevron. Sits on the background.
class _SettingsRow extends StatelessWidget {
  const _SettingsRow(this.icon, this.title, this.sub, this.onTap,
      {super.key,
      this.divider = true,
      this.color = _kInk,
      this.chevron = true});
  final IconData? icon;
  final String title, sub;
  final VoidCallback? onTap;
  final bool divider, chevron;
  final Color color;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: sub.isEmpty ? title : '$title. $sub',
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
                border: divider
                    ? const Border(bottom: BorderSide(color: _kLine))
                    : null),
            child: Row(children: [
              if (icon != null) ...[
                Icon(icon, size: 26, color: color == _kInk ? _kInk : color),
                const SizedBox(width: 18),
              ],
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: color)),
                      if (sub.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(sub,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 14.5, height: 1.3, color: _kGray)),
                        ),
                    ]),
              ),
              if (chevron)
                const Icon(Icons.chevron_right_rounded, size: 24, color: _kInk),
            ]),
          ),
        ),
      );
}

/// Two-option unit control (lbs/kg, in/cm): orange text on a faint tint when selected.
class _UnitToggle extends StatelessWidget {
  const _UnitToggle(
      {required this.options, required this.value, required this.onChanged});
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final o in options)
            Semantics(
              button: true,
              selected: o == value,
              label: o,
              excludeSemantics: true,
              onTap: () => onChanged(o),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (o == value) return;
                  HapticFeedback.selectionClick();
                  onChanged(o);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 36,
                  constraints: const BoxConstraints(minWidth: 72),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                      color: o == value
                          ? const Color(0x14FF6500)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(18)),
                  child: Text(o,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight:
                              o == value ? FontWeight.w600 : FontWeight.w500,
                          color: o == value ? _kOrange : _kGray)),
                ),
              ),
            ),
        ],
      );
}

/// Horizontal weight ruler: 0.1 steps, major ticks every whole unit, fixed orange centre line, snaps.
class _WeightRuler extends StatefulWidget {
  const _WeightRuler(
      {super.key,
      required this.value,
      required this.min,
      required this.max,
      required this.onChanged});
  final double value, min, max;
  final ValueChanged<double> onChanged;
  @override
  State<_WeightRuler> createState() => _WeightRulerState();
}

class _WeightRulerState extends State<_WeightRuler> {
  static const _px = 12.0;
  late final ScrollController _sc =
      ScrollController(initialScrollOffset: _off(widget.value));
  int _lastWhole = -999;
  bool _fromScroll = false;

  double _off(double v) =>
      ((v.clamp(widget.min, widget.max) - widget.min) * 10).round() * _px;
  double _valueAt(double off) =>
      (widget.min + (off / _px).round() / 10).clamp(widget.min, widget.max);

  @override
  void didUpdateWidget(_WeightRuler o) {
    super.didUpdateWidget(o);
    if (!_fromScroll &&
        _sc.hasClients &&
        (_valueAt(_sc.offset) - widget.value).abs() > 0.05) {
      _sc.jumpTo(_off(widget.value));
    }
    _fromScroll = false;
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = ((widget.max - widget.min) * 10).round() + 1;
    return Semantics(
      slider: true,
      label: 'Weight',
      value: widget.value.toStringAsFixed(1),
      increasedValue: (widget.value + 0.1).toStringAsFixed(1),
      decreasedValue: (widget.value - 0.1).toStringAsFixed(1),
      onIncrease: () => widget.onChanged(double.parse((widget.value + 0.1)
          .clamp(widget.min, widget.max)
          .toStringAsFixed(1))),
      onDecrease: () => widget.onChanged(double.parse((widget.value - 0.1)
          .clamp(widget.min, widget.max)
          .toStringAsFixed(1))),
      child: LayoutBuilder(builder: (c, box) {
        final w = box.maxWidth;
        return SizedBox(
          height: 92,
          child: Stack(children: [
            NotificationListener<ScrollNotification>(
              onNotification: (nt) {
                if (nt is ScrollUpdateNotification && nt.dragDetails != null ||
                    nt is ScrollUpdateNotification) {
                  final v =
                      double.parse(_valueAt(_sc.offset).toStringAsFixed(1));
                  if ((v - widget.value).abs() >= 0.05) {
                    _fromScroll = true;
                    widget.onChanged(v);
                  }
                  final whole = v.floor();
                  if (whole != _lastWhole) {
                    if (_lastWhole != -999) HapticFeedback.selectionClick();
                    _lastWhole = whole;
                  }
                }
                if (nt is ScrollEndNotification) {
                  final t = _off(_valueAt(_sc.offset));
                  if ((t - _sc.offset).abs() > 0.5) {
                    Future.microtask(() {
                      if (_sc.hasClients) {
                        _sc.animateTo(t,
                            duration: const Duration(milliseconds: 120),
                            curve: Curves.easeOut);
                      }
                    });
                  }
                }
                return false;
              },
              child: ListView.builder(
                controller: _sc,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: w / 2 - _px / 2),
                itemExtent: _px,
                itemCount: n,
                itemBuilder: (_, i) {
                  final major = i % 10 == 0;
                  final half = i % 5 == 0;
                  return Column(children: [
                    const SizedBox(height: 8),
                    Container(
                        width: major ? 2 : 1.2,
                        height: major ? 34 : (half ? 24 : 16),
                        color: major ? _kInk : const Color(0xFFBDBDC3)),
                    if (major)
                      Container(
                        height: 32,
                        padding: const EdgeInsets.only(top: 12),
                        child: OverflowBox(
                          maxWidth: 70,
                          maxHeight: 20,
                          minHeight: 0,
                          child: Text((widget.min + i / 10).toStringAsFixed(1),
                              maxLines: 1,
                              style: const TextStyle(
                                  fontSize: 14.5, color: _kGray)),
                        ),
                      ),
                  ]);
                },
              ),
            ),
            IgnorePointer(
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                    width: 3,
                    height: 52,
                    decoration: BoxDecoration(
                        color: _kOrange,
                        borderRadius: BorderRadius.circular(2))),
              ),
            ),
          ]),
        );
      }),
    );
  }
}

String _dayLabel(DateTime d) {
  final now = DateTime.now();
  final t = DateTime(now.year, now.month, now.day);
  final x = DateTime(d.year, d.month, d.day);
  if (x == t) return 'Today';
  if (x == t.subtract(const Duration(days: 1))) return 'Yesterday';
  const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const mo = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  return '${wd[d.weekday - 1]}, ${mo[d.month - 1]} ${d.day}${d.year != now.year ? ', ${d.year}' : ''}';
}

/// Date row for logging forms (no future dates).
Widget _logDateRow(
        BuildContext context, DateTime day, ValueChanged<DateTime> onPick) =>
    Semantics(
      button: true,
      label: 'Date, ${_dayLabel(day)}. Change',
      excludeSemantics: true,
      onTap: () async {
        final d = await _pickLogDay(context, day);
        if (d != null) onPick(d);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          final d = await _pickLogDay(context, day);
          if (d != null) onPick(d);
        },
        child: Container(
          height: 60,
          decoration: const BoxDecoration(
              border: Border(
                  top: BorderSide(color: _kLine),
                  bottom: BorderSide(color: _kLine))),
          child: Row(children: [
            const Icon(Icons.calendar_today_outlined, size: 24, color: _kInk),
            const SizedBox(width: 16),
            const Text('Date',
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w500, color: _kInk)),
            const Spacer(),
            Text(_dayLabel(day),
                style: const TextStyle(fontSize: 16, color: _kGray)),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded, size: 24, color: _kInk),
          ]),
        ),
      ),
    );

Future<DateTime?> _pickLogDay(BuildContext context, DateTime current) {
  final now = DateTime.now();
  var picked = current;
  return _showEnvSheet<DateTime>(
    context,
    (c) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sheetHead(c, 'Date'),
          SizedBox(
            height: 200,
            child: CupertinoDatePicker(
              mode: CupertinoDatePickerMode.date,
              initialDateTime: current.isAfter(now) ? now : current,
              maximumDate: DateTime(now.year, now.month, now.day, 23, 59),
              minimumDate: DateTime(now.year - 5),
              onDateTimeChanged: (d) => picked = d,
            ),
          ),
          const SizedBox(height: 10),
          _Btn('Done', () => Navigator.pop(c, picked),
              kind: _BtnKind.orange, height: 54, radius: 27),
        ]),
    maxHeight: 0.6,
  );
}

/// An optional photo attached to a measurement. Uploaded once per form (fixed path per entry).
class _Attach {
  Uint8List? bytes;
  String? uploadedPath;
  bool shared = false;
  bool skip = false;
}

/// Camera (the shared full-screen camera, without food tools) + preview. Null when cancelled.
Future<Uint8List?> _cameraBytes(BuildContext context) async {
  while (true) {
    final b = await Navigator.of(context, rootNavigator: true).push<Uint8List>(
        PageRouteBuilder(
            opaque: false,
            barrierColor: Colors.transparent,
            transitionDuration: const Duration(milliseconds: 220),
            pageBuilder: (_, __, ___) => const _CaptureRoute(),
            transitionsBuilder: (_, a, __, child) =>
                FadeTransition(opacity: a, child: child)));
    if (b == null || !context.mounted) return null;
    final ok = await _confirmPhoto(context, b);
    if (ok == true) return b;
    if (ok == null) return null;
  }
}

Future<Uint8List?> _libraryBytes(BuildContext context) async {
  try {
    final x = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 2000, imageQuality: 88);
    if (x == null) return null;
    return await x.readAsBytes();
  } catch (_) {
    if (context.mounted) {
      _envBanner(context, 'error', 'Couldn’t open your photo library',
          message: 'Check Envision’s permissions in Settings.');
    }
    return null;
  }
}

/// Take photo / Choose from library / Cancel, then the photo (camera shots get a preview first).
Future<Uint8List?> _captureBytes(BuildContext context, String title) async {
  final src = await _showEnvSheet<String>(
    context,
    (c) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sheetHead(c, title),
          const SizedBox(height: 4),
          _SettingsRow(Icons.photo_camera_outlined, 'Take photo', '',
              () => Navigator.pop(c, 'cam')),
          _SettingsRow(Icons.photo_library_outlined, 'Choose from library', '',
              () => Navigator.pop(c, 'lib'),
              divider: false),
        ]),
    maxHeight: 0.5,
  );
  if (src == null || !context.mounted) return null;
  return src == 'cam' ? _cameraBytes(context) : _libraryBytes(context);
}

/// true = use photo, false = retake, null = cancelled.
Future<bool?> _confirmPhoto(BuildContext context, Uint8List b) =>
    Navigator.of(context, rootNavigator: true).push<bool>(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (c, _, __) {
        final mq = MediaQuery.of(c);
        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(children: [
            Positioned.fill(child: Image.memory(b, fit: BoxFit.contain)),
            Positioned(
              top: mq.padding.top + 6,
              left: 8,
              child: IconButton(
                  onPressed: () => Navigator.pop(c),
                  tooltip: 'Cancel',
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white, size: 28)),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: mq.padding.bottom + 16,
              child: Row(children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size(44, 54)),
                    child: const Text('Retake',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Btn('Use photo', () => Navigator.pop(c, true),
                      kind: _BtnKind.orange, height: 54, radius: 27),
                ),
              ]),
            ),
          ]),
        );
      },
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    ));

/// Hosts the shared camera for non-food photos: returns the shot (or a library pick) as bytes.
class _CaptureRoute extends StatelessWidget {
  const _CaptureRoute();
  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: _FullBleedCamera(
          onCaptured: (p) async {
            try {
              final b = await XFile(p).readAsBytes();
              if (context.mounted) Navigator.pop(context, b);
            } catch (_) {
              if (context.mounted) Navigator.pop(context);
            }
          },
          onGallery: () async {
            final b = await _libraryBytes(context);
            if (b != null && context.mounted) Navigator.pop(context, b);
          },
          onClose: () => Navigator.pop(context),
        ),
      );
}

/// Add photo row, or the attached photo with Replace / Remove and its sharing switch.
Widget _attachRow(BuildContext context, _Attach a, String desc, bool hasCoach,
    void Function(VoidCallback) set) {
  Future<void> pick() async {
    final b = await _captureBytes(context, 'Add photo');
    if (b == null) return;
    if (b.length >= 10 * 1024 * 1024) {
      if (context.mounted) {
        _envBanner(context, 'error', 'That photo is too large',
            message: 'Choose a photo under 10 MB.');
      }
      return;
    }
    set(() {
      a.bytes = b;
      a.uploadedPath = null;
      a.skip = false;
    });
  }

  final b = a.bytes;
  if (b == null) {
    return _SettingsRow(
        Icons.photo_camera_outlined, 'Add photo', 'Optional · $desc', pick,
        divider: false);
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Semantics(
          button: true,
          label: 'View attached photo',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => showDialog(
                context: context,
                barrierColor: Colors.black,
                builder: (c) => GestureDetector(
                    onTap: () => Navigator.pop(c),
                    child: InteractiveViewer(child: Image.memory(b)))),
            child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child:
                    Image.memory(b, width: 60, height: 60, fit: BoxFit.cover)),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Photo attached',
                style: TextStyle(
                    fontSize: 16.5, fontWeight: FontWeight.w600, color: _kInk)),
            Row(children: [
              TextButton(
                  onPressed: pick,
                  style: TextButton.styleFrom(
                      foregroundColor: _kOrange,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(44, 36)),
                  child: const Text('Replace',
                      style: TextStyle(fontWeight: FontWeight.w600))),
              const SizedBox(width: 18),
              TextButton(
                  onPressed: () => set(() {
                        a.bytes = null;
                        a.uploadedPath = null;
                      }),
                  style: TextButton.styleFrom(
                      foregroundColor: _kGray,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(44, 36)),
                  child: const Text('Remove',
                      style: TextStyle(fontWeight: FontWeight.w600))),
            ]),
          ]),
        ),
      ]),
    ),
    if (hasCoach)
      Row(children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Share photo with my coach',
                style: TextStyle(
                    fontSize: 15.5, fontWeight: FontWeight.w500, color: _kInk)),
            Text(
                a.shared ? 'Your coach can see this photo.' : 'Private to you.',
                style: const TextStyle(fontSize: 13.5, color: _kGray)),
          ]),
        ),
        Switch.adaptive(
            value: a.shared,
            activeColor: _kOrange,
            onChanged: (v) => set(() {
                  a.shared = v;
                  a.uploadedPath = null; // re-upload with the new sharing flag
                })),
      ]),
  ]);
}

/// Writes one measurement row. Fixed doc id per form, so retries and double taps never add a second row.
/// The photo goes to measurement_attachments/{uid}/{docId}.jpg first; returns null when saved,
/// 'queued' when saved on the device (offline), 'photo' when the photo upload failed, 'save' otherwise.
Future<String?> _saveMeasure(
    {required DocumentReference doc,
    required Map<String, dynamic> fields,
    required DateTime day,
    required _Attach att}) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return 'save';
  final me = FirebaseFirestore.instance.collection('users').doc(uid);
  String? path;
  if (att.bytes != null && !att.skip) {
    path = att.uploadedPath;
    if (path == null) {
      try {
        final p = 'measurement_attachments/$uid/${doc.id}.jpg';
        await FirebaseStorage.instance
            .ref(p)
            .putData(
                att.bytes!,
                SettableMetadata(
                    contentType: 'image/jpeg',
                    cacheControl: 'private, max-age=31536000',
                    customMetadata: {'shared': att.shared ? 'true' : 'false'}))
            .timeout(const Duration(seconds: 60));
        att.uploadedPath = p;
        path = p;
      } catch (_) {
        return 'photo';
      }
    }
  }
  final now = DateTime.now();
  final at =
      (day.year == now.year && day.month == now.month && day.day == now.day)
          ? now
          : DateTime(day.year, day.month, day.day, 12);
  try {
    final synced = await _queued(doc.set({
      'client': me,
      'created_by': me,
      ...fields,
      'source': 'progress',
      'measured_at': Timestamp.fromDate(at),
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      if (path != null) 'attachment_path': path,
      if (path != null) 'attachment_shared': att.shared,
    }));
    return synced ? null : 'queued';
  } catch (_) {
    return 'save';
  }
}

/// Shared frame for the three logging forms: title, scrolling body, Save pinned at the bottom.
class _LogForm extends StatelessWidget {
  const _LogForm(
      {required this.title,
      this.sub,
      required this.children,
      required this.saveLabel,
      required this.onSave,
      required this.saving,
      this.error,
      this.onSkipPhoto});
  final String title;
  final String? sub;
  final List<Widget> children;
  final String saveLabel;
  final VoidCallback? onSave;
  final bool saving;
  final String? error;
  final VoidCallback? onSkipPhoto;
  @override
  Widget build(BuildContext context) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(context, title, sub),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children),
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(error!,
                    style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFD32F2F))),
              ),
            if (onSkipPhoto != null)
              TextButton(
                  onPressed: onSkipPhoto,
                  style: TextButton.styleFrom(
                      foregroundColor: _kGray, minimumSize: const Size(44, 40)),
                  child: const Text('Save without the photo',
                      style: TextStyle(fontWeight: FontWeight.w600))),
            const SizedBox(height: 12),
            _Btn(saving ? 'Saving…' : saveLabel, saving ? null : onSave,
                kind: _BtnKind.orange, height: 56, radius: 28),
          ]);
}

mixin _SaveFlow<T extends StatefulWidget> on State<T> {
  final _Attach att = _Attach();
  DocumentReference? doc;
  DateTime day = DateTime.now();
  bool saving = false;
  String? error;
  bool photoFailed = false;

  Future<void> save(Map<String, dynamic> fields) async {
    if (saving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      saving = true;
      error = null;
    });
    doc ??= FirebaseFirestore.instance.collection('body_measurements').doc();
    final r = await _saveMeasure(doc: doc!, fields: fields, day: day, att: att);
    if (!mounted) return;
    if (r == null || r == 'queued') {
      HapticFeedback.lightImpact();
      if (r == 'queued') {
        _envBanner(context, 'info', 'Saved on this device',
            message: 'It syncs when you’re back online.');
      }
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      saving = false;
      photoFailed = r == 'photo';
      error = r == 'photo'
          ? 'The photo didn’t upload. Try again, or save without it.'
          : 'Not saved. Check your connection and try again.';
    });
  }

  VoidCallback? skipPhoto(Map<String, dynamic> Function() fields) => photoFailed
      ? () {
          att.skip = true;
          photoFailed = false;
          save(fields());
        }
      : null;
}

class _WeightLogSheet extends StatefulWidget {
  const _WeightLogSheet(
      {required this.initialKg, required this.kg, required this.hasCoach});
  final double? initialKg;
  final bool kg;
  final bool hasCoach;
  @override
  State<_WeightLogSheet> createState() => _WeightLogSheetState();
}

class _WeightLogSheetState extends State<_WeightLogSheet>
    with _SaveFlow<_WeightLogSheet> {
  late bool _kgU = widget.kg;
  late double? _v = widget.initialKg == null
      ? null
      : double.parse((_kgU ? widget.initialKg! : widget.initialKg! * 2.20462)
          .toStringAsFixed(1));

  double get _min => _kgU ? 25 : 55;
  double get _max => _kgU ? 320 : 700;
  bool get _valid => _v != null && _v! >= _min && _v! <= _max;

  Map<String, dynamic> _fields() =>
      {'weight': _v, 'weight_unit': _kgU ? 'kg' : 'lb', 'kind': 'weight'};

  Future<void> _type() async {
    final ctl = TextEditingController(text: _v?.toStringAsFixed(1) ?? '');
    final v = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Enter weight'),
            const SizedBox(height: 12),
            TextField(
              controller: ctl,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
              ],
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                  suffixText: _kgU ? 'kg' : 'lbs',
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFDDDDE1))),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _kOrange))),
              onSubmitted: (s) => Navigator.pop(c, s),
            ),
            const SizedBox(height: 14),
            _Btn('Done', () => Navigator.pop(c, ctl.text),
                kind: _BtnKind.orange, height: 54, radius: 27),
          ]),
      maxHeight: 0.6,
    );
    ctl.dispose();
    final n = v == null ? null : double.tryParse(v.replaceAll(',', '.'));
    if (n == null || !mounted) return;
    if (n < _min || n > _max) {
      setState(() => error =
          'Enter a weight between ${_numStr(_min)} and ${_numStr(_max)} ${_kgU ? 'kg' : 'lbs'}.');
      return;
    }
    setState(() {
      _v = double.parse(n.toStringAsFixed(1));
      error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final unit = _kgU ? 'kg' : 'lbs';
    return _LogForm(
      title: 'Log weight',
      saveLabel: 'Save weight',
      saving: saving,
      error: error,
      onSkipPhoto: skipPhoto(_fields),
      onSave: _valid ? () => save(_fields()) : null,
      children: [
        const Center(
            child: Text('Current weight',
                style: TextStyle(fontSize: 16, color: _kGray))),
        Semantics(
          button: true,
          label: _v == null
              ? 'No weight selected. Tap to type it'
              : 'Weight ${_v!.toStringAsFixed(1)} $unit. Tap to type it',
          excludeSemantics: true,
          onTap: _type,
          child: GestureDetector(
            onTap: _type,
            child: Center(
              child: Text.rich(TextSpan(children: [
                TextSpan(
                    text: _v == null ? '—' : _v!.toStringAsFixed(1),
                    style: _serif(56, height: 1.15)),
                TextSpan(
                    text: ' $unit',
                    style: const TextStyle(fontSize: 22, color: _kGray)),
              ])),
            ),
          ),
        ),
        if (_v == null)
          const Center(
              child: Text('Slide the ruler or tap to type your weight.',
                  style: TextStyle(fontSize: 14, color: _kGray))),
        const SizedBox(height: 8),
        _WeightRuler(
          key: ValueKey(_kgU),
          value: _v ?? (_kgU ? 75 : 165),
          min: _min,
          max: _max,
          onChanged: (v) => setState(() {
            _v = v;
            error = null;
          }),
        ),
        const SizedBox(height: 10),
        Center(
          child: _UnitToggle(
            options: const ['kg', 'lbs'],
            value: unit,
            onChanged: (u) => setState(() {
              final toKg = u == 'kg';
              if (_v != null) {
                _v = double.parse(
                    (toKg ? _v! / 2.20462 : _v! * 2.20462).toStringAsFixed(1));
              }
              _kgU = toKg;
            }),
          ),
        ),
        const SizedBox(height: 16),
        _logDateRow(context, day, (d) => setState(() => day = d)),
        _attachRow(context, att, 'Attach a photo of your scale reading.',
            widget.hasCoach, setState),
      ],
    );
  }
}

/// A right-aligned numeric field with a subtle border (the row itself sits on the background).
Widget _numField(TextEditingController c, String suffix, String label,
        VoidCallback onChanged) =>
    Semantics(
      label: label,
      textField: true,
      child: SizedBox(
        width: 128,
        height: 46,
        child: TextField(
          controller: c,
          textAlign: TextAlign.right,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
          ],
          onChanged: (_) => onChanged(),
          style: const TextStyle(
              fontSize: 17, fontWeight: FontWeight.w600, color: _kInk),
          decoration: InputDecoration(
            hintText: '—',
            hintStyle: const TextStyle(color: Color(0xFFB8B8BF)),
            suffixText: ' $suffix',
            suffixStyle: const TextStyle(fontSize: 15, color: _kGray),
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E2E6))),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _kOrange)),
          ),
        ),
      ),
    );

Widget _fieldRow(IconData? icon, String label, Widget field) => Container(
      constraints: const BoxConstraints(minHeight: 70),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _kLine))),
      child: Row(children: [
        if (icon != null) ...[
          Icon(icon, size: 24, color: _kInk),
          const SizedBox(width: 16),
        ],
        Expanded(
            child: Text(label,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600, color: _kInk))),
        field,
      ]),
    );

double? _parseNum(TextEditingController c) {
  final t = c.text.trim().replaceAll(',', '.');
  return t.isEmpty ? null : double.tryParse(t);
}

class _CompLogSheet extends StatefulWidget {
  const _CompLogSheet({required this.kg, required this.hasCoach});
  final bool kg;
  final bool hasCoach;
  @override
  State<_CompLogSheet> createState() => _CompLogSheetState();
}

class _CompLogSheetState extends State<_CompLogSheet>
    with _SaveFlow<_CompLogSheet> {
  final _bf = TextEditingController();
  final _mu = TextEditingController();

  @override
  void dispose() {
    _bf.dispose();
    _mu.dispose();
    super.dispose();
  }

  String? get _problem {
    final bf = _parseNum(_bf), mu = _parseNum(_mu);
    if (_bf.text.trim().isNotEmpty && (bf == null || bf < 2 || bf > 75)) {
      return 'Body fat should be between 2 and 75%.';
    }
    final lo = widget.kg ? 5 : 10, hi = widget.kg ? 200 : 440;
    if (_mu.text.trim().isNotEmpty && (mu == null || mu < lo || mu > hi)) {
      return 'Muscle mass should be between $lo and $hi ${widget.kg ? 'kg' : 'lbs'}.';
    }
    return null;
  }

  bool get _valid =>
      _problem == null && (_parseNum(_bf) != null || _parseNum(_mu) != null);

  Map<String, dynamic> _fields() {
    final bf = _parseNum(_bf), mu = _parseNum(_mu);
    return {
      if (bf != null) 'body_fat_pct': double.parse(bf.toStringAsFixed(1)),
      if (mu != null) 'muscle_mass': double.parse(mu.toStringAsFixed(1)),
      if (mu != null) 'weight_unit': widget.kg ? 'kg' : 'lb',
      'kind': 'composition',
    };
  }

  @override
  Widget build(BuildContext context) => _LogForm(
        title: 'Body composition',
        sub: 'Enter measurements from your scale or assessment.',
        saveLabel: 'Save measurements',
        saving: saving,
        error: error ?? _problem,
        onSkipPhoto: skipPhoto(_fields),
        onSave: _valid ? () => save(_fields()) : null,
        children: [
          _fieldRow(Icons.percent_rounded, 'Body fat',
              _numField(_bf, '%', 'Body fat percent', () => setState(() {}))),
          _fieldRow(
              Icons.fitness_center,
              'Muscle mass',
              _numField(_mu, widget.kg ? 'kg' : 'lbs', 'Muscle mass',
                  () => setState(() {}))),
          _logDateRow(context, day, (d) => setState(() => day = d)),
          _attachRow(
              context,
              att,
              'Attach a photo of your scale or assessment.',
              widget.hasCoach,
              setState),
        ],
      );
}

const List<(String, String)> _kCircSites = [
  ('waist', 'Waist'),
  ('chest', 'Chest'),
  ('hips', 'Hips'),
  ('upper_arm', 'Arms'),
  ('thigh', 'Thighs'),
];

class _CircLogSheet extends StatefulWidget {
  const _CircLogSheet({required this.cm, required this.hasCoach});
  final bool cm;
  final bool hasCoach;
  @override
  State<_CircLogSheet> createState() => _CircLogSheetState();
}

class _CircLogSheetState extends State<_CircLogSheet>
    with _SaveFlow<_CircLogSheet> {
  late final Map<String, TextEditingController> _c = {
    for (final s in _kCircSites) s.$1: TextEditingController()
  };

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? get _problem {
    for (final s in _kCircSites) {
      final t = _c[s.$1]!.text.trim();
      if (t.isEmpty) continue;
      final v = _parseNum(_c[s.$1]!);
      final cm = v == null ? null : (widget.cm ? v : v * 2.54);
      if (cm == null || cm < 5 || cm > 250) {
        return '${s.$2} looks off. Check the number.';
      }
    }
    return null;
  }

  bool get _valid =>
      _problem == null && _kCircSites.any((s) => _parseNum(_c[s.$1]!) != null);

  Map<String, dynamic> _fields() => {
        for (final s in _kCircSites)
          if (_parseNum(_c[s.$1]!) != null)
            '${s.$1}_cm': double.parse((widget.cm
                    ? _parseNum(_c[s.$1]!)!
                    : _parseNum(_c[s.$1]!)! * 2.54)
                .toStringAsFixed(1)),
        'measurement_unit': widget.cm ? 'cm' : 'in',
        'kind': 'circumference',
      };

  @override
  Widget build(BuildContext context) => _LogForm(
        title: 'Body measurements',
        sub: 'All measurements are optional.',
        saveLabel: 'Save measurements',
        saving: saving,
        error: error ?? _problem,
        onSkipPhoto: skipPhoto(_fields),
        onSave: _valid ? () => save(_fields()) : null,
        children: [
          for (final s in _kCircSites)
            _fieldRow(
                null,
                s.$2,
                _numField(_c[s.$1]!, widget.cm ? 'cm' : 'in', s.$2,
                    () => setState(() {}))),
          _logDateRow(context, day, (d) => setState(() => day = d)),
          _attachRow(context, att, 'Attach a photo of your measurements.',
              widget.hasCoach, setState),
        ],
      );
}

/// Every logged measurement, newest first. Open one to see its photo, change sharing or delete it.
class _MeasureHistory extends StatefulWidget {
  const _MeasureHistory(
      {required this.rows,
      required this.kg,
      required this.cm,
      required this.hasCoach,
      required this.listen});
  final List<Map<String, dynamic>> Function() rows;
  final bool kg, cm, hasCoach;
  final Listenable listen;
  @override
  State<_MeasureHistory> createState() => _MeasureHistoryState();
}

class _MeasureHistoryState extends State<_MeasureHistory> {
  String? _open;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.listen.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.listen.removeListener(_changed);
    super.dispose();
  }

  List<String> _parts(Map<String, dynamic> m) {
    String w(num v, String? u) {
      final kg = (u ?? 'lb').toLowerCase().startsWith('k')
          ? v.toDouble()
          : v / 2.20462;
      return '${(widget.kg ? kg : kg * 2.20462).toStringAsFixed(1)} ${widget.kg ? 'kg' : 'lbs'}';
    }

    final u = (m['weight_unit'] ?? 'lb').toString();
    return [
      if (m['weight'] is num && (m['weight'] as num) > 0)
        w(m['weight'] as num, u),
      if (m['body_fat_pct'] is num)
        'Body fat ${(m['body_fat_pct'] as num).toStringAsFixed(1)}%',
      if (m['muscle_mass'] is num) 'Muscle ${w(m['muscle_mass'] as num, u)}',
      for (final s in _kCircSites)
        if (m['${s.$1}_cm'] is num)
          '${s.$2} ${(widget.cm ? (m['${s.$1}_cm'] as num) : (m['${s.$1}_cm'] as num) / 2.54).toStringAsFixed(1)} ${widget.cm ? 'cm' : 'in'}',
    ];
  }

  Future<void> _share(Map<String, dynamic> m, bool v) async {
    final r = m['__ref'];
    final path = (m['attachment_path'] ?? '').toString();
    if (r is! DocumentReference || path.isEmpty) return;
    setState(() => _busy = true);
    try {
      await FirebaseStorage.instance.ref(path).updateMetadata(
          SettableMetadata(customMetadata: {'shared': v ? 'true' : 'false'}));
      await _queued(r.update({'attachment_shared': v}));
      m['attachment_shared'] = v;
    } catch (_) {
      if (mounted) {
        _envBanner(context, 'error', 'Sharing not updated',
            message: 'Check your connection and try again.');
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete(Map<String, dynamic> m) async {
    final ok = await _showEnvSheet<bool>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Delete this entry?'),
            const SizedBox(height: 6),
            const Text(
                'It’s removed from your history, along with its photo. This can’t be undone.',
                style: TextStyle(fontSize: 15.5, height: 1.4, color: _kGray)),
            const SizedBox(height: 18),
            _Btn('Keep entry', () => Navigator.pop(c, false),
                kind: _BtnKind.orange, height: 54, radius: 27),
            TextButton(
                onPressed: () => Navigator.pop(c, true),
                style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFD32F2F),
                    minimumSize: const Size(44, 52)),
                child: const Text('Delete entry',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          ]),
      maxHeight: 0.6,
    );
    if (ok != true || !mounted) return;
    final r = m['__ref'];
    if (r is! DocumentReference) return;
    try {
      await _queued(r.delete());
      final path = (m['attachment_path'] ?? '').toString();
      if (path.startsWith('measurement_attachments/')) {
        FirebaseStorage.instance.ref(path).delete().catchError((_) {});
      }
      if (mounted) setState(() => _open = null);
    } catch (_) {
      if (mounted) {
        _envBanner(context, 'error', 'Entry not deleted',
            message: 'Check your connection and try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows();
    final sel = _open == null
        ? null
        : rows.cast<Map<String, dynamic>?>().firstWhere(
            (m) => (m!['__ref'] as DocumentReference?)?.id == _open,
            orElse: () => null);
    if (sel != null) {
      final t = (sel['measured_at'] as Timestamp).toDate();
      final path = (sel['attachment_path'] ?? '').toString();
      return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              IconButton(
                  onPressed: () => setState(() => _open = null),
                  tooltip: 'Back',
                  icon: const Icon(Icons.chevron_left_rounded,
                      size: 28, color: _kInk)),
              Expanded(child: Text(_dayLabel(t), style: _serif(26))),
            ]),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final p in _parts(sel))
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: const BoxDecoration(
                              border:
                                  Border(bottom: BorderSide(color: _kLine))),
                          child: Text(p,
                              style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w500,
                                  color: _kInk)),
                        ),
                      if ((sel['source'] ?? '') == 'onboarding')
                        const Padding(
                            padding: EdgeInsets.only(top: 10),
                            child: Text(
                                'Your starting measurements from sign-up.',
                                style: TextStyle(fontSize: 14, color: _kGray))),
                      if (path.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                              height: 220, child: _ProgressImage(path: path)),
                        ),
                        if (widget.hasCoach)
                          Row(children: [
                            const Expanded(
                                child: Text('Share photo with my coach',
                                    style: TextStyle(
                                        fontSize: 15.5, color: _kInk))),
                            Switch.adaptive(
                                value: sel['attachment_shared'] == true,
                                activeColor: _kOrange,
                                onChanged:
                                    _busy ? null : (v) => _share(sel, v)),
                          ]),
                      ],
                    ]),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
                onPressed: () => _delete(sel),
                style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFD32F2F),
                    minimumSize: const Size(44, 50)),
                child: const Text('Delete entry',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          ]);
    }
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sheetHead(context, 'Measurement history'),
          const SizedBox(height: 6),
          if (rows.isEmpty)
            const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text('Nothing logged yet.',
                    style: TextStyle(fontSize: 15.5, color: _kGray)))
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: rows.length,
                itemBuilder: (_, i) {
                  final m = rows[i];
                  final t = (m['measured_at'] as Timestamp).toDate();
                  final parts = _parts(m);
                  final hasPhoto =
                      (m['attachment_path'] ?? '').toString().isNotEmpty;
                  return _SettingsRow(
                      hasPhoto ? Icons.photo_outlined : null,
                      _dayLabel(t),
                      parts.isEmpty ? 'No values' : parts.join(' · '),
                      () => setState(
                          () => _open = (m['__ref'] as DocumentReference).id),
                      divider: i < rows.length - 1);
                },
              ),
            ),
        ]);
  }
}

// ================= Manual workouts (2026-12-10) =================
// Add Workout (Coach Workouts / My Workouts), the workout builder, exercise library, equipment filter and the
// Training carousel. Built on the existing collections, no new ones:
//   template   = workout_plans doc with kind:'template' (client-owned, no scheduled_date) + its workout_exercises.
//   occurrence = workout_plans doc for one date. `template` points at the definition whose exercises it uses
//                (a client template or a coach plan). Older plans without `template` use their own exercises.
//   session    = workout_sessions/{occurrenceId}_{uid} (unchanged), so every occurrence logs on its own.

/// Where an occurrence's exercises live: its template, or (older plans) the plan itself.
DocumentReference _exSource(Map<String, dynamic> p) =>
    _asRef(p['template']) ?? p['__ref'] as DocumentReference;

String _planId(Map<String, dynamic> p) => (p['__ref'] as DocumentReference).id;

bool _wkSameDay(DateTime? a, DateTime b) =>
    a != null && a.year == b.year && a.month == b.month && a.day == b.day;

DateTime? _wkDate(dynamic v) => v is Timestamp ? v.toDate() : null;

int _wkMillis(dynamic v) => v is Timestamp ? v.millisecondsSinceEpoch : 0;

/// Every workout scheduled on [day]: coach-assigned first, then in the order they were added.
List<Map<String, dynamic>> _plansOn(
    List<Map<String, dynamic>> plans, DateTime day) {
  final l = plans
      .where((p) =>
          p['kind'] != 'template' &&
          p['archived'] != true &&
          _wkSameDay(_wkDate(p['scheduled_date']), day))
      .toList();
  l.sort((a, b) {
    final ca = a['assigned_by_coach'] == true ? 0 : 1;
    final cb = b['assigned_by_coach'] == true ? 0 : 1;
    if (ca != cb) return ca.compareTo(cb);
    final t = _wkMillis(a['created_at']).compareTo(_wkMillis(b['created_at']));
    if (t != 0) return t;
    return _planId(a).compareTo(_planId(b));
  });
  return l;
}

/// One coach workout definition. A program day repeats every week as separate plan docs
/// ({assignmentId}_{date}), so the same day of the same assignment is one library entry.
String _coachKey(Map<String, dynamic> p) {
  final a = p['program_assignment'];
  final prog =
      a is DocumentReference ? a.id : (a ?? p['program_id'] ?? '').toString();
  final sd = p['scheduled_date'];
  if (prog.isNotEmpty && sd is Timestamp) {
    return 'p:$prog|${sd.toDate().toUtc().weekday}';
  }
  final t = _asRef(p['template']);
  return t?.path ?? (p['__ref'] as DocumentReference).path;
}

/// Coach Workouts: each definition once (its latest occurrence stands for it), alphabetical.
List<Map<String, dynamic>> _dedupeCoach(List<Map<String, dynamic>> plans) {
  final by = <String, Map<String, dynamic>>{};
  for (final p in plans) {
    if (p['assigned_by_coach'] != true) continue;
    final k = _coachKey(p);
    final cur = by[k];
    if (cur == null ||
        _wkMillis(p['scheduled_date']) > _wkMillis(cur['scheduled_date'])) {
      by[k] = p;
    }
  }
  return by.values.toList()
    ..sort((a, b) => (a['workout_name'] ?? '')
        .toString()
        .toLowerCase()
        .compareTo((b['workout_name'] ?? '').toString().toLowerCase()));
}

/// My Workouts: saved templates (newest first), then custom workouts saved before templates existed,
/// once per name.
List<Map<String, dynamic>> _myTemplates(List<Map<String, dynamic>> plans) {
  final out = <Map<String, dynamic>>[];
  final names = <String>{};
  final t = plans
      .where((p) => p['kind'] == 'template' && p['archived'] != true)
      .toList()
    ..sort((a, b) =>
        _wkMillis(b['created_at']).compareTo(_wkMillis(a['created_at'])));
  for (final p in t) {
    out.add(p);
    names.add((p['workout_name'] ?? '').toString().trim().toLowerCase());
  }
  final legacy = plans
      .where((p) =>
          p['assigned_by_coach'] != true &&
          p['kind'] != 'template' &&
          p['template'] == null &&
          p['library_hidden'] != true &&
          (p['workout_type'] ?? '').toString() == 'Custom')
      .toList()
    ..sort((a, b) => _wkMillis(b['scheduled_date'])
        .compareTo(_wkMillis(a['scheduled_date'])));
  for (final p in legacy) {
    if (names.add((p['workout_name'] ?? '').toString().trim().toLowerCase())) {
      out.add(p);
    }
  }
  return out;
}

class _WkWrite {
  _WkWrite(this.ref, this.data, {this.merge = false});
  final DocumentReference ref;
  final Map<String, dynamic> data;
  final bool merge;
}

/// All writes of one save go in one batch. The test harness swaps this out to record them.
Future<void> Function(List<_WkWrite>) _wkCommit = (ws) {
  final b = FirebaseFirestore.instance.batch();
  for (final w in ws) {
    if (w.merge) {
      b.set(w.ref, w.data, SetOptions(merge: true));
    } else {
      b.set(w.ref, w.data);
    }
  }
  return b.commit();
};

DocumentReference? Function() _wkMe = () => currentUserReference;

bool _isTimedEx(_CatEx e) {
  final n = e.name.toLowerCase();
  return e.category == 'cardio' ||
      e.category == 'stretching' ||
      n.contains('plank') ||
      n.contains(' hold');
}

String _bexSummary(_BEx b, bool kg) {
  final parts = <String>[
    b.timed ? '${b.setsN} × ${b.durN} sec' : '${b.setsN} × ${b.repsN}',
    if (!b.timed && (b.weightN ?? 0) > 0)
      '${_numStr(b.weightN!)} ${kg ? 'kg' : 'lb'}',
    '${b.restN}s rest',
  ];
  return parts.join(' $_kDot ');
}

/// The writes for saving a workout from the builder: the reusable template and its exercises, the
/// occurrence for the selected date (when scheduling), and the archived old version (when editing).
List<_WkWrite> _wkSavePayload({
  required DocumentReference me,
  DocumentReference? coach,
  required DocumentReference tpl,
  DocumentReference? occ,
  DateTime? date,
  required String name,
  required List<_BEx> items,
  required bool kg,
  DocumentReference? replaces,
}) {
  var secs = 0;
  var sets = 0;
  for (final s in items) {
    secs += s.setsN * ((s.timed ? s.durN : 40) + s.restN);
    sets += s.setsN;
  }
  final mins = (secs / 60).round().clamp(5, 240);
  final muscles = <String>{for (final s in items) ...s.ex.primary}.toList();
  final img = items.isEmpty ? '' : items.first.ex.image;
  final now = FieldValue.serverTimestamp();
  final common = <String, dynamic>{
    'client': me,
    if (coach != null) 'coach': coach,
    'workout_name': name.trim(),
    'workout_type': 'Custom',
    'duration_min': mins,
    'muscle_groups': muscles,
    'image_url': img,
    'assigned_by_coach': false,
    'created_by_client': true,
    'notes': '',
    'exercise_count': items.length,
    'total_sets': sets,
  };
  final out = <_WkWrite>[
    _WkWrite(tpl, {
      ...common,
      'kind': 'template',
      'status': 'template',
      'archived': false,
      'created_at': now,
      'updated_at': now,
    }),
  ];
  for (int i = 0; i < items.length; i++) {
    final s = items[i];
    out.add(_WkWrite(
        FirebaseFirestore.instance
            .collection('workout_exercises')
            .doc('${tpl.id}_$i'),
        {
          'workout': tpl,
          'exercise_name': s.ex.name,
          'exercise_order': i,
          'exercise_type': s.timed ? 'duration' : 'reps',
          'sets': s.setsN,
          'target_reps': s.timed ? '${s.durN} sec' : '${s.repsN}',
          if (s.timed) 'target_duration_sec': s.durN,
          'rest_seconds': s.restN,
          'target_weight': s.timed ? 0 : (s.weightN ?? 0),
          'target_weight_unit': kg ? 'kg' : 'lb',
          'instructions': s.notes.trim(),
          'coach_notes': '',
          'video_url': '',
          'thumbnail_url': s.ex.image,
          'muscle_groups': s.ex.primary,
          'equipment': s.ex.equipment,
          'catalog_id': s.ex.id,
        }));
  }
  if (occ != null && date != null) {
    out.add(_WkWrite(occ, {
      ...common,
      'status': 'scheduled',
      'template': tpl,
      'template_source': 'client',
      'scheduled_date':
          Timestamp.fromDate(DateTime(date.year, date.month, date.day, 12)),
      'created_at': now,
    }));
  }
  if (replaces != null) {
    out.add(_WkWrite(
        replaces, {'archived': true, 'replaced_by': tpl, 'updated_at': now},
        merge: true));
  }
  return out;
}

/// A new occurrence of an existing workout (coach plan or saved template) on [date]. It points at the
/// definition instead of copying its exercises.
Map<String, dynamic> _wkOccurrenceFrom(Map<String, dynamic> src,
    {required DocumentReference me,
    DocumentReference? coach,
    required DateTime date,
    int? exercises}) {
  final fromCoach = src['assigned_by_coach'] == true;
  return {
    'client': me,
    if (coach != null) 'coach': coach,
    'workout_name': (src['workout_name'] ?? 'Workout').toString(),
    'workout_type': (src['workout_type'] ?? 'Custom').toString(),
    'duration_min': _asI(src['duration_min']) ?? 0,
    'muscle_groups':
        src['muscle_groups'] is List ? src['muscle_groups'] : const [],
    'image_url': (src['image_url'] ?? '').toString(),
    'assigned_by_coach': false,
    'created_by_client': true,
    'status': 'scheduled',
    'notes': '',
    'template': _exSource(src),
    'template_source': fromCoach ? 'coach' : 'client',
    if (exercises != null) 'exercise_count': exercises,
    'scheduled_date':
        Timestamp.fromDate(DateTime(date.year, date.month, date.day, 12)),
    'created_at': FieldValue.serverTimestamp(),
  };
}

/// Rebuilds editable builder items from saved workout_exercises rows.
List<_BEx> _bexFromRows(List<Map<String, dynamic>> rows) => [
      for (final r in rows)
        _BEx(
          _CatEx(
            id: (r['catalog_id'] ?? '').toString(),
            name: (r['exercise_name'] ?? 'Exercise').toString(),
            equipment: (r['equipment'] ?? '').toString(),
            category: r['exercise_type'] == 'duration' ? 'cardio' : 'strength',
            level: '',
            primary: r['muscle_groups'] is List
                ? (r['muscle_groups'] as List).map((e) => e.toString()).toList()
                : <String>[],
            secondary: const [],
            instructions: const [],
          ),
          sets: _asI(r['sets']) ?? 3,
          reps: int.tryParse((r['target_reps'] ?? '').toString()) ?? 10,
          weight: _asD(r['target_weight']),
          rest: _asI(r['rest_seconds']) ?? 60,
          dur: _asI(r['target_duration_sec']) ??
              int.tryParse((r['target_reps'] ?? '')
                  .toString()
                  .replaceAll(RegExp(r'[^0-9]'), '')) ??
              30,
          timed: r['exercise_type'] == 'duration',
        )..notes = (r['instructions'] ?? '').toString(),
    ];

class _AddResult {
  _AddResult(this.planId, this.date, {this.start = false, this.synced = true});
  final String planId;
  final DateTime date;
  final bool start;
  final bool synced;
}

/// Underlined text tabs, the same look as Nutrition / Training / Progress.
class _WkTabs extends StatelessWidget {
  const _WkTabs(
      {required this.names, required this.index, required this.onTap});
  final List<String> names;
  final int index;
  final ValueChanged<int> onTap;
  @override
  Widget build(BuildContext context) => Row(children: [
        for (int i = 0; i < names.length; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == index,
              label: names[i],
              excludeSemantics: true,
              onTap: () => onTap(i),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 180),
                        style: TextStyle(
                            fontFamily: 'Geist',
                            fontSize: 17,
                            fontWeight:
                                i == index ? FontWeight.w700 : FontWeight.w500,
                            color: i == index ? _kInk : _kGray),
                        child: Text(names[i], maxLines: 1),
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                      height: 4,
                      margin: EdgeInsets.symmetric(
                          horizontal: i == index ? 14 : 38),
                      decoration: BoxDecoration(
                          color: i == index ? _kInk : Colors.transparent,
                          borderRadius: BorderRadius.circular(2)),
                    ),
                  ]),
                ),
              ),
            ),
          ),
      ]);
}

Widget _wkBackRow(BuildContext context,
        {VoidCallback? onBack, Widget? trailing}) =>
    Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 8, 0),
      child: Row(children: [
        IconButton(
            onPressed: onBack ?? () => Navigator.maybePop(context),
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back, size: 26, color: _kInk),
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44)),
        const Spacer(),
        if (trailing != null) trailing,
      ]),
    );

Widget _wkBottomBar(BuildContext context, List<Widget> children) => Container(
      padding: EdgeInsets.fromLTRB(
          20, 10, 20, math.max(MediaQuery.of(context).padding.bottom, 14)),
      decoration: const BoxDecoration(
          color: Colors.white, border: Border(top: BorderSide(color: _kLine))),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children),
    );

Future<_AddResult?> _showAddWorkout(BuildContext context,
        {required DateTime date, required bool kg, DocumentReference? coach}) =>
    showModalBottomSheet<_AddResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withAlpha(115),
      builder: (_) => _AddWorkoutSheet(date: date, kg: kg, coach: coach),
    );

/// Add Workout. Everything inside (library, builder, exercise picker, filters) runs in one nested
/// navigator, so the flow never stacks extra modals.
class _AddWorkoutSheet extends StatefulWidget {
  const _AddWorkoutSheet(
      {required this.date, required this.kg, this.coach, this.load});
  final DateTime date;
  final bool kg;
  final DocumentReference? coach;

  /// Test hook: the client's workout_plans rows.
  final Future<List<Map<String, dynamic>>> Function()? load;
  @override
  State<_AddWorkoutSheet> createState() => _AddWorkoutSheetState();
}

class _AddWorkoutSheetState extends State<_AddWorkoutSheet> {
  final _nav = GlobalKey<NavigatorState>();

  void _close([_AddResult? r]) {
    if (mounted) Navigator.of(context).pop(r);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // The sheet is the only thing that makes room for the keyboard. Its pages get the keyboard inset
    // removed, otherwise each Scaffold inside shrinks by the same amount again and the content vanishes.
    final h = math.max(
        280.0,
        math.min(mq.size.height * 0.94,
            mq.size.height - mq.viewInsets.bottom - mq.padding.top - 8));
    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: Container(
        height: h,
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: MediaQuery.removeViewInsets(
          context: context,
          removeBottom: true,
          child: DefaultTextStyle.merge(
            style: const TextStyle(fontFamily: 'Geist'),
            child: Navigator(
              key: _nav,
              onGenerateRoute: (_) => PageRouteBuilder(
                  pageBuilder: (_, __, ___) => _AddHome(
                      date: widget.date,
                      kg: widget.kg,
                      coach: widget.coach,
                      load: widget.load,
                      close: _close)),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddHome extends StatefulWidget {
  const _AddHome(
      {required this.date,
      required this.kg,
      this.coach,
      this.load,
      required this.close});
  final DateTime date;
  final bool kg;
  final DocumentReference? coach;
  final Future<List<Map<String, dynamic>>> Function()? load;
  final void Function([_AddResult?]) close;
  @override
  State<_AddHome> createState() => _AddHomeState();
}

class _AddHomeState extends State<_AddHome> {
  int _tab = 0;
  bool _loading = true;
  bool _error = false;
  List<Map<String, dynamic>> _coach = [], _mine = [];
  final Map<String, int> _counts = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<List<Map<String, dynamic>>> _fetch() async {
    final me = _wkMe();
    if (me == null) return [];
    final q = await FirebaseFirestore.instance
        .collection('workout_plans')
        .where('client', isEqualTo: me)
        .get();
    return q.docs
        .map((d) => <String, dynamic>{...d.data(), '__ref': d.reference})
        .toList();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final rows = await (widget.load?.call() ?? _fetch());
      if (!mounted) return;
      setState(() {
        _coach = _dedupeCoach(rows);
        _mine = _myTemplates(rows);
        _loading = false;
      });
      if (widget.load != null) return;
      // Exercise counts for rows saved before exercise_count existed.
      await Future.wait([..._coach, ..._mine]
          .where((m) => _asI(m['exercise_count']) == null)
          .take(40)
          .map((m) async {
        final src = _exSource(m);
        try {
          final agg = await FirebaseFirestore.instance
              .collection('workout_exercises')
              .where('workout', isEqualTo: src)
              .count()
              .get();
          _counts[src.id] = agg.count ?? 0;
        } catch (_) {}
      }));
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = true;
        });
      }
    }
  }

  String _sub(Map<String, dynamic> m) {
    final n = _asI(m['exercise_count']) ?? _counts[_exSource(m).id];
    final mins = _asI(m['duration_min']) ?? 0;
    final mg = m['muscle_groups'] is List
        ? (m['muscle_groups'] as List)
            .map((e) => _muscle(e.toString()))
            .toSet()
            .take(2)
            .join(', ')
        : '';
    return [
      if (n != null) '$n ${n == 1 ? 'exercise' : 'exercises'}',
      if (mins > 0) '~$mins min',
      if (mg.isNotEmpty) mg,
    ].join(' $_kDot ');
  }

  Future<void> _open(Map<String, dynamic> m, bool mine) async {
    await Navigator.of(context).push(CupertinoPageRoute(
        builder: (_) => _WkDetail(
            src: m,
            mine: mine,
            date: widget.date,
            kg: widget.kg,
            coach: widget.coach,
            close: widget.close,
            changed: _load)));
  }

  Future<void> _create() async {
    await Navigator.of(context).push(CupertinoPageRoute(
        builder: (_) => _WorkoutBuilder(
            date: widget.date,
            kg: widget.kg,
            coach: widget.coach,
            onDone: (r) => widget.close(r))));
  }

  Widget _state(String title, String body, {bool retry = false}) => Padding(
        padding: const EdgeInsets.only(top: 28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w600, color: _kInk)),
          const SizedBox(height: 4),
          Text(body,
              style:
                  const TextStyle(fontSize: 15.5, height: 1.4, color: _kGray)),
          if (retry)
            TextButton(
                onPressed: _load,
                style: TextButton.styleFrom(
                    foregroundColor: _kOrange,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(44, 44)),
                child: const Text('Try again',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
        ]),
      );

  Widget _list(List<Map<String, dynamic>> rows, bool mine) {
    if (_loading) {
      return const Center(
          child: Padding(
              padding: EdgeInsets.only(top: 40),
              child:
                  CircularProgressIndicator(color: _kOrange, strokeWidth: 2)));
    }
    if (_error) {
      return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            _state('Couldn’t load your workouts',
                'Check your connection and try again.',
                retry: true)
          ]);
    }
    if (rows.isEmpty) {
      return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            mine
                ? _state('No saved workouts yet',
                    'Workouts you create are saved here so you can use them again.')
                : _state('No workouts from your coach yet',
                    'Workouts your coach assigns will appear here.'),
          ]);
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      itemCount: rows.length,
      itemBuilder: (_, i) => _SettingsRow(
          Icons.fitness_center,
          (rows[i]['workout_name'] ?? 'Workout').toString(),
          _sub(rows[i]),
          () => _open(rows[i], mine),
          divider: i < rows.length - 1),
    );
  }

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
              child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 8),
                  decoration: BoxDecoration(
                      color: const Color(0xFFDDDDE1),
                      borderRadius: BorderRadius.circular(4)))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
            child: Row(children: [
              Expanded(
                  child: Semantics(
                      header: true,
                      child: Text('Add Workout', style: _serif(30)))),
              IconButton(
                  onPressed: () => widget.close(),
                  tooltip: 'Close',
                  icon: const Icon(Icons.close_rounded, size: 28, color: _kInk),
                  constraints:
                      const BoxConstraints(minWidth: 44, minHeight: 44)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _WkTabs(
                names: const ['Coach Workouts', 'My Workouts'],
                index: _tab,
                onTap: (i) => setState(() => _tab = i)),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: KeyedSubtree(
                  key: ValueKey(_tab),
                  child: _tab == 0 ? _list(_coach, false) : _list(_mine, true)),
            ),
          ),
          if (_tab == 1)
            _wkBottomBar(context, [
              _Btn('Create Workout', _create,
                  kind: _BtnKind.orange, height: 54, radius: 27),
            ]),
        ]),
      );
}

/// A saved or coach workout: its exercises, Add to the selected day, Start, and (for the client's own)
/// Edit / Duplicate / Delete.
class _WkDetail extends StatefulWidget {
  const _WkDetail(
      {required this.src,
      required this.mine,
      required this.date,
      required this.kg,
      this.coach,
      required this.close,
      required this.changed,
      this.rows});
  final Map<String, dynamic> src;
  final bool mine;
  final DateTime date;
  final bool kg;
  final DocumentReference? coach;
  final void Function([_AddResult?]) close;
  final Future<void> Function() changed;

  /// Test hook: the workout's exercise rows.
  final List<Map<String, dynamic>>? rows;
  @override
  State<_WkDetail> createState() => _WkDetailState();
}

class _WkDetailState extends State<_WkDetail> {
  List<Map<String, dynamic>>? _rows;
  bool _error = false;
  bool _busy = false;
  String? _err;
  DocumentReference?
      _occ; // one id per screen, so a retry or double tap never adds two

  @override
  void initState() {
    super.initState();
    if (widget.rows != null) {
      _rows = widget.rows;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _error = false);
    try {
      final q = await FirebaseFirestore.instance
          .collection('workout_exercises')
          .where('workout', isEqualTo: _exSource(widget.src))
          .get();
      final rows = q.docs
          .map((e) => <String, dynamic>{...e.data(), '__ref': e.reference})
          .toList()
        ..sort((a, b) => ((a['exercise_order'] ?? 0) as num)
            .compareTo((b['exercise_order'] ?? 0) as num));
      if (mounted) setState(() => _rows = rows);
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  bool get _today => _wkSameDay(widget.date, DateTime.now());

  Future<void> _add({bool start = false}) async {
    final me = _wkMe();
    if (_busy || me == null) return;
    setState(() {
      _busy = true;
      _err = null;
    });
    _occ ??= FirebaseFirestore.instance.collection('workout_plans').doc();
    final data = _wkOccurrenceFrom(widget.src,
        me: me,
        coach: widget.coach,
        date: widget.date,
        exercises: _rows?.length);
    try {
      final synced = await _queued(_wkCommit([_WkWrite(_occ!, data)]));
      HapticFeedback.mediumImpact();
      widget.close(
          _AddResult(_occ!.id, widget.date, start: start, synced: synced));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _err =
            'Couldn’t add this workout. Check your connection and try again.';
      });
    }
  }

  Future<void> _edit({bool copy = false}) async {
    final rows = _rows;
    if (rows == null) return;
    final name = (widget.src['workout_name'] ?? '').toString();
    await Navigator.of(context).push(CupertinoPageRoute(
        builder: (_) => _WorkoutBuilder(
            date: widget.date,
            kg: widget.kg,
            coach: widget.coach,
            schedule: false,
            title: copy ? 'Duplicate Workout' : 'Edit Workout',
            initName: copy ? '$name copy' : name,
            initItems: _bexFromRows(rows),
            replaces: copy || widget.src['kind'] != 'template'
                ? null
                : widget.src['__ref'] as DocumentReference,
            onDone: (_) async {
              await widget.changed();
              if (mounted) {
                Navigator.of(context).popUntil((r) => r.isFirst);
              }
            })));
  }

  Future<void> _delete() async {
    final ok = await _showEnvSheet<bool>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Delete this workout?'),
            const SizedBox(height: 6),
            const Text(
                'It’s removed from My Workouts. Workouts you already scheduled or completed stay in your history.',
                style: TextStyle(fontSize: 15.5, height: 1.4, color: _kGray)),
            const SizedBox(height: 18),
            _Btn('Keep workout', () => Navigator.pop(c, false),
                kind: _BtnKind.orange, height: 54, radius: 27),
            TextButton(
                onPressed: () => Navigator.pop(c, true),
                style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFD32F2F),
                    minimumSize: const Size(44, 52)),
                child: const Text('Delete workout',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          ]),
      maxHeight: 0.6,
    );
    if (ok != true || !mounted) return;
    final ref = widget.src['__ref'] as DocumentReference;
    // Never a hard delete: scheduled and completed occurrences still point at this definition.
    final field =
        widget.src['kind'] == 'template' ? 'archived' : 'library_hidden';
    try {
      await _queued(_wkCommit([
        _WkWrite(ref, {field: true, 'updated_at': FieldValue.serverTimestamp()},
            merge: true)
      ]));
      await widget.changed();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        _envBanner(context, 'error', 'Workout not deleted',
            message: 'Check your connection and try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.src;
    final name = (m['workout_name'] ?? 'Workout').toString();
    final rows = _rows;
    final mins = _asI(m['duration_min']) ?? 0;
    final sets = rows?.fold<int>(0, (a, r) => a + (_asI(r['sets']) ?? 0)) ?? 0;
    final meta = [
      if (rows != null)
        '${rows.length} ${rows.length == 1 ? 'exercise' : 'exercises'}',
      if (rows != null && sets > 0) '$sets sets',
      if (mins > 0) '~$mins min',
    ].join(' $_kDot ');
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _wkBackRow(context,
            trailing: widget.mine
                ? PopupMenuButton<String>(
                    tooltip: 'More options',
                    icon: const Icon(Icons.more_horiz, size: 26, color: _kInk),
                    color: Colors.white,
                    onSelected: (v) {
                      if (v == 'edit') _edit();
                      if (v == 'dup') _edit(copy: true);
                      if (v == 'del') _delete();
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                          value: 'edit',
                          enabled: rows != null,
                          child: const Text('Edit workout')),
                      PopupMenuItem(
                          value: 'dup',
                          enabled: rows != null,
                          child: const Text('Duplicate')),
                      const PopupMenuItem(
                          value: 'del',
                          child: Text('Delete',
                              style: TextStyle(color: Color(0xFFD32F2F)))),
                    ],
                  )
                : null),
        Expanded(
          child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                Semantics(header: true, child: Text(name, style: _serif(30))),
                const SizedBox(height: 6),
                Text(
                    [
                      m['assigned_by_coach'] == true
                          ? 'From your coach'
                          : 'Created by you',
                      if (meta.isNotEmpty) meta,
                    ].join(' $_kDot '),
                    style: const TextStyle(fontSize: 15.5, color: _kGray)),
                const SizedBox(height: 22),
                const Text('Exercises',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: _kInk)),
                if (_error)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(children: [
                      const Expanded(
                          child: Text('Couldn’t load the exercises.',
                              style: TextStyle(fontSize: 15.5, color: _kGray))),
                      TextButton(
                          onPressed: _load,
                          style:
                              TextButton.styleFrom(foregroundColor: _kOrange),
                          child: const Text('Try again',
                              style: TextStyle(fontWeight: FontWeight.w600))),
                    ]),
                  )
                else if (rows == null)
                  const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                          child: CircularProgressIndicator(
                              color: _kOrange, strokeWidth: 2)))
                else if (rows.isEmpty)
                  const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text('This workout has no exercises.',
                          style: TextStyle(fontSize: 15.5, color: _kGray)))
                else
                  for (int i = 0; i < rows.length; i++)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                          border: i < rows.length - 1
                              ? const Border(bottom: BorderSide(color: _kLine))
                              : null),
                      child: Row(children: [
                        _thumb(_exImage(rows[i]), 56, 48),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    (rows[i]['exercise_name'] ?? 'Exercise')
                                        .toString(),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w600,
                                        color: _kInk)),
                                const SizedBox(height: 2),
                                Text(
                                    [
                                      '${_asI(rows[i]['sets']) ?? 0} × ${rows[i]['target_reps'] ?? ''}',
                                      if ((_asD(rows[i]['target_weight']) ??
                                              0) >
                                          0)
                                        '${_numStr(_asD(rows[i]['target_weight'])!)} ${(rows[i]['target_weight_unit'] ?? 'lb')}',
                                      if (_asI(rows[i]['rest_seconds']) != null)
                                        '${_asI(rows[i]['rest_seconds'])}s rest',
                                    ].join(' $_kDot '),
                                    style: const TextStyle(
                                        fontSize: 14.5, color: _kGray)),
                              ]),
                        ),
                      ]),
                    ),
              ]),
        ),
        _wkBottomBar(context, [
          if (_err != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_err!,
                  style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFD32F2F))),
            ),
          _Btn(_busy ? 'Adding…' : 'Add to ${_dayLabel(widget.date)}',
              _busy || rows == null || rows.isEmpty ? null : () => _add(),
              kind: _BtnKind.orange, height: 54, radius: 27),
          if (_today)
            TextButton(
                onPressed: _busy || rows == null || rows.isEmpty
                    ? null
                    : () => _add(start: true),
                style: TextButton.styleFrom(
                    foregroundColor: _kInk, minimumSize: const Size(44, 48)),
                child: const Text('Start Workout',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
        ]),
      ]),
    );
  }
}

// ---------------- Workout builder ----------------
class _WorkoutBuilder extends StatefulWidget {
  const _WorkoutBuilder(
      {required this.date,
      this.kg = false,
      this.coach,
      this.schedule = true,
      this.title = 'Create Workout',
      this.initName,
      this.initItems,
      this.replaces,
      required this.onDone});
  final DateTime date;
  final bool kg;
  final DocumentReference? coach;

  /// Saving from Add Workout also puts the workout on the selected day. Editing a saved workout does not.
  final bool schedule;
  final String title;
  final String? initName;
  final List<_BEx>? initItems;
  final DocumentReference? replaces;
  final void Function(_AddResult) onDone;
  @override
  State<_WorkoutBuilder> createState() => _WorkoutBuilderState();
}

class _WorkoutBuilderState extends State<_WorkoutBuilder> {
  final _name = TextEditingController();
  List<_BEx> _items = [];
  String? _open;
  bool _saving = false;
  bool _saved = false;
  bool _dirty = false;
  String? _err;
  DocumentReference? _tpl,
      _occ; // fixed per draft, so a retried save rewrites the same documents

  bool get _fresh => widget.initItems == null && widget.initName == null;

  @override
  void initState() {
    super.initState();
    if (!_fresh) {
      _name.text = widget.initName ?? '';
      _items = widget.initItems ?? [];
    } else if (_Draft.has) {
      _name.text = _Draft.name;
      _items = _Draft.items;
      _Draft.clear();
      _dirty = true;
    }
    _name.addListener(_touch);
  }

  void _touch() {
    if (mounted) setState(() => _dirty = true);
  }

  @override
  void dispose() {
    // Leaving the sheet keeps a new workout's draft for next time.
    if (_fresh &&
        !_saved &&
        (_items.isNotEmpty || _name.text.trim().isNotEmpty)) {
      _Draft.name = _name.text;
      _Draft.items = _items;
    }
    _name.dispose();
    super.dispose();
  }

  int get _totalSets => _items.fold(0, (a, b) => a + b.setsN);
  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      _items.isNotEmpty &&
      _items.every((e) => e.valid);
  bool get _canStart =>
      widget.schedule && _wkSameDay(widget.date, DateTime.now());

  Future<bool> _confirmLeave() async {
    if (!_dirty || (_items.isEmpty && _name.text.trim().isEmpty)) return true;
    final r = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Leave this workout?'),
            const SizedBox(height: 6),
            Text(
                _fresh
                    ? 'Keep a draft to finish later, or discard your changes.'
                    : 'Your changes haven’t been saved.',
                style: const TextStyle(
                    fontSize: 15.5, height: 1.4, color: _kGray)),
            const SizedBox(height: 18),
            _Btn('Keep editing', () => Navigator.pop(c, 'stay'),
                kind: _BtnKind.orange, height: 54, radius: 27),
            if (_fresh)
              TextButton(
                  onPressed: () => Navigator.pop(c, 'draft'),
                  style: TextButton.styleFrom(
                      foregroundColor: _kInk, minimumSize: const Size(44, 50)),
                  child: const Text('Keep draft',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600))),
            TextButton(
                onPressed: () => Navigator.pop(c, 'discard'),
                style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFD32F2F),
                    minimumSize: const Size(44, 50)),
                child: const Text('Discard',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          ]),
      maxHeight: 0.6,
    );
    if (r == 'draft') return true; // dispose() keeps it
    if (r == 'discard') {
      _items = [];
      _name.removeListener(_touch);
      _name.clear();
      return true;
    }
    return false;
  }

  Future<void> _back() async {
    FocusScope.of(context).unfocus();
    if (await _confirmLeave() && mounted) Navigator.of(context).pop();
  }

  Future<void> _addExercises() async {
    FocusScope.of(context).unfocus();
    final picked = await Navigator.of(context).push<List<_CatEx>>(
        CupertinoPageRoute(
            builder: (_) => _ExerciseLibrary(
                existing: _items.map((e) => e.ex.id).toSet())));
    if (picked == null || picked.isEmpty || !mounted) return;
    setState(() {
      _items.addAll(picked.map((e) => _BEx(e, reps: e.bodyweight ? 12 : 10)));
      _dirty = true;
      _err = null;
    });
  }

  void _remove(_BEx b) {
    final i = _items.indexOf(b);
    if (i < 0) return;
    setState(() {
      _items.removeAt(i);
      _dirty = true;
      if (_open == b.key) _open = null;
    });
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('${b.ex.name} removed'),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
            label: 'Undo',
            textColor: _kOrange,
            onPressed: () {
              if (mounted) {
                setState(() => _items.insert(math.min(i, _items.length), b));
              }
            }),
      ));
  }

  void _duplicate(_BEx b) {
    final i = _items.indexOf(b);
    setState(() {
      _items.insert(i + 1, b.copy());
      _dirty = true;
    });
  }

  Future<void> _save({bool start = false}) async {
    FocusScope.of(context).unfocus();
    if (_saving) return;
    if (!_valid) {
      setState(() => _err = _name.text.trim().isEmpty
          ? 'Give your workout a name.'
          : _items.isEmpty
              ? 'Add at least one exercise.'
              : 'Check the highlighted values.');
      return;
    }
    final me = _wkMe();
    if (me == null) {
      setState(() => _err = 'Please sign in again.');
      return;
    }
    setState(() {
      _saving = true;
      _err = null;
    });
    final db = FirebaseFirestore.instance;
    _tpl ??= db.collection('workout_plans').doc();
    if (widget.schedule) _occ ??= db.collection('workout_plans').doc();
    final writes = _wkSavePayload(
        me: me,
        coach: widget.coach,
        tpl: _tpl!,
        occ: _occ,
        date: widget.schedule ? widget.date : null,
        name: _name.text,
        items: _items,
        kg: widget.kg,
        replaces: widget.replaces);
    try {
      // Waits for the batch (all documents together). Offline it is kept on the device and synced later;
      // nothing is reported as saved before the write is accepted locally.
      final synced = await _queued(_wkCommit(writes));
      _saved = true;
      _dirty = false;
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      widget.onDone(_AddResult((_occ ?? _tpl)!.id, widget.date,
          start: start, synced: synced));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _err = 'Couldn’t save. Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _items.length;
    return PopScope(
      canPop: !_dirty || _saved,
      onPopInvoked: (didPop) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        resizeToAvoidBottomInset: true,
        body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _wkBackRow(context, onBack: _back),
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              buildDefaultDragHandles: false,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              header: Column(
                key: const ValueKey('hdr'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                      header: true,
                      child: Text(widget.title, style: _serif(30))),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    maxLength: 60,
                    style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        color: _kInk),
                    decoration: const InputDecoration(
                      hintText: 'Workout name',
                      hintStyle: TextStyle(color: Color(0xFFB8B8BF)),
                      counterText: '',
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                      enabledBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: Color(0xFFE2E2E6))),
                      focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: _kOrange, width: 1.5)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(children: [
                    const Text('Exercises',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: _kInk)),
                    const SizedBox(width: 12),
                    if (n > 0)
                      Expanded(
                        child: Text(
                            '$n ${n == 1 ? 'exercise' : 'exercises'} $_kDot $_totalSets sets',
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontSize: 15, color: _kGray)),
                      ),
                  ]),
                  if (n == 0)
                    const Padding(
                      padding: EdgeInsets.only(top: 12, bottom: 4),
                      child: Text(
                          'Add exercises from the library to build your workout.',
                          style: TextStyle(
                              fontSize: 15.5, height: 1.4, color: _kGray)),
                    ),
                ],
              ),
              footer: Padding(
                key: const ValueKey('ftr'),
                padding: const EdgeInsets.only(top: 2),
                child: _SettingsRow(
                    Icons.add, 'Add Exercises', '', _addExercises,
                    divider: false, chevron: false),
              ),
              itemCount: n,
              proxyDecorator: (child, _, __) =>
                  Material(color: Colors.white, elevation: 4, child: child),
              onReorder: (a, b) {
                HapticFeedback.selectionClick();
                setState(() {
                  if (b > a) b -= 1;
                  _items.insert(b, _items.removeAt(a));
                  _dirty = true;
                });
              },
              itemBuilder: (_, i) => _tile(i),
            ),
          ),
          _wkBottomBar(context, [
            if (_err != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_err!,
                    style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFD32F2F))),
              ),
            if (_canStart)
              Row(children: [
                Expanded(
                    child: _Btn('Start Workout',
                        _valid && !_saving ? () => _save(start: true) : null,
                        kind: _BtnKind.outline, height: 54, radius: 27)),
                const SizedBox(width: 10),
                Expanded(
                    child: _Btn(_saving ? 'Saving…' : 'Save Workout',
                        _valid && !_saving ? () => _save() : null,
                        kind: _BtnKind.orange, height: 54, radius: 27)),
              ])
            else
              _Btn(_saving ? 'Saving…' : 'Save Workout',
                  _valid && !_saving ? () => _save() : null,
                  kind: _BtnKind.orange, height: 54, radius: 27),
          ]),
        ]),
      ),
    );
  }

  Widget _tile(int i) {
    final b = _items[i];
    final open = _open == b.key;
    final unit = widget.kg ? 'kg' : 'lb';
    return Column(
      key: ValueKey(b.key),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: open,
          label: '${b.ex.name}, ${_bexSummary(b, widget.kg)}',
          excludeSemantics: true,
          onTap: () => setState(() => _open = open ? null : b.key),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _open = open ? null : b.key),
            child: Container(
              constraints: const BoxConstraints(minHeight: 70),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                  border: open
                      ? null
                      : const Border(bottom: BorderSide(color: _kLine))),
              child: Row(children: [
                _thumb(b.ex.image, 56, 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b.ex.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w600,
                                color: _kInk)),
                        const SizedBox(height: 2),
                        Text(_bexSummary(b, widget.kg),
                            style: TextStyle(
                                fontSize: 14.5,
                                color: b.valid
                                    ? _kGray
                                    : const Color(0xFFD32F2F))),
                      ]),
                ),
                Icon(open ? Icons.expand_less : Icons.expand_more,
                    size: 24, color: _kInk),
                ReorderableDragStartListener(
                  index: i,
                  child: const Padding(
                    padding: EdgeInsets.fromLTRB(10, 10, 0, 10),
                    child: Icon(Icons.drag_handle, size: 24, color: _kGray),
                  ),
                ),
              ]),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: !open
              ? const SizedBox(width: double.infinity)
              : Container(
                  padding: const EdgeInsets.only(bottom: 10),
                  decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: _kLine))),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: _UnitToggle(
                              options: const ['Reps', 'Time'],
                              value: b.timed ? 'Time' : 'Reps',
                              onChanged: (v) => setState(() {
                                    b.timed = v == 'Time';
                                    _dirty = true;
                                  })),
                        ),
                        const SizedBox(height: 10),
                        Row(children: [
                          _cfg('Sets', b.sets, b.setsN >= 1 && b.setsN <= 20),
                          const SizedBox(width: 10),
                          if (b.timed)
                            _cfg(
                                'Seconds', b.dur, b.durN >= 5 && b.durN <= 3600)
                          else
                            _cfg(
                                'Reps', b.reps, b.repsN >= 1 && b.repsN <= 100),
                          if (!b.timed) ...[
                            const SizedBox(width: 10),
                            _cfg(
                                'Weight ($unit)',
                                b.weight,
                                b.weight.text.trim().isEmpty ||
                                    (b.weightN ?? -1) >= 0,
                                decimal: true,
                                hint: b.ex.bodyweight ? 'BW' : '—'),
                          ],
                          const SizedBox(width: 10),
                          _cfg('Rest (s)', b.rest,
                              b.restN >= 0 && b.restN <= 900),
                        ]),
                        const SizedBox(height: 4),
                        Row(children: [
                          TextButton(
                              onPressed: () => _duplicate(b),
                              style: TextButton.styleFrom(
                                  foregroundColor: _kInk,
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(44, 44)),
                              child: const Text('Duplicate',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w600))),
                          const SizedBox(width: 20),
                          TextButton(
                              onPressed: () => _remove(b),
                              style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFD32F2F),
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(44, 44)),
                              child: const Text('Remove',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w600))),
                        ]),
                      ]),
                ),
        ),
      ],
    );
  }

  Widget _cfg(String label, TextEditingController c, bool ok,
          {bool decimal = false, String hint = ''}) =>
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, color: _kGray)),
          const SizedBox(height: 4),
          SizedBox(
            height: 46,
            child: TextField(
              controller: c,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.numberWithOptions(decimal: decimal),
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                    RegExp(decimal ? r'^\d{0,4}(\.\d{0,1})?' : r'^\d{0,4}')),
              ],
              onChanged: (_) => setState(() => _dirty = true),
              onTap: () => c.selection =
                  TextSelection(baseOffset: 0, extentOffset: c.text.length),
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w600, color: _kInk),
              decoration: InputDecoration(
                isDense: true,
                hintText: hint,
                hintStyle: const TextStyle(color: Color(0xFFB8B8BF)),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                        color: ok
                            ? const Color(0xFFE2E2E6)
                            : const Color(0xFFD32F2F))),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                        color: ok ? _kOrange : const Color(0xFFD32F2F))),
              ),
            ),
          ),
        ]),
      );
}

// ---------------- Exercise library ----------------
class _ExerciseLibrary extends StatefulWidget {
  const _ExerciseLibrary({required this.existing, this.catalog});
  final Set<String> existing;

  /// Test hook: the catalog.
  final Future<List<_CatEx>>? catalog;
  @override
  State<_ExerciseLibrary> createState() => _ExerciseLibraryState();
}

class _ExerciseLibraryState extends State<_ExerciseLibrary> {
  final _q = TextEditingController();
  final _scroll = ScrollController();
  late Future<List<_CatEx>> _f;
  final Map<String, _CatEx> _sel = {}; // keeps tap order
  String _group = 'All';
  Set<String> _eq = {};
  String _query = '';
  Timer? _deb;

  @override
  void initState() {
    super.initState();
    _f = widget.catalog ?? _Catalog.load();
  }

  @override
  void dispose() {
    _deb?.cancel();
    _q.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<_CatEx> _filter(List<_CatEx> all) {
    final q = _query.toLowerCase().trim();
    final g = _kGroups[_group];
    return all.where((e) {
      if (g != null && !e.primary.any(g.contains)) return false;
      if (_eq.isNotEmpty && !_eq.contains(_equip(e.equipment))) return false;
      if (q.isNotEmpty &&
          !e.name.toLowerCase().contains(q) &&
          !e.primary.any((m) => _muscle(m).toLowerCase().contains(q))) {
        return false;
      }
      return true;
    }).toList();
  }

  void _toggle(_CatEx e) {
    if (widget.existing.contains(e.id)) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
                'Already in this workout. Use Duplicate on it to add it again.')));
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      if (_sel.remove(e.id) == null) _sel[e.id] = e;
    });
  }

  Future<void> _filters(List<_CatEx> all) async {
    FocusScope.of(context).unfocus();
    final opts = all.map((e) => _equip(e.equipment)).toSet().toList()..sort();
    final r = await _showEnvSheet<Set<String>>(
        context, (c) => _EquipFilter(options: opts, initial: _eq),
        maxHeight: 0.86);
    if (r != null && mounted) {
      setState(() => _eq = r);
      if (_scroll.hasClients) _scroll.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _sel.length;
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: FutureBuilder<List<_CatEx>>(
        future: _f,
        builder: (context, snap) {
          final all = snap.data ?? const <_CatEx>[];
          final list = _filter(all);
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _wkBackRow(context,
                    trailing: n == 0
                        ? null
                        : Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Text('$n selected',
                                style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w500,
                                    color: _kGray)),
                          )),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                            header: true,
                            child: Text('Exercises', style: _serif(30))),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(
                            child: Container(
                              height: 48,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                  color: _kSubtle,
                                  borderRadius: BorderRadius.circular(24)),
                              child: Row(children: [
                                const Icon(Icons.search,
                                    color: _kInk, size: 22),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _q,
                                    textInputAction: TextInputAction.search,
                                    onChanged: (v) {
                                      _deb?.cancel();
                                      _deb = Timer(
                                          const Duration(milliseconds: 180),
                                          () {
                                        if (mounted) setState(() => _query = v);
                                      });
                                    },
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      border: InputBorder.none,
                                      hintText: 'Search exercises',
                                      hintStyle: TextStyle(color: _kGray),
                                    ),
                                  ),
                                ),
                                if (_q.text.isNotEmpty)
                                  GestureDetector(
                                    onTap: () => setState(() {
                                      _q.clear();
                                      _query = '';
                                    }),
                                    child: const Icon(Icons.close,
                                        color: _kGray, size: 20),
                                  ),
                              ]),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            onPressed: all.isEmpty ? null : () => _filters(all),
                            tooltip: _eq.isEmpty
                                ? 'Filter by equipment'
                                : 'Filter by equipment, ${_eq.length} selected',
                            constraints: const BoxConstraints(
                                minWidth: 48, minHeight: 48),
                            icon: Stack(clipBehavior: Clip.none, children: [
                              const Icon(Icons.tune, size: 26, color: _kInk),
                              if (_eq.isNotEmpty)
                                Positioned(
                                    right: -3,
                                    top: -3,
                                    child: Container(
                                        width: 9,
                                        height: 9,
                                        decoration: const BoxDecoration(
                                            color: _kOrange,
                                            shape: BoxShape.circle))),
                            ]),
                          ),
                        ]),
                      ]),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      for (final g in ['All', ..._kGroups.keys])
                        Semantics(
                          button: true,
                          selected: _group == g,
                          label: g,
                          excludeSemantics: true,
                          onTap: () => setState(() => _group = g),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              setState(() => _group = g);
                              if (_scroll.hasClients) _scroll.jumpTo(0);
                            },
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 9),
                              child: IntrinsicWidth(
                                child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(g,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: _group == g
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: _group == g
                                                  ? _kInk
                                                  : _kGray)),
                                      const SizedBox(height: 6),
                                      Container(
                                          height: 3,
                                          decoration: BoxDecoration(
                                              color: _group == g
                                                  ? _kInk
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(2))),
                                    ]),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_eq.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 2, 8, 0),
                    child: Row(children: [
                      Expanded(
                        child: Text((_eq.toList()..sort()).join(', '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontSize: 14.5, color: _kGray)),
                      ),
                      TextButton(
                          onPressed: () => setState(() => _eq = {}),
                          style:
                              TextButton.styleFrom(foregroundColor: _kOrange),
                          child: const Text('Clear',
                              style: TextStyle(fontWeight: FontWeight.w600))),
                    ]),
                  ),
                const Divider(height: 1, color: _kLine),
                Expanded(child: _body(snap, list)),
                _wkBottomBar(context, [
                  _Btn(
                      n == 0
                          ? 'Select exercises'
                          : 'Add $n ${n == 1 ? 'Exercise' : 'Exercises'}',
                      n == 0
                          ? null
                          : () => Navigator.pop(context, _sel.values.toList()),
                      kind: _BtnKind.orange,
                      height: 54,
                      radius: 27),
                ]),
              ]);
        },
      ),
    );
  }

  Widget _body(AsyncSnapshot<List<_CatEx>> snap, List<_CatEx> list) {
    if (snap.connectionState != ConnectionState.done) {
      return const Center(
          child: CircularProgressIndicator(color: _kOrange, strokeWidth: 2.5));
    }
    if (snap.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Couldn’t load the exercise library.',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: _kInk)),
            TextButton(
              onPressed: () => setState(() => _f = _Catalog.load()),
              style: TextButton.styleFrom(foregroundColor: _kOrange),
              child: const Text('Try again',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      );
    }
    if (list.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('No exercises match your search.',
              style: TextStyle(fontSize: 15.5, color: _kGray)),
        ),
      );
    }
    return ListView.builder(
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 0, 12, 16),
      itemCount: list.length,
      itemExtent: 82,
      itemBuilder: (_, i) => _row(list[i]),
    );
  }

  Widget _row(_CatEx e) {
    final on = _sel.containsKey(e.id);
    final added = widget.existing.contains(e.id);
    return Semantics(
      key: ValueKey(e.id),
      button: true,
      selected: on,
      label: '${e.name}. ${e.subtitle}${added ? '. Already in workout' : ''}',
      excludeSemantics: true,
      onTap: () => _toggle(e),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _toggle(e),
        child: Container(
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: _kLine))),
          child: Row(children: [
            _thumb(e.image, 72, 62),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w600,
                          color: _kInk)),
                  const SizedBox(height: 2),
                  Text(added ? 'Already in workout' : e.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, color: _kGray)),
                ],
              ),
            ),
            SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  child: Icon(
                      added
                          ? Icons.check
                          : (on ? Icons.check_circle : Icons.add),
                      key: ValueKey('${added}_$on'),
                      size: on ? 28 : 26,
                      color: added ? _kGray : (on ? _kOrange : _kInk)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Equipment filter: every option on the background with a check, several at once, Reset and Apply.
class _EquipFilter extends StatefulWidget {
  const _EquipFilter({required this.options, required this.initial});
  final List<String> options;
  final Set<String> initial;
  @override
  State<_EquipFilter> createState() => _EquipFilterState();
}

class _EquipFilterState extends State<_EquipFilter> {
  late final Set<String> _on = {...widget.initial};
  @override
  Widget build(BuildContext context) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(context, 'Filters'),
            const SizedBox(height: 6),
            const Text('Equipment',
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600, color: _kInk)),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final o in widget.options)
                  Semantics(
                    checked: _on.contains(o),
                    label: o,
                    excludeSemantics: true,
                    onTap: () => setState(
                        () => _on.contains(o) ? _on.remove(o) : _on.add(o)),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(
                            () => _on.contains(o) ? _on.remove(o) : _on.add(o));
                      },
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 54),
                        decoration: const BoxDecoration(
                            border: Border(bottom: BorderSide(color: _kLine))),
                        child: Row(children: [
                          Expanded(
                              child: Text(o,
                                  style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: _on.contains(o)
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: _kInk))),
                          if (_on.contains(o))
                            const Icon(Icons.check, size: 24, color: _kOrange),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 14),
            Row(children: [
              TextButton(
                  onPressed: _on.isEmpty ? null : () => setState(_on.clear),
                  style: TextButton.styleFrom(
                      foregroundColor: _kInk, minimumSize: const Size(88, 54)),
                  child: const Text('Reset',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600))),
              const SizedBox(width: 10),
              Expanded(
                  child: _Btn(
                      'Apply Filters', () => Navigator.pop(context, {..._on}),
                      kind: _BtnKind.orange, height: 54, radius: 27)),
            ]),
          ]);
}

// ---------------- Training carousel ----------------
/// Full-size workout cards, one per page, the next card peeking in. Every page has the height of the
/// tallest card, so the sections below never move while swiping.
class _WkCarousel extends StatefulWidget {
  const _WkCarousel(
      {super.key,
      required this.ids,
      required this.index,
      required this.card,
      required this.onChanged});
  final List<String> ids;
  final int index;
  final Widget Function(int) card;
  final ValueChanged<int> onChanged;
  @override
  State<_WkCarousel> createState() => _WkCarouselState();
}

class _WkCarouselState extends State<_WkCarousel> {
  static const _gap = 10.0, _peek = 10.0;
  PageController? _pc;
  double _vf = 0;
  int _shown = 0;

  @override
  void initState() {
    super.initState();
    _shown = widget.index;
  }

  @override
  void didUpdateWidget(_WkCarousel o) {
    super.didUpdateWidget(o);
    // A workout was added (or the list changed): bring the selected workout into view.
    if (widget.index != _shown) {
      final target = widget.index;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final pc = _pc;
        if (!mounted || pc == null || !pc.hasClients) return;
        if ((pc.page ?? -1).round() == target) return;
        pc.animateToPage(target,
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic);
      });
      _shown = target;
    }
  }

  @override
  void dispose() {
    _pc?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.ids.length;
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      final vf = (w + _gap) / (w + _gap + _peek);
      if (_pc == null || (vf - _vf).abs() > 0.0005) {
        final old = _pc;
        _pc = PageController(initialPage: widget.index, viewportFraction: vf);
        _vf = vf;
        if (old != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
        }
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Stack(clipBehavior: Clip.none, children: [
          for (int i = 0; i < n; i++)
            Visibility(
                visible: false,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: ExcludeSemantics(child: widget.card(i))),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: w + _gap + _peek,
            child: PageView.builder(
              controller: _pc,
              padEnds: false,
              itemCount: n,
              onPageChanged: (i) {
                HapticFeedback.selectionClick();
                _shown = i;
                widget.onChanged(i);
              },
              itemBuilder: (_, i) => Padding(
                key: ValueKey(widget.ids[i]),
                padding: const EdgeInsets.only(right: _gap),
                child: widget.card(i),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        Semantics(
          label: 'Workout ${widget.index + 1} of $n',
          excludeSemantics: true,
          child: n > 5
              ? Center(
                  child: Text('${widget.index + 1} of $n',
                      style: const TextStyle(fontSize: 14.5, color: _kGray)))
              : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (int i = 0; i < n; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                          color: i == widget.index
                              ? _kInk
                              : const Color(0xFFD5D5DA),
                          shape: BoxShape.circle),
                    ),
                ]),
        ),
      ]);
    });
  }
}

// ================= Notifications + My Coach (2026-12-10) =================
// Notifications read the existing `notifications` collection (written only by the backend functions:
// recipient_id, type, title, body, read, created_at, optional submission). Clients may change only `read`.
// My Coach reads the coach's own user document (display_name, photo_url, coachBio, gymName, whatYouCoach,
// gymImage, optional instagram) and the coach_clients/{coach}_{client} relationship.

const List<String> _kNotifTabs = [
  'All',
  'Coaching',
  'Workouts',
  'Nutrition',
  'Account'
];

/// Category tab for a notification type. Unknown types appear under All only.
String _notifCategory(String type) {
  switch (type) {
    case 'coach_note':
    case 'coach_message':
    case 'message':
    case 'video_feedback':
    case 'video_rerecord':
    case 'exercise_feedback':
    case 'progress_feedback':
    case 'check_in':
      return 'Coaching';
    case 'workout_added':
    case 'workout_updated':
    case 'program_assigned':
    case 'workout_reminder':
      return 'Workouts';
    case 'meal_comment':
    case 'nutrition_goal_updated':
    case 'goals_updated':
    case 'meal_reminder':
      return 'Nutrition';
    case 'coach_connected':
    case 'coach_disconnected':
    case 'account':
    case 'security':
      return 'Account';
  }
  return '';
}

IconData _notifIcon(String type) {
  switch (type) {
    case 'coach_note':
      return Icons.sticky_note_2_outlined;
    case 'coach_message':
    case 'message':
      return Icons.chat_bubble_outline;
    case 'video_feedback':
    case 'video_rerecord':
    case 'exercise_feedback':
      return Icons.videocam_outlined;
    case 'meal_comment':
    case 'nutrition_goal_updated':
    case 'goals_updated':
    case 'meal_reminder':
      return Icons.restaurant_outlined;
    case 'coach_connected':
    case 'coach_disconnected':
    case 'account':
    case 'security':
      return Icons.person_outline;
  }
  return _notifCategory(type) == 'Workouts'
      ? Icons.fitness_center
      : Icons.notifications_none;
}

/// Today / Yesterday / Earlier, by the phone's local date.
String _notifGroup(DateTime t, DateTime now) {
  final d = DateTime(t.year, t.month, t.day);
  final today = DateTime(now.year, now.month, now.day);
  if (d == today) return 'Today';
  if (d == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return 'Earlier';
}

String _notifTime(DateTime t, DateTime now) {
  final g = _notifGroup(t, now);
  if (g == 'Earlier') {
    const mo = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${mo[t.month - 1]} ${t.day}${t.year != now.year ? ', ${t.year}' : ''}';
  }
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}

class _NotificationsScreen extends StatefulWidget {
  const _NotificationsScreen(
      {required this.uid, required this.onOpen, this.load});
  final String uid;

  /// Opens a notification's destination. Returns false when the content is gone.
  final Future<bool> Function(Map<String, dynamic> n) onOpen;

  /// Test hook: one page of rows (after = the last row of the previous page).
  final Future<List<Map<String, dynamic>>> Function(
      Map<String, dynamic>? after)? load;
  @override
  State<_NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<_NotificationsScreen> {
  static const _page = 30;
  final List<Map<String, dynamic>> _rows = [];
  int _tab = 0;
  bool _loading = true;
  bool _more = false;
  bool _fetchingMore = false;
  bool _error = false;
  bool _ordered = true;
  final _sc = ScrollController();

  @override
  void initState() {
    super.initState();
    _sc.addListener(() {
      if (_more &&
          !_fetchingMore &&
          _sc.position.pixels > _sc.position.maxScrollExtent - 400) {
        _fetch(more: true);
      }
    });
    _fetch();
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _query(Map<String, dynamic>? after) async {
    final col = FirebaseFirestore.instance
        .collection('notifications')
        .where('recipient_id', isEqualTo: widget.uid);
    List<Map<String, dynamic>> rows(QuerySnapshot<Map<String, dynamic>> q) => q
        .docs
        .map((d) =>
            <String, dynamic>{...d.data(), '__ref': d.reference, '__snap': d})
        .toList();
    if (_ordered) {
      try {
        var q = col.orderBy('created_at', descending: true).limit(_page);
        final s = after?['__snap'];
        if (s is DocumentSnapshot) q = q.startAfterDocument(s);
        return rows(await q.get());
      } on FirebaseException catch (e) {
        if (e.code != 'failed-precondition') rethrow;
        _ordered = false; // index not deployed yet: newest 200, sorted here
      }
    }
    if (after != null) return [];
    final r = rows(await col.limit(200).get());
    r.sort((a, b) =>
        _wkMillis(b['created_at']).compareTo(_wkMillis(a['created_at'])));
    return r;
  }

  Future<void> _fetch({bool more = false}) async {
    if (more) {
      _fetchingMore = true;
    } else {
      setState(() {
        _loading = true;
        _error = false;
      });
    }
    try {
      final after = more && _rows.isNotEmpty ? _rows.last : null;
      final r = await (widget.load?.call(after) ?? _query(after));
      if (!mounted) return;
      setState(() {
        if (!more) _rows.clear();
        _rows.addAll(r);
        _more = _ordered && r.length == _page;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (!more) _error = true;
      });
    }
    _fetchingMore = false;
  }

  bool get _anyUnread => _rows.any((n) => n['read'] != true);

  Future<void> _markRead(Map<String, dynamic> n) async {
    if (n['read'] == true) return;
    setState(() => n['read'] = true);
    final r = n['__ref'];
    if (r is DocumentReference) {
      _queued(r.update({'read': true})).catchError((_) => false);
    }
  }

  Future<void> _markAll() async {
    final unread = _rows.where((n) => n['read'] != true).toList();
    if (unread.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      for (final n in unread) {
        n['read'] = true;
      }
    });
    try {
      // Older unread ones that are not loaded yet too.
      final refs = <DocumentReference>{
        for (final n in unread)
          if (n['__ref'] is DocumentReference) n['__ref'] as DocumentReference
      };
      if (widget.load == null) {
        final q = await FirebaseFirestore.instance
            .collection('notifications')
            .where('recipient_id', isEqualTo: widget.uid)
            .where('read', isEqualTo: false)
            .limit(400)
            .get();
        refs.addAll(q.docs.map((d) => d.reference));
      }
      final b = FirebaseFirestore.instance.batch();
      for (final r in refs) {
        b.update(r, {'read': true});
      }
      if (refs.isNotEmpty) await _queued(b.commit());
    } catch (_) {
      if (mounted) {
        _envBanner(context, 'error', 'Couldn’t mark everything as read',
            message: 'Check your connection and try again.');
      }
    }
  }

  Future<void> _tap(Map<String, dynamic> n) async {
    HapticFeedback.selectionClick();
    await _markRead(n);
    final ok = await widget.onOpen(n);
    if (!ok && mounted) {
      _envBanner(context, 'info', 'This is no longer available');
    }
  }

  Widget _row(Map<String, dynamic> n, bool divider, DateTime now) {
    final type = (n['type'] ?? '').toString();
    final unread = n['read'] != true;
    final title = (n['title'] ?? '').toString().trim();
    final body = (n['body'] ?? '').toString().trim();
    final t = _wkDate(n['created_at']);
    final time = t == null ? '' : _notifTime(t, now);
    return Semantics(
      button: true,
      label:
          '${unread ? 'Unread. ' : ''}$title. $body${time.isEmpty ? '' : '. $time'}',
      excludeSemantics: true,
      onTap: () => _tap(n),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _tap(n),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
              border: divider
                  ? const Border(bottom: BorderSide(color: _kLine))
                  : null),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(_notifIcon(type), size: 26, color: _kInk),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title.isEmpty ? 'Notification' : title,
                        style: TextStyle(
                            fontSize: 16.5,
                            height: 1.3,
                            fontWeight:
                                unread ? FontWeight.w700 : FontWeight.w500,
                            color: _kInk)),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(body,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15, height: 1.35, color: _kGray)),
                    ],
                  ]),
            ),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(time, style: const TextStyle(fontSize: 13.5, color: _kGray)),
              const SizedBox(height: 8),
              Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                      color: unread ? _kOrange : Colors.transparent,
                      shape: BoxShape.circle)),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _message(String title, String body,
          {bool bell = false, bool retry = false}) =>
      Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 80),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (bell) ...[
              const Icon(Icons.notifications_none, size: 40, color: _kInk),
              const SizedBox(height: 14),
            ],
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w600, color: _kInk)),
            const SizedBox(height: 6),
            Text(body,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 15.5, height: 1.4, color: _kGray)),
            if (retry)
              TextButton(
                  onPressed: _fetch,
                  style: TextButton.styleFrom(
                      foregroundColor: _kOrange,
                      minimumSize: const Size(44, 48)),
                  child: const Text('Try again',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600))),
          ]),
        ),
      );

  Widget _body() {
    if (_loading) {
      return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (int i = 0; i < 6; i++)
              _Pulse(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(width: 26, height: 26, color: _kSubtle),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                    height: 15, width: 200, color: _kSubtle),
                                const SizedBox(height: 8),
                                Container(
                                    height: 13, width: 150, color: _kSubtle),
                              ]),
                        ),
                      ]),
                ),
              ),
          ]);
    }
    if (_error) {
      return _message(
          'Couldn’t load notifications', 'Check your connection and try again.',
          retry: true);
    }
    if (_rows.isEmpty) {
      return _message('You’re all caught up',
          'Updates from your coach about workouts, nutrition and feedback appear here.',
          bell: true);
    }
    final cat = _kNotifTabs[_tab];
    final shown = _tab == 0
        ? _rows
        : _rows
            .where((n) => _notifCategory((n['type'] ?? '').toString()) == cat)
            .toList();
    if (shown.isEmpty) {
      return _message(
          'No ${cat.toLowerCase()} notifications',
          cat == 'Coaching'
              ? 'Notes and feedback from your coach appear here.'
              : cat == 'Workouts'
                  ? 'New and updated workouts appear here.'
                  : cat == 'Nutrition'
                      ? 'Meal feedback and goal changes appear here.'
                      : 'Changes to your account and coach connection appear here.');
    }
    final now = DateTime.now();
    final items = <Widget>[];
    String? group;
    for (int i = 0; i < shown.length; i++) {
      final t = _wkDate(shown[i]['created_at']) ?? now;
      final g = _notifGroup(t, now);
      if (g != group) {
        group = g;
        items.add(Padding(
          padding: EdgeInsets.only(top: items.isEmpty ? 6 : 22, bottom: 2),
          child: Semantics(
              header: true,
              child: Text(g,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _kGray))),
        ));
      }
      final next = i + 1 < shown.length
          ? _notifGroup(_wkDate(shown[i + 1]['created_at']) ?? now, now)
          : null;
      items.add(_row(shown[i], next == g, now));
    }
    if (_more) {
      items.add(const Padding(
          padding: EdgeInsets.all(20),
          child: Center(
              child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: _kOrange, strokeWidth: 2)))));
    }
    return RefreshIndicator(
      color: _kOrange,
      onRefresh: _fetch,
      child: ListView(
          controller: _sc,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: items),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          bottom: false,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 8, 0),
              child: Row(children: [
                IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back, size: 26, color: _kInk),
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 44)),
                const SizedBox(width: 4),
                Expanded(
                    child: Semantics(
                        header: true,
                        child: Text('Notifications', style: _serif(30)))),
                if (_anyUnread)
                  IconButton(
                      onPressed: _markAll,
                      tooltip: 'Mark all as read',
                      icon: const Icon(Icons.done_all, size: 26, color: _kInk),
                      constraints:
                          const BoxConstraints(minWidth: 44, minHeight: 44)),
              ]),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 44,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  for (int i = 0; i < _kNotifTabs.length; i++)
                    Semantics(
                      button: true,
                      selected: i == _tab,
                      label: _kNotifTabs[i],
                      excludeSemantics: true,
                      onTap: () => setState(() => _tab = i),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _tab = i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: IntrinsicWidth(
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 180),
                                    style: TextStyle(
                                        fontFamily: 'Geist',
                                        fontSize: 17,
                                        fontWeight: i == _tab
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: i == _tab ? _kInk : _kGray),
                                    child: Text(_kNotifTabs[i],
                                        textAlign: TextAlign.center),
                                  ),
                                  const SizedBox(height: 7),
                                  AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      height: 4,
                                      decoration: BoxDecoration(
                                          color: i == _tab
                                              ? _kInk
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(2))),
                                ]),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
            const Divider(height: 1, color: _kLine),
            Expanded(child: _body()),
          ]),
        ),
      );
}

/// My Coach: the coach's own profile (photo, banner, bio) and the relationship with this client.
class _MyCoachScreen extends StatefulWidget {
  const _MyCoachScreen(
      {required this.coach,
      required this.since,
      required this.onMessage,
      required this.onConnect,
      required this.share,
      required this.onShare});
  final Map<String, dynamic>? coach; // null = no coach connected
  final DateTime? since;
  final VoidCallback? onMessage;
  final VoidCallback onConnect;
  final bool? Function() share;
  final Future<bool> Function(bool) onShare;
  @override
  State<_MyCoachScreen> createState() => _MyCoachScreenState();
}

class _MyCoachScreenState extends State<_MyCoachScreen> {
  bool _bioOpen = false;

  String _str(String k) => (widget.coach?[k] ?? '').toString().trim();

  /// A usable Instagram profile URL from a handle or link the coach entered, or ''.
  String get _instagram {
    var v = _str('instagram');
    if (v.isEmpty) v = _str('instagram_url');
    if (v.isEmpty) v = _str('instagramHandle');
    if (v.isEmpty) return '';
    final m = RegExp(
            r'^(?:https?://)?(?:www\.)?instagram\.com/([A-Za-z0-9._]{1,30})/?')
        .firstMatch(v);
    final h = m?.group(1) ?? v.replaceFirst('@', '');
    if (!RegExp(r'^[A-Za-z0-9._]{1,30}$').hasMatch(h)) return '';
    return 'https://www.instagram.com/$h/';
  }

  Future<void> _openInstagram() async {
    final u = _instagram;
    if (u.isEmpty) return;
    try {
      final ok =
          await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
      if (!ok) await launchUrl(Uri.parse(u), mode: LaunchMode.inAppBrowserView);
    } catch (_) {
      if (mounted) _envBanner(context, 'error', 'Couldn’t open Instagram');
    }
  }

  Future<void> _menu() async {
    await _showEnvSheet<void>(
      context,
      (c) => StatefulBuilder(
        builder: (c, set) {
          final s = widget.share();
          return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _sheetHead(c, 'Sharing with your coach'),
                const SizedBox(height: 4),
                Row(children: [
                  const Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Share progress photos',
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: _kInk)),
                          SizedBox(height: 2),
                          Text('Your coach can see your progress photos.',
                              style: TextStyle(fontSize: 14.5, color: _kGray)),
                        ]),
                  ),
                  Switch.adaptive(
                      value: s == true,
                      activeColor: _kOrange,
                      onChanged: s == null
                          ? null
                          : (v) async {
                              await widget.onShare(v);
                              set(() {});
                            }),
                ]),
                const SizedBox(height: 14),
                const Text(
                    'Meals, workouts and measurements you log are part of your coaching. To end the coaching relationship, ask your coach to remove you from their team.',
                    style:
                        TextStyle(fontSize: 14.5, height: 1.4, color: _kGray)),
                const SizedBox(height: 8),
              ]);
        },
      ),
      maxHeight: 0.6,
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final c = widget.coach;
    if (c == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _wkBackRow(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                        header: true,
                        child: Text('My Coach', style: _serif(30))),
                    const SizedBox(height: 10),
                    const Text('You’re not connected with a coach yet.',
                        style: TextStyle(
                            fontSize: 16, height: 1.4, color: _kGray)),
                    const SizedBox(height: 18),
                    _SettingsRow(
                        Icons.person_add_alt_1_outlined,
                        'Connect with a coach',
                        'Use the invite code your coach sends you.',
                        widget.onConnect,
                        divider: false),
                  ]),
            ),
          ]),
        ),
      );
    }
    final name = _str('display_name');
    final photo = _str('photo_url');
    final banner =
        _str('gymImage').isNotEmpty ? _str('gymImage') : _str('gymPhoto');
    final hasBanner = banner.startsWith('http');
    final bio = _str('coachBio').isNotEmpty ? _str('coachBio') : _str('bio');
    final what = _str('whatYouCoach');
    final gym = _str('gymName');
    final bannerH = hasBanner ? 220.0 + mq.padding.top : 110.0 + mq.padding.top;
    const avatar = 104.0;
    final since = widget.since;
    String together() {
      if (since == null) return '';
      final now = DateTime.now();
      var months = (now.year - since.year) * 12 + now.month - since.month;
      if (now.day < since.day) months--;
      if (months >= 12) {
        final y = months ~/ 12;
        return '$y ${y == 1 ? 'year' : 'years'} together';
      }
      if (months >= 1)
        return '$months ${months == 1 ? 'month' : 'months'} together';
      final d = now.difference(since).inDays;
      if (d >= 7) return '${d ~/ 7} ${d ~/ 7 == 1 ? 'week' : 'weeks'} together';
      return d <= 0
          ? 'Started today'
          : '$d ${d == 1 ? 'day' : 'days'} together';
    }

    final rows = <Widget>[
      if (_instagram.isNotEmpty)
        _SettingsRow(
            Icons.camera_alt_outlined, 'View on Instagram', '', _openInstagram),
      if (widget.onMessage != null)
        _SettingsRow(
            Icons.chat_bubble_outline, 'Send a message', '', widget.onMessage!),
    ];
    final fg = hasBanner ? Colors.white : _kInk;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: hasBanner ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Stack(clipBehavior: Clip.none, children: [
              SizedBox(
                height: bannerH,
                width: double.infinity,
                child: hasBanner
                    ? Stack(fit: StackFit.expand, children: [
                        Image.network(banner,
                            fit: BoxFit.cover,
                            cacheWidth:
                                (mq.size.width * mq.devicePixelRatio).round(),
                            frameBuilder: (_, child, frame, sync) => sync
                                ? child
                                : AnimatedOpacity(
                                    opacity: frame == null ? 0 : 1,
                                    duration: const Duration(milliseconds: 220),
                                    child: child),
                            errorBuilder: (_, __, ___) =>
                                const ColoredBox(color: Color(0xFF161618))),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.center,
                                colors: [Color(0x8C000000), Color(0x00000000)]),
                          ),
                        ),
                      ])
                    : const ColoredBox(color: _kSubtle),
              ),
              Positioned(
                top: mq.padding.top + 2,
                left: 6,
                right: 8,
                child: Row(children: [
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      tooltip: 'Back',
                      icon: Icon(Icons.arrow_back, size: 26, color: fg),
                      constraints:
                          const BoxConstraints(minWidth: 44, minHeight: 44)),
                  const SizedBox(width: 4),
                  Expanded(
                      child: Semantics(
                          header: true,
                          child: Text('My Coach',
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: fg)))),
                  IconButton(
                      onPressed: _menu,
                      tooltip: 'Coaching options',
                      icon: Icon(Icons.more_horiz, size: 26, color: fg),
                      constraints:
                          const BoxConstraints(minWidth: 44, minHeight: 44)),
                ]),
              ),
              Positioned(
                top: bannerH - avatar / 2,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: _ProfileAvatar(
                        url: photo, name: name, size: avatar - 8),
                  ),
                ),
              ),
            ]),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
                24, avatar / 2 + 14, 24, mq.padding.bottom + 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text(name.isEmpty ? 'Your coach' : name,
                    textAlign: TextAlign.center, style: _serif(30)),
                const SizedBox(height: 4),
                Text(
                    [
                      'Your coach',
                      if (what.isNotEmpty) what,
                      if (gym.isNotEmpty) gym,
                    ].join(' $_kDot '),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15.5, color: _kGray)),
                if (bio.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(bio,
                      textAlign: TextAlign.center,
                      maxLines: _bioOpen ? null : 5,
                      overflow: _bioOpen ? null : TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, height: 1.5, color: _kInk)),
                  if (!_bioOpen && bio.length > 260)
                    Center(
                      child: TextButton(
                          onPressed: () => setState(() => _bioOpen = true),
                          style:
                              TextButton.styleFrom(foregroundColor: _kOrange),
                          child: const Text('Read more',
                              style: TextStyle(fontWeight: FontWeight.w600))),
                    ),
                ],
                if (since != null) ...[
                  const SizedBox(height: 22),
                  const Divider(height: 1, color: _kLine),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Semantics(
                      label:
                          'With you since ${_stampLong(since)}. ${together()}',
                      excludeSemantics: true,
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.calendar_today_outlined,
                                size: 24, color: _kInk),
                            const SizedBox(width: 12),
                            Flexible(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  const Text('With you since',
                                      style: TextStyle(
                                          fontSize: 14, color: _kGray)),
                                  Text(_dayLabelLong(since),
                                      style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w600,
                                          color: _kInk)),
                                  if (together().isNotEmpty)
                                    Text(together(),
                                        style: const TextStyle(
                                            fontSize: 14, color: _kGray)),
                                ])),
                          ]),
                    ),
                  ),
                  const Divider(height: 1, color: _kLine),
                ],
                if (rows.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ...rows,
                ],
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

String _dayLabelLong(DateTime d) {
  const mo = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  return '${mo[d.month - 1]} ${d.day}, ${d.year}';
}

// ================= Nutrition: food catalog (2026-12-10) =================
// The USDA list the coach web app and the meal scanner already use (8,114 foods: SR Legacy + Foundation, per 100 g,
// with household portions). Fetched once, kept on the device (app documents folder on iOS/Android), searched in memory,
// so manual logging works offline. Display names are simplified; the USDA description and id are kept for the log.

const String _kFoodsUrl = '$_kWebBase/food-library/foods.json';
const String _kFoodPhotoBase = '$_kWebBase/food-library/photos';

/// One food. Nutrients are per 100 g (null = not reported, never treated as zero).
class _Food {
  _Food({
    required this.id,
    required this.source,
    required this.name,
    required this.display,
    required this.prep,
    required this.category,
    required this.per100g,
    required this.portions,
    this.basisLabel = '',
  });

  /// usda-<fdcId> for USDA foods, custom-<docId> for the client's own foods.
  final String id;

  /// usda | custom
  final String source;

  /// The original description (USDA) or the name the client typed.
  final String name;
  final String display;
  final String prep;
  final String category;
  final Map<String, double?> per100g;

  /// Household measures with their gram weight for THIS food ("1 cup" = 158 g of cooked rice).
  final List<(String, double)> portions;

  /// Custom foods: the serving the client typed ("1 muffin").
  final String basisLabel;

  String? get fdcId => id.startsWith('usda-') ? id.substring(5) : null;
  double? n(String k) => per100g[k];
  double get kcal100 => per100g['kcal'] ?? 0;
  String get photoGroup => _foodPhotoGroup(name, category);
  String get imageUrl => '$_kFoodPhotoBase/$photoGroup.jpg';

  /// The serving shown in lists: the first household measure, else 100 g.
  (String, double) get defaultServing {
    // Meat and fish are weighed: USDA's household measures for them ("1 unit, yield from 1 lb") aren't useful.
    if (const {
      'Poultry Products',
      'Beef Products',
      'Pork Products',
      'Lamb, Veal, and Game Products',
      'Finfish and Shellfish Products'
    }.contains(category)) return ('100 g', 100);
    const pref = [
      'medium',
      'large',
      'fruit',
      'breast',
      'fillet',
      'piece',
      'slice',
      'container',
      'serving',
      'cup',
      'oz',
      'tbsp',
      'tablespoon'
    ];
    (String, double)? best;
    var bestRank = 999;
    for (final p in portions) {
      final l = p.$1.toLowerCase();
      if (p.$2 <= 0 ||
          p.$2 > 600 ||
          l.contains('package') ||
          l.contains('racc') ||
          l.contains('nlea')) continue;
      var r = pref.indexWhere((w) => RegExp('\\b$w').hasMatch(l));
      if (r < 0) r = 50;
      if (!l.startsWith('1 ')) r += 20;
      if (r < bestRank) {
        bestRank = r;
        best = p;
      }
    }
    return best ?? ('100 g', 100);
  }

  factory _Food.fromCatalog(Map m) {
    final name = '${m['name'] ?? ''}';
    final per = <String, double?>{};
    final p = m['per100g'];
    if (p is Map) {
      for (final e in p.entries) {
        final v = e.value;
        per['${e.key}'] = v is num ? v.toDouble() : null;
      }
    }
    final portions = <(String, double)>[];
    if (m['portions'] is List) {
      for (final x in (m['portions'] as List).whereType<Map>()) {
        final g = x['grams'];
        final l = '${x['label'] ?? ''}'.trim();
        if (g is num && g > 0 && l.isNotEmpty) portions.add((l, g.toDouble()));
      }
    }
    final (d, prep) = _simplifyFoodName(name);
    return _Food(
        id: '${m['id']}',
        source: 'usda',
        name: name,
        display: d,
        prep: prep,
        category: '${m['category'] ?? ''}',
        per100g: per,
        portions: portions);
  }

  /// A food stored on a favorite / saved meal / custom food, so it works without the catalog.
  Map<String, dynamic> toSnap() => {
        'food_id': id,
        'source': source,
        'name': name,
        'display': display,
        'prep': prep,
        'category': category,
        'per100g': {
          for (final e in per100g.entries)
            if (e.value != null) e.key: e.value
        },
        'portions': [
          for (final p in portions) {'label': p.$1, 'grams': p.$2}
        ],
        if (basisLabel.isNotEmpty) 'basis_label': basisLabel,
      };

  factory _Food.fromSnap(Map m) {
    final f = _Food.fromCatalog({...m, 'id': m['food_id'] ?? m['id']});
    final src = '${m['source'] ?? 'usda'}';
    return _Food(
        id: f.id,
        source: src == 'custom' ? 'custom' : 'usda',
        name: f.name,
        display: '${m['display'] ?? ''}'.trim().isEmpty
            ? f.display
            : '${m['display']}',
        prep: '${m['prep'] ?? f.prep}',
        category: f.category,
        per100g: f.per100g,
        portions: f.portions,
        basisLabel: '${m['basis_label'] ?? ''}');
  }
}

/// Nutrients for an amount, from the per-100 g basis (never from rounded values).
class _Amt {
  const _Amt(this.kcal, this.protein, this.carbs, this.fat);
  final double? kcal, protein, carbs, fat;
  static _Amt of(_Food f, double grams) {
    double? x(String k) {
      final v = f.n(k);
      return v == null ? null : v * grams / 100;
    }

    return _Amt(x('kcal'), x('protein'), x('carbs'), x('fat'));
  }
}

String _fmtN(double? v, {int dp = 1}) {
  if (v == null) return '—';
  if (dp == 0 || v >= 100) return v.round().toString();
  final s = v.toStringAsFixed(dp);
  return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}

// ---- display names ----
const _kPrepWords = {
  'raw',
  'cooked',
  'roasted',
  'boiled',
  'baked',
  'broiled',
  'grilled',
  'fried',
  'pan-fried',
  'steamed',
  'scrambled',
  'poached',
  'stewed',
  'braised',
  'microwaved',
  'canned',
  'dried',
  'frozen',
  'fresh',
  'smoked',
  'toasted',
  'drained',
  'unprepared',
  'prepared',
  'dry',
  'hard-boiled',
  'sauteed',
  'mashed',
};
const _kFrontWords = {
  'white',
  'brown',
  'whole',
  'ground',
  'wild',
  'sweet',
  'red',
  'green',
  'black',
  'yellow',
  'skim',
  'lowfat',
  'nonfat',
  'reduced',
  'plain',
  'greek',
  'instant',
  'rolled',
  'sliced',
  'shredded',
  'whole-wheat',
};
const _kParts = {
  'breast',
  'thigh',
  'wing',
  'drumstick',
  'leg',
  'back',
  'tenderloin',
  'loin',
  'ribeye',
  'sirloin',
  'brisket',
  'chuck',
  'flank',
  'shoulder',
  'chop',
  'ribs',
  'fillet',
  'yolk',
  'white',
  'whole',
};

const _kNoise = {
  'meat only',
  'regular',
  'enriched',
  'unenriched',
  'all commercial varieties',
  'unspecified fat content',
  'with added vitamin d',
  'without salt',
  'with salt',
  'separable lean only',
  'separable lean and fat',
  'all grades',
  'select',
  'choice',
  'broilers or fryers',
  'not fortified',
  'without added vitamin a and vitamin d',
  'commercially prepared',
  'ns as to form',
  'year round average',
  'trimmed to 0" fat',
  "trimmed to 1/8\" fat",
};

/// "Chicken, broilers or fryers, breast, meat only, cooked, roasted" -> ("Chicken breast", "Cooked, roasted").
/// The second line keeps the qualifiers that tell similar foods apart ("Glutinous, cooked", "Canned, drained").
(String, String) _simplifyFoodName(String raw) {
  final segs = _foodSegs(raw);
  if (segs.isEmpty) return (raw, '');
  var base = segs.first;
  final rest = <String>[];
  String? front, part;
  for (final s in segs.skip(1)) {
    final l = s.toLowerCase();
    final words = l.split(RegExp(r'\s+'));
    if (_kNoise.contains(l)) continue;
    if (front == null && words.length == 1 && _kFrontWords.contains(l)) {
      front = l;
    } else if (part == null &&
        words.length <= 2 &&
        _kParts.contains(words.last) &&
        !words.every(_kPrepWords.contains)) {
      part = l;
    } else {
      rest.add(
          s == s.toUpperCase() && s.length > 3 ? _cap(s.toLowerCase()) : s);
    }
  }
  if (base == base.toUpperCase() && base.length > 3)
    base = _cap(base.toLowerCase());
  var d = base;
  if (front != null && !base.toLowerCase().contains(front))
    d = '${_cap(front)} ${base.toLowerCase()}';
  if (part != null && !d.toLowerCase().contains(part)) d = '$d $part';
  if (d.length > 42) d = d.substring(0, 42).trimRight();
  final desc = rest.take(3).join(', ').toLowerCase();
  return (d, _cap(desc.length > 60 ? desc.substring(0, 60).trimRight() : desc));
}

// ---- food photos (same rules as the web app's src/lib/food-catalog/icons.ts) ----
final List<(RegExp, String)> _kPhotoKw = [
  (RegExp(r'\b(protein (powder|shake)|whey|casein)\b'), 'protein-shake'),
  (RegExp(r'\b(pizza)(?:e?s)?\b'), 'pizza'),
  (RegExp(r'\b(hamburger|cheeseburger|burger)(?:e?s)?\b'), 'burger'),
  (RegExp(r'\b(french fries|fries)(?:e?s)?\b'), 'fries'),
  (RegExp(r'\b(hot ?dog|frankfurter)(?:e?s)?\b'), 'hot-dog'),
  (RegExp(r'\b(sandwich|sub)(?:e?s)?\b'), 'sandwich'),
  (RegExp(r'\b(taco)(?:e?s)?\b'), 'taco'),
  (RegExp(r'\b(burrito|wrap)(?:e?s)?\b'), 'burrito'),
  (RegExp(r'\b(sushi)(?:e?s)?\b'), 'sushi'),
  (RegExp(r'\b(soup|stew|chili|broth)(?:e?s)?\b'), 'soup'),
  (RegExp(r'\b(olive)(?:e?s)?\b'), 'olive'),
  (RegExp(r'\b(oil)(?:e?s)?\b'), 'oil'),
  (RegExp(r'\b(salad)(?:e?s)?\b'), 'salad'),
  (RegExp(r'\b(sweet potato|yam)(?:e?s)?\b'), 'sweet-potato'),
  (RegExp(r'\b(potato|potatoes)(?:e?s)?\b'), 'potato'),
  (RegExp(r'\b(chicken|turkey|poultry|duck|hen)(?:e?s)?\b'), 'chicken'),
  (RegExp(r'\b(bacon)(?:e?s)?\b'), 'bacon'),
  (RegExp(r'\b(sausage|salami|pepperoni|bologna)(?:e?s)?\b'), 'sausage'),
  (RegExp(r'\b(ham|pork|lamb|veal|venison)(?:e?s)?\b'), 'pork'),
  (RegExp(r'\b(beef|steak|veal|bison|ground meat)(?:e?s)?\b'), 'beef'),
  (RegExp(r'\b(shrimp|prawn|lobster)(?:e?s)?\b'), 'shrimp'),
  (RegExp(r'\b(crab)(?:e?s)?\b'), 'crab'),
  (RegExp(r'\b(oyster|clam|mussel|scallop)(?:e?s)?\b'), 'shellfish'),
  (
    RegExp(
        r'\b(salmon|tuna|cod|tilapia|fish|trout|halibut|sardine|anchov(?:y|ie)|mackerel|haddock|pollock)(?:e?s)?\b'),
    'fish'
  ),
  (RegExp(r'\b(egg|eggs)(?:e?s)?\b'), 'egg'),
  (
    RegExp(r'\b(cheese|cheddar|mozzarella|parmesan|cottage)(?:e?s)?\b'),
    'cheese'
  ),
  (RegExp(r'\b(butter|margarine)(?:e?s)?\b'), 'butter'),
  (RegExp(r'\b(yogurt|yoghurt)(?:e?s)?\b'), 'yogurt'),
  (RegExp(r'\b(ice cream|frozen yogurt)(?:e?s)?\b'), 'ice-cream'),
  (RegExp(r'\b(milk|cream|kefir)(?:e?s)?\b'), 'milk'),
  (
    RegExp(r'\b(oat|oats|oatmeal|granola|muesli|cereal|porridge)(?:e?s)?\b'),
    'oats'
  ),
  (RegExp(r'\b(pancake|waffle)(?:e?s)?\b'), 'pancake'),
  (RegExp(r'\b(bagel)(?:e?s)?\b'), 'bagel'),
  (RegExp(r'\b(croissant|pastry|danish)(?:e?s)?\b'), 'pastry'),
  (RegExp(r'\b(bread|toast|bun|roll|tortilla|pita)(?:e?s)?\b'), 'bread'),
  (RegExp(r'\b(rice)(?:e?s)?\b'), 'rice'),
  (RegExp(r'\b(pasta|spaghetti|noodle|macaroni|lasagna)(?:e?s)?\b'), 'pasta'),
  (RegExp(r'\b(corn)(?:e?s)?\b'), 'corn'),
  (RegExp(r'\b(carrot)(?:e?s)?\b'), 'carrot'),
  (RegExp(r'\b(broccoli|cauliflower)(?:e?s)?\b'), 'broccoli'),
  (
    RegExp(
        r'\b(lettuce|spinach|kale|cabbage|chard|arugula|greens|collard)(?:e?s)?\b'),
    'greens'
  ),
  (RegExp(r'\b(tomato)(?:e?s)?\b'), 'tomato'),
  (RegExp(r'\b(cucumber|pickle|zucchini)(?:e?s)?\b'), 'cucumber'),
  (RegExp(r'\b(pepper|peppers|capsicum)(?:e?s)?\b'), 'pepper'),
  (RegExp(r'\b(onion|leek|shallot)(?:e?s)?\b'), 'onion'),
  (RegExp(r'\b(garlic)(?:e?s)?\b'), 'garlic'),
  (RegExp(r'\b(mushroom)(?:e?s)?\b'), 'mushroom'),
  (RegExp(r'\b(avocado|guacamole)(?:e?s)?\b'), 'avocado'),
  (RegExp(r'\b(eggplant)(?:e?s)?\b'), 'eggplant'),
  (RegExp(r'\b(peanut)(?:e?s)?\b'), 'peanut'),
  (
    RegExp(
        r'\b(almond|walnut|cashew|pecan|pistachio|hazelnut|nut|nuts|seed|seeds)(?:e?s)?\b'),
    'nuts'
  ),
  (
    RegExp(
        r'\b(bean|beans|lentil|chickpea|hummus|soy|tofu|edamame|pea|peas)(?:e?s)?\b'),
    'beans'
  ),
  (RegExp(r'\b(coconut)(?:e?s)?\b'), 'coconut'),
  (RegExp(r'\b(apple)(?:e?s)?\b'), 'apple'),
  (RegExp(r'\b(banana)(?:e?s)?\b'), 'banana'),
  (RegExp(r'\b(orange|tangerine|clementine)(?:e?s)?\b'), 'orange'),
  (RegExp(r'\b(lemon|lime)(?:e?s)?\b'), 'lemon'),
  (RegExp(r'\b(grape|grapes|raisin)(?:e?s)?\b'), 'grape'),
  (RegExp(r'\b(strawberr)'), 'strawberry'),
  (RegExp(r'\b(blueberr|blackberr|raspberr|cranberr|berries)'), 'berries'),
  (RegExp(r'\b(cherr)'), 'cherry'),
  (RegExp(r'\b(peach|apricot|nectarine)(?:e?s)?\b'), 'peach'),
  (RegExp(r'\b(pear)(?:e?s)?\b'), 'pear'),
  (RegExp(r'\b(pineapple)(?:e?s)?\b'), 'pineapple'),
  (RegExp(r'\b(mango)(?:e?s)?\b'), 'mango'),
  (RegExp(r'\b(watermelon|melon|cantaloupe)(?:e?s)?\b'), 'melon'),
  (RegExp(r'\b(kiwi)(?:e?s)?\b'), 'kiwi'),
  (RegExp(r'\b(honey|syrup)(?:e?s)?\b'), 'honey'),
  (RegExp(r'\b(chocolate|cocoa)(?:e?s)?\b'), 'chocolate'),
  (RegExp(r'\b(candy|candies|gum)(?:e?s)?\b'), 'candy'),
  (RegExp(r'\b(cookie|biscuit|cracker)(?:e?s)?\b'), 'cookie'),
  (RegExp(r'\b(?<!rice )(cake|cupcake|brownie|muffin)(?:e?s)?\b'), 'cake'),
  (RegExp(r'\b(doughnut|donut)(?:e?s)?\b'), 'donut'),
  (RegExp(r'\b(coffee|espresso)(?:e?s)?\b'), 'coffee'),
  (RegExp(r'\b(tea)(?:e?s)?\b'), 'tea'),
  (RegExp(r'\b(juice)(?:e?s)?\b'), 'juice'),
  (RegExp(r'\b(beer)(?:e?s)?\b'), 'beer'),
  (RegExp(r'\b(wine)(?:e?s)?\b'), 'wine'),
  (RegExp(r'\b(water)(?:e?s)?\b'), 'water'),
  (RegExp(r'\b(soda|cola|beverage|drink)(?:e?s)?\b'), 'soda'),
];
const Map<String, String> _kPhotoCat = {
  'Poultry Products': 'chicken',
  'Beef Products': 'beef',
  'Pork Products': 'pork',
  'Lamb, Veal, and Game Products': 'lamb',
  'Sausages and Luncheon Meats': 'deli-meat',
  'Finfish and Shellfish Products': 'fish',
  'Dairy and Egg Products': 'milk',
  'Fruits and Fruit Juices': 'fruit',
  'Vegetables and Vegetable Products': 'vegetables',
  'Legumes and Legume Products': 'beans',
  'Nut and Seed Products': 'nuts',
  'Cereal Grains and Pasta': 'grains',
  'Baked Products': 'bread',
  'Breakfast Cereals': 'cereal',
  'Beverages': 'soda',
  'Fats and Oils': 'oil',
  'Soups, Sauces, and Gravies': 'soup',
  'Sweets': 'candy',
  'Snacks': 'snacks',
  'Spices and Herbs': 'spices',
  'Fast Foods': 'burger',
  'Restaurant Foods': 'meal',
  'Meals, Entrees, and Side Dishes': 'meal',
};
const _kPhotoStrong = {
  'protein-shake',
  'pizza',
  'burger',
  'fries',
  'hot-dog',
  'sandwich',
  'taco',
  'burrito',
  'sushi',
  'soup',
  'salad',
  'ice-cream',
  'juice',
  'pancake',
  'cake',
  'cookie',
  'donut'
};
const _kPhotoWeak = {'soda', 'water'};

String _foodPhotoGroup(String name, [String category = '']) {
  final n = name.toLowerCase();
  final comma = n.indexOf(',');
  final head = comma < 0 ? n.length : comma;
  int? bt, ba;
  String? bg;
  for (final (re, g) in _kPhotoKw) {
    final m = re.firstMatch(n);
    if (m == null) continue;
    final tier = _kPhotoStrong.contains(g) && m.start < head
        ? 0
        : (_kPhotoWeak.contains(g) ? 2 : 1);
    if (bt == null || tier < bt || (tier == bt && m.start < ba!)) {
      bt = tier;
      ba = m.start;
      bg = g;
    }
  }
  return bg ?? _kPhotoCat[category] ?? 'meal';
}

// ---- search ----
const _kSynonyms = {
  'oatmeal': 'oats',
  'eggs': 'egg',
  'scrambled': 'scrambled',
  'pb': 'peanut butter',
  'oj': 'orange juice',
  'yoghurt': 'yogurt',
  'hamburger': 'burger',
};
const _kStop = {
  'a',
  'an',
  'and',
  'the',
  'of',
  'with',
  'in',
  'or',
  'on',
  'for',
  'to'
};

String _stem(String w) {
  if (w.length <= 3) return w;
  if (w.endsWith('ies')) return '${w.substring(0, w.length - 3)}y';
  if (RegExp(r'(oes|ches|shes|xes|sses)$').hasMatch(w))
    return w.substring(0, w.length - 2);
  if (w.endsWith('s') && !w.endsWith('ss') && !w.endsWith('us'))
    return w.substring(0, w.length - 1);
  return w;
}

/// USDA names that lead with a group word: the food itself is the next segment ("Fish, salmon, ...").
const _kGroupHeads = {
  'fish',
  'cereals',
  'nuts',
  'seeds',
  'wild fish',
  'snacks',
  'fast foods',
  'beverages',
  'spices',
  'game meat',
  'mollusks',
  'crustaceans',
  'candies',
  'cookies',
  'crackers',
  'soup',
  'sauce',
  'babyfood'
};

/// Segments of a USDA name with a group word dropped from the front.
List<String> _foodSegs(String raw) {
  final segs = raw
      .replaceAll(RegExp(r'\s*\([^)]*\)'), '')
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  if (segs.length > 1 && _kGroupHeads.contains(segs.first.toLowerCase())) {
    return [_cap(segs[1].toLowerCase()), ...segs.skip(2)];
  }
  return segs;
}

List<String> _foodTokens(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9 ]+'), ' ')
    .split(RegExp(r'\s+'))
    .map((w) => _kSynonyms[w] ?? w)
    .expand((w) => w.split(' '))
    .map(_stem)
    .where((w) => w.isNotEmpty && !_kStop.contains(w))
    .toList();

/// Common foods people log, as verified USDA records (FoodData Central ids, SR Legacy / Foundation).
/// Resolved against the catalog at runtime; any id missing from the catalog is skipped.
const List<String> _kPopularIds = [
  'usda-171477', // Chicken, broilers or fryers, breast, meat only, cooked, roasted
  'usda-168878', // Rice, white, long-grain, regular, enriched, cooked
  'usda-173424', // Egg, whole, cooked, hard-boiled
  'usda-171705', // Avocados, raw, all commercial varieties
  'usda-173944', // Bananas, raw
  'usda-173905', // Cereals, oats, regular and quick, unenriched, cooked with water
  'usda-172470', // Peanut butter, smooth style, without salt
  'usda-169967', // Broccoli, cooked, boiled, drained, without salt
  'usda-175168', // Fish, salmon, Atlantic, farmed, cooked, dry heat
  'usda-330137', // Yogurt, Greek, plain, nonfat
  'usda-171265', // Milk, whole, 3.25% milkfat, with added vitamin D
  'usda-171688', // Apples, raw, with skin
  'usda-169704', // Rice, brown, long-grain, cooked
  'usda-168483', // Sweet potato, cooked, baked in skin, flesh, without salt
  'usda-174032', // Beef, ground, 85% lean meat / 15% fat, patty, cooked, broiled
  'usda-167762', // Strawberries, raw
  'usda-170567', // Nuts, almonds
  'usda-172688', // Bread, whole-wheat, commercially prepared
  'usda-169737', // Pasta, cooked, enriched, without added salt
  'usda-171413', // Oil, olive, salad or cooking
];

class _FoodCat {
  static List<_Food>? _all;
  static Map<String, _Food> _byId = {};
  static List<List<String>> _tok = [];
  static Future<List<_Food>>? _loading;
  static String? _uid;

  /// Foods the client added from the online search, logged, favorited or created: searchable offline too.
  static final Map<String, _Food> extra = {};

  static bool get ready => _all != null;
  static _Food? byId(String id) => _byId[id] ?? extra[id];

  static Future<List<_Food>> load() => _all != null
      ? Future.value(_all!)
      : _loading ??= _load().catchError((e) {
          _loading = null;
          throw e;
        });

  static Future<File?> _file() async {
    if (kIsWeb) return null;
    try {
      final d = await getApplicationDocumentsDirectory();
      return File('${d.path}/envision_foods_v1.json');
    } catch (_) {
      return null;
    }
  }

  static Future<List<_Food>> _load() async {
    String? raw;
    final f = await _file();
    if (f != null && await f.exists()) {
      try {
        raw = await f.readAsString();
      } catch (_) {}
    }
    if (raw == null) {
      final r = await http
          .get(Uri.parse(_kFoodsUrl))
          .timeout(const Duration(seconds: 25));
      if (r.statusCode != 200) throw Exception('catalog ${r.statusCode}');
      raw = utf8.decode(r.bodyBytes);
      if (f != null) {
        try {
          await f.writeAsString(raw, flush: true);
        } catch (_) {}
      }
    }
    return ingest(raw);
  }

  static List<_Food> ingest(String raw) {
    final d = jsonDecode(raw);
    final list = (d is Map ? d['foods'] : d) as List;
    final out = list
        .whereType<Map>()
        .map(_Food.fromCatalog)
        .where((x) => x.name.isNotEmpty)
        .toList();
    _all = out;
    _byId = {for (final x in out) x.id: x};
    _tok = [for (final x in out) _foodTokens(x.name)];
    return out;
  }

  static List<_Food> get popular => [
        for (final id in _kPopularIds)
          if (_byId[id] != null) _byId[id]!
      ];

  /// Ranked local search. Words in the query must appear in the food's description; foods whose first word
  /// matches, shorter (more generic) descriptions and Foundation records rank first. The client's own foods first.
  static final Set<String> _pop = _kPopularIds.toSet();
  static const _processed = {
    'roll',
    'loaf',
    'nugget',
    'patty',
    'spread',
    'luncheon',
    'babyfood',
    'infant',
    'formula',
    'imitation',
    'substitute',
    'flour',
    'dehydrated',
    'powder'
  };
  static const _cookCats = {
    'Poultry Products',
    'Beef Products',
    'Pork Products',
    'Lamb, Veal, and Game Products',
    'Finfish and Shellfish Products',
    'Cereal Grains and Pasta',
    'Legumes and Legume Products'
  };

  static double _score(List<String> qt, List<String> t, _Food f) {
    final segs = _foodSegs(f.name);
    final head = _foodTokens(segs.isEmpty ? f.name : segs.first);
    var s = 0.0;
    for (var i = 0; i < qt.length; i++) {
      final w = qt[i];
      final last = i == qt.length - 1;
      if (head.contains(w)) {
        s += 3;
      } else if (t.contains(w)) {
        s += 1.5;
      } else if (last &&
          w.length >= 3 &&
          t.any((x) => x.startsWith(w) && x.length <= w.length + 3)) {
        s += 0.8; // still typing
      } else {
        return -1;
      }
    }
    s -= head.where((h) => !qt.contains(h)).length * 0.7;
    s -= t.length * 0.06;
    final low = f.name.toLowerCase();
    if (t.any(_processed.contains) && !qt.any(_processed.contains)) s -= 1.2;
    if (RegExp(r'\b[A-Z]{3,}').hasMatch(f.name))
      s -= 1.5; // brand / restaurant names
    if (const {'Fast Foods', 'Restaurant Foods', 'Baby Foods'}
        .contains(f.category)) s -= 2;
    if (_cookCats.contains(f.category)) {
      if (RegExp(
              r'\b(cooked|roasted|grilled|baked|boiled|broiled|braised|pan-fried)\b')
          .hasMatch(low)) s += 0.8;
      if (RegExp(r'\b(raw|dry|uncooked)\b').hasMatch(low) &&
          !qt.contains('raw')) s -= 0.6;
    }
    if (f.portions.isNotEmpty) s += 0.3;
    if (f.source == 'usda' && _pop.contains(f.id)) s += 2.5;
    return s;
  }

  /// Ranked local search: every query word must appear (the last may be partial while typing). Foods whose
  /// name starts with the query, cooked forms of meats and grains, common foods and the client's own foods rank first.
  static List<_Food> search(String q, {int limit = 60}) {
    final qt = _foodTokens(q);
    if (qt.isEmpty) return const [];
    final scored = <(double, _Food)>[];
    for (final f in extra.values) {
      final s = _score(qt, _foodTokens('${f.display} ${f.name}'), f);
      if (s >= 0) scored.add((s + 4, f));
    }
    final all = _all ?? const <_Food>[];
    for (var i = 0; i < all.length; i++) {
      if (extra.containsKey(all[i].id)) continue;
      final s = _score(qt, _tok[i], all[i]);
      if (s > -1) scored.add((s, all[i]));
    }
    scored.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final x in scored.take(limit)) x.$2];
  }

  /// Signed-in user changed: drop the previous user's foods.
  static void forUser(String uid) {
    if (_uid == uid) return;
    _uid = uid;
    extra.clear();
  }
}

// ================= Nutrition: the client's foods, saved meals, drafts, photo queue (2026-12-10) =================
// Firestore (owner-only subcollections of users/{uid}) keeps favorites, custom foods and saved meals; its on-device
// cache and durable write queue make them work offline on iOS/Android. Meal photos taken offline wait in the app's
// documents folder and upload when the connection is back. Everything is keyed by the signed-in uid.

/// One ingredient of a meal being built: the food, the amount the client picked and its unit.
class _Pick {
  _Pick(this.food, this.amount, this.unit, this.gramsPerUnit, {String? key})
      : key = key ?? 'p${DateTime.now().microsecondsSinceEpoch}${_pickSeq++}';
  final String key;
  final _Food food;
  double amount;

  /// "g", "oz" or a household measure label of this food ("1 cup").
  String unit;
  double gramsPerUnit;
  double get grams => amount * gramsPerUnit;
  _Amt get amt => _Amt.of(food, grams);

  String get amountLabel {
    if (unit == 'g') return '${_fmtN(amount)} g';
    if (unit == 'oz') return '${_fmtN(amount)} oz';
    final m = RegExp(r'^([0-9.]+)\s+(.*)$').firstMatch(unit);
    final n = m == null ? 1.0 : (double.tryParse(m.group(1)!) ?? 1);
    final label = m == null ? unit : m.group(2)!;
    return '${_fmtN(amount * n, dp: 2)} $label';
  }

  /// The food_logs ingredient: the existing fields (name, grams, calories, macros, source, usda_id) plus the amount,
  /// unit, per-100 g basis and image key, so a log keeps the numbers it was saved with.
  Map<String, dynamic> toDoc() {
    final a = amt;
    double? r1(double? v) => v == null ? null : (v * 10).round() / 10;
    return {
      'name': food.display,
      'grams': r1(grams),
      'calories': r1(a.kcal ?? 0),
      'protein': r1(a.protein ?? 0),
      'carbs': r1(a.carbs ?? 0),
      'fat': r1(a.fat ?? 0),
      'source': food.source == 'custom' ? 'custom' : 'usda',
      if (food.fdcId != null) 'usda_id': food.id,
      'food_id': food.id,
      'description': food.name,
      'amount': amount,
      'unit': unit,
      'grams_per_unit': gramsPerUnit,
      'per100g': {
        for (final e in food.per100g.entries)
          if (e.value != null) e.key: e.value
      },
      'missing': [
        for (final k in const ['kcal', 'protein', 'carbs', 'fat'])
          if (food.per100g[k] == null) k
      ],
      if (_drinkMl(food, grams) != null)
        'drink_ml': _drinkMl(food, grams)!.round(),
      'image_key': food.photoGroup,
      'portions': [
        for (final p in food.portions.take(8)) {'label': p.$1, 'grams': p.$2}
      ],
    };
  }

  /// From a saved ingredient (saved meal or an earlier log). Old logs without a basis rebuild it from the totals.
  static _Pick? fromDoc(Map m) {
    final grams = m['grams'] is num ? (m['grams'] as num).toDouble() : 0.0;
    Map<String, dynamic> per = {};
    if (m['per100g'] is Map) {
      per = Map<String, dynamic>.from(m['per100g'] as Map);
    } else if (grams > 0) {
      double? x(String k) =>
          m[k] is num ? (m[k] as num).toDouble() * 100 / grams : null;
      per = {
        'kcal': x('calories') ?? x('kcal'),
        'protein': x('protein'),
        'carbs': x('carbs'),
        'fat': x('fat')
      };
    } else {
      return null;
    }
    final id =
        '${m['food_id'] ?? m['usda_id'] ?? 'log-${(m['name'] ?? '').hashCode}'}';
    final cat = _FoodCat.byId(id);
    final food = cat ??
        _Food.fromSnap({
          'food_id': id,
          'source': '${m['source'] ?? ''}' == 'custom' ? 'custom' : 'usda',
          'name': m['description'] ?? m['name'] ?? '',
          'display': m['name'] ?? '',
          'per100g': per,
          'portions': m['portions'] ?? const [],
        });
    final unit = '${m['unit'] ?? 'g'}';
    final gpu = m['grams_per_unit'] is num
        ? (m['grams_per_unit'] as num).toDouble()
        : 1.0;
    final amount = m['amount'] is num ? (m['amount'] as num).toDouble() : grams;
    return _Pick(food, amount, m['unit'] == null ? 'g' : unit,
        m['unit'] == null ? 1 : gpu);
  }
}

int _pickSeq = 0;

/// The meal being built. Kept on the device so leaving the app, opening the camera or the search never loses it.
class _MealBuild {
  _MealBuild({required this.at, String? mealType})
      : mealType = mealType ?? _mealTypeFor(at);
  String name = '';
  bool nameEdited = false;
  String mealType;
  DateTime at;
  final List<_Pick> items = [];

  /// A photo the client took for this meal (bytes in memory; also written to the draft folder on iOS/Android).
  Uint8List? photo;
  String? photoFile;
  bool saveAsMeal = false;
  String logSource = 'usda_search';

  /// Set when the draft edits an already logged meal (same document, no second log).
  String? editingId;

  double get kcal => items.fold(0.0, (a, b) => a + (b.amt.kcal ?? 0));
  double get protein => items.fold(0.0, (a, b) => a + (b.amt.protein ?? 0));
  double get carbs => items.fold(0.0, (a, b) => a + (b.amt.carbs ?? 0));
  double get fat => items.fold(0.0, (a, b) => a + (b.amt.fat ?? 0));
  bool get missingNutrients => items.any((p) => p.food.per100g['kcal'] == null);

  /// One food: its name. Several: the first two ("Chicken breast & white rice"), or "+ N more".
  String get autoName {
    if (items.isEmpty) return '';
    if (items.length == 1) return items.first.food.display;
    final a = items[0].food.display, b = items[1].food.display.toLowerCase();
    return items.length == 2 ? '$a & $b' : '$a, $b + ${items.length - 2} more';
  }

  String get displayName =>
      nameEdited && name.trim().isNotEmpty ? name.trim() : autoName;
  String get imageKey => items.isEmpty
      ? 'meal'
      : (items.length == 1 ? items.first.food.photoGroup : 'meal');

  Map<String, dynamic> toJson() => {
        'name': name,
        'name_edited': nameEdited,
        'meal_type': mealType,
        'at': at.millisecondsSinceEpoch,
        'items': [for (final p in items) p.toDoc()],
        'photo_file': photoFile,
        'save_as_meal': saveAsMeal,
        'log_source': logSource,
        'editing_id': editingId,
      };

  static _MealBuild? fromJson(Map m) {
    try {
      final b = _MealBuild(
          at: DateTime.fromMillisecondsSinceEpoch((m['at'] as num).toInt()),
          mealType: '${m['meal_type']}');
      b.name = '${m['name'] ?? ''}';
      b.nameEdited = m['name_edited'] == true;
      for (final x in (m['items'] as List? ?? const []).whereType<Map>()) {
        final p = _Pick.fromDoc(x);
        if (p != null) b.items.add(p);
      }
      b.photoFile = m['photo_file'] as String?;
      b.saveAsMeal = m['save_as_meal'] == true;
      b.logSource = '${m['log_source'] ?? 'usda_search'}';
      b.editingId = m['editing_id'] as String?;
      return b;
    } catch (_) {
      return null;
    }
  }

  /// The food_logs document. Same model as scanned meals (description, meal_type, totals, ingredients), plus
  /// where the numbers came from, the generic image key (never shown as the client's own photo) and the local date.
  Map<String, dynamic> toLog() {
    final off = at.timeZoneOffset.inMinutes;
    String two(int v) => v.toString().padLeft(2, '0');
    return {
      'description': displayName,
      'meal_type': mealType,
      'calories': kcal.round(),
      'protein': protein.round(),
      'carbs': carbs.round(),
      'fat': fat.round(),
      'servings': 1,
      'base_nutrition': {
        'calories': (kcal * 10).round() / 10,
        'protein': (protein * 10).round() / 10,
        'carbs': (carbs * 10).round() / 10,
        'fat': (fat * 10).round() / 10,
      },
      'ingredients': [for (final p in items) p.toDoc()],
      'nutrition_overridden': false,
      'nutrition_incomplete': missingNutrients,
      'source': logSource == 'custom' ? 'manual' : 'search',
      'log_source': logSource,
      'ai_estimated': false,
      'image_key': imageKey,
      'local_date': '${at.year}-${two(at.month)}-${two(at.day)}',
      'tz_offset_min': off,
    };
  }
}

class _NutStore {
  static String? _uid;
  static final List<StreamSubscription> _subs = [];
  static List<Map<String, dynamic>> favorites = [], customs = [], saved = [];
  static final _Rev rev = _Rev();

  static CollectionReference<Map<String, dynamic>> _col(
          String uid, String name) =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection(name);

  /// Starts (or restarts, after a sign-in change) the three small listeners.
  static void start() {
    String? uid;
    try {
      uid = FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return; // Firebase not ready
    }
    final me = uid;
    if (me == null || me == _uid) return;
    stop();
    _uid = me;
    _FoodCat.forUser(me);
    void listen(String name, void Function(List<Map<String, dynamic>>) set) {
      _subs.add(_col(me, name).snapshots().listen((q) {
        set([
          for (final d in q.docs) {...d.data(), '__id': d.id}
        ]);
        for (final r in [...favorites, ...customs]) {
          final f = _Food.fromSnap(r);
          _FoodCat.extra[f.id] = f;
        }
        rev.bump();
      }, onError: (_) {}));
    }

    listen('favorite_foods', (r) => favorites = r);
    listen('custom_foods', (r) => customs = r);
    listen(
        'saved_meals',
        (r) => saved = r
          ..sort((a, b) => '${a['name']}'
              .toLowerCase()
              .compareTo('${b['name']}'.toLowerCase())));
    _MediaQ.run();
  }

  static void stop() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    favorites = [];
    customs = [];
    saved = [];
    _uid = null;
  }

  static String? get _me {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  static bool isFav(String foodId) =>
      favorites.any((f) => f['food_id'] == foodId);

  static Future<void> toggleFav(_Food f) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final id = f.id.replaceAll('/', '_');
    final ref = _col(uid, 'favorite_foods').doc(id);
    if (isFav(f.id)) {
      favorites.removeWhere((x) => x['food_id'] == f.id);
      rev.bump();
      await _queued(ref.delete());
    } else {
      favorites.add({...f.toSnap(), '__id': id});
      rev.bump();
      await _queued(
          ref.set({...f.toSnap(), 'created_at': FieldValue.serverTimestamp()}));
    }
  }

  /// A custom food: per-100 g basis from what was typed for one serving, so it scales like any other food.
  static Future<_Food> addCustom(
      {required String name,
      required double servingGrams,
      required String servingLabel,
      double? kcal,
      double? protein,
      double? carbs,
      double? fat,
      required bool keep}) async {
    final uid = _me ?? 'local';
    final ref = _col(uid, 'custom_foods').doc();
    double? per(double? v) => v == null ? null : v * 100 / servingGrams;
    final f = _Food(
        id: 'custom-${ref.id}',
        source: 'custom',
        name: name,
        display: name,
        prep: 'Your food',
        category: '',
        per100g: {
          'kcal': per(kcal),
          'protein': per(protein),
          'carbs': per(carbs),
          'fat': per(fat)
        },
        portions: [(servingLabel, servingGrams)],
        basisLabel: servingLabel);
    if (keep && uid != 'local') {
      _FoodCat.extra[f.id] = f;
      await _queued(
          ref.set({...f.toSnap(), 'created_at': FieldValue.serverTimestamp()}));
    }
    return f;
  }

  static Future<void> deleteCustom(String docId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _FoodCat.extra.remove('custom-$docId');
    await _queued(_col(uid, 'custom_foods').doc(docId).delete());
  }

  /// Saves the meal's ingredients as a reusable meal (a template; logging it later makes a new log).
  static Future<void> saveMeal(_MealBuild b) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || b.items.isEmpty) return;
    await _queued(_col(uid, 'saved_meals').doc().set({
      'name': b.displayName,
      'meal_type': b.mealType,
      'ingredients': [for (final p in b.items) p.toDoc()],
      'calories': b.kcal.round(),
      'protein': b.protein.round(),
      'carbs': b.carbs.round(),
      'fat': b.fat.round(),
      'image_key': b.imageKey,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    }));
  }

  static Future<void> deleteSaved(String id) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    saved.removeWhere((m) => m['__id'] == id);
    rev.bump();
    await _queued(_col(uid, 'saved_meals').doc(id).delete());
  }

  // ---- the unfinished meal ----
  static String get _draftKey => 'env_meal_draft_${_me ?? ''}';

  static Future<void> keepDraft(_MealBuild? b) async {
    try {
      final p = await SharedPreferences.getInstance();
      if (b == null || (b.items.isEmpty && b.photo == null)) {
        await p.remove(_draftKey);
      } else {
        await p.setString(_draftKey, jsonEncode(b.toJson()));
      }
    } catch (_) {}
  }

  static Future<_MealBuild?> draft() async {
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString(_draftKey);
      if (s == null) return null;
      final b = _MealBuild.fromJson(jsonDecode(s) as Map);
      if (b?.photoFile != null && !kIsWeb) {
        final f = File(b!.photoFile!);
        if (await f.exists()) b.photo = await f.readAsBytes();
      }
      return b;
    } catch (_) {
      return null;
    }
  }

  /// Recent foods from the client's own logs (newest first, one row per food, with the amount used last time).
  static List<_Pick> recents(List<Map<String, dynamic>> logs, {int n = 12}) {
    final sorted = [...logs]..sort((a, b) {
        final x = a['logged_at'], y = b['logged_at'];
        return (y is Timestamp ? y.millisecondsSinceEpoch : 0)
            .compareTo(x is Timestamp ? x.millisecondsSinceEpoch : 0);
      });
    final seen = <String>{};
    final out = <_Pick>[];
    for (final l in sorted) {
      for (final i
          in (l['ingredients'] as List? ?? const []).whereType<Map>()) {
        final id = '${i['food_id'] ?? i['usda_id'] ?? ''}';
        if (id.isEmpty || !seen.add(id)) continue;
        final p = _Pick.fromDoc(i);
        if (p == null) continue;
        _FoodCat.extra.putIfAbsent(p.food.id, () => p.food);
        out.add(p);
        if (out.length >= n) return out;
      }
    }
    return out;
  }
}

/// Meal photos waiting to upload (taken offline, or the upload failed). Survives restarts on iOS/Android:
/// the photo sits in <documents>/env_pending/<uid>/<mealId>.jpg and the list in SharedPreferences.
/// The meal itself is already saved; the photo is attached to it when the upload succeeds.
class _MediaQ {
  static bool _running = false;
  static Timer? _retry;
  static int _backoff = 15;
  static final Map<String, Uint8List> _memory = {}; // web: this session only

  static String _key(String uid) => 'env_media_q_$uid';

  static Future<List<Map<String, dynamic>>> _list(String uid) async {
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString(_key(uid));
      return s == null
          ? []
          : (jsonDecode(s) as List)
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m))
              .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _save(String uid, List<Map<String, dynamic>> l) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key(uid), jsonEncode(l));
    } catch (_) {}
  }

  /// Local copy of a pending photo, for showing the meal before the upload finishes.
  static final Map<String, String> localFiles = {};

  static Future<void> add(String mealId, Uint8List bytes) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    String? path;
    if (!kIsWeb) {
      try {
        final d = await getApplicationDocumentsDirectory();
        final dir = Directory('${d.path}/env_pending/$uid');
        await dir.create(recursive: true);
        final f = File('${dir.path}/$mealId.jpg');
        await f.writeAsBytes(bytes, flush: true);
        path = f.path;
        localFiles[mealId] = path;
      } catch (_) {}
    }
    if (path == null) _memory[mealId] = bytes;
    final l = await _list(uid)
      ..removeWhere((m) => m['meal'] == mealId)
      ..add({'meal': mealId, 'file': path, 'tries': 0});
    await _save(uid, l);
    run();
  }

  /// Uploads what is waiting, oldest first. Called at start, when the app comes back, and on a backoff timer.
  static Future<void> run() async {
    final user = FirebaseAuth.instance.currentUser;
    if (_running || user == null) return;
    _running = true;
    _retry?.cancel();
    var left = 0;
    try {
      final l = await _list(user.uid);
      final keep = <Map<String, dynamic>>[];
      for (final m in l) {
        final id = '${m['meal']}';
        Uint8List? bytes = _memory[id];
        final file = m['file'] as String?;
        if (bytes == null && file != null && !kIsWeb) {
          final f = File(file);
          if (await f.exists()) bytes = await f.readAsBytes();
        }
        if (bytes == null)
          continue; // the photo is gone; the meal stays as it is
        final path = 'meal_photos/${user.uid}/$id.jpg';
        try {
          await FirebaseStorage.instance
              .ref(path)
              .putData(
                  bytes,
                  SettableMetadata(
                      contentType: 'image/jpeg',
                      cacheControl: 'private, max-age=31536000'))
              .timeout(const Duration(seconds: 45));
          await FirebaseFirestore.instance
              .collection('food_logs')
              .doc(id)
              .update({
            'image_path': path,
            'image_kind': 'client_photo',
            'image_pending': false,
            'updated_at': FieldValue.serverTimestamp(),
          }).timeout(const Duration(seconds: 20));
          _memory.remove(id);
          if (file != null && !kIsWeb) {
            try {
              await File(file).delete();
            } catch (_) {}
          }
        } on FirebaseException catch (e) {
          // The meal was deleted, or the photo is no longer allowed: drop it rather than retrying forever.
          if (e.code == 'not-found' || e.code == 'permission-denied') continue;
          keep.add({...m, 'tries': ((m['tries'] ?? 0) as num) + 1});
        } catch (_) {
          keep.add({...m, 'tries': ((m['tries'] ?? 0) as num) + 1});
        }
      }
      // Anything added while uploading stays queued.
      final now = await _list(user.uid);
      final done = l.map((m) => m['meal']).toSet();
      keep.addAll(now.where((m) => !done.contains(m['meal'])));
      await _save(user.uid, keep);
      left = keep.length;
    } finally {
      _running = false;
    }
    if (left > 0) {
      _retry = Timer(Duration(seconds: _backoff), run);
      _backoff = math.min(_backoff * 2, 600);
    } else {
      _backoff = 15;
    }
  }

  static Future<int> pending() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return uid == null ? 0 : (await _list(uid)).length;
  }
}

// ================= Nutrition: manual meal logging screens (2026-12-10) =================
// Add meal -> search -> serving -> your meal -> log. Saved meals, favorites, custom foods, copy a past meal.
// Everything builds a _MealBuild and saves one food_logs document (same model as scanned meals).

/// Client food logs, supplied by the dashboard (recent foods, past meals).
List<Map<String, dynamic>> Function() _nutLogs = () => const [];

Route<T> _nutRoute<T>(Widget w) => CupertinoPageRoute<T>(
    builder: (_) => DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: 'Geist'), child: w));

String _mealTypeLabel(String t) => t.isEmpty ? 'Meal' : _cap(t);

/// A food photo from the shared library (illustrative, never the client's own photo), or the food icon.
Widget _foodPic(String key, double size, {double r = 12}) => ClipRRect(
      borderRadius: BorderRadius.circular(r),
      child: SizedBox(
        width: size,
        height: size,
        child: Image.network('$_kFoodPhotoBase/$key.jpg',
            fit: BoxFit.cover,
            cacheWidth: (size * 3).round(),
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => const ColoredBox(
                color: Color(0xFFF4F4F5),
                child: Icon(Icons.restaurant_rounded, color: _kInk, size: 22))),
      ),
    );

Widget _nutBack(BuildContext context,
        {VoidCallback? onTap, Widget? trailing}) =>
    SizedBox(
      height: 48,
      child: Row(children: [
        IconButton(
            onPressed: onTap ?? () => Navigator.maybePop(context),
            tooltip: 'Back',
            padding: EdgeInsets.zero,
            alignment: Alignment.centerLeft,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: const Icon(Icons.arrow_back, color: _kInk, size: 26)),
        const Spacer(),
        if (trailing != null) trailing,
      ]),
    );

/// List row: picture, name, description, calories and serving, black + on the background.
class _FoodRowW extends StatelessWidget {
  const _FoodRowW(
      {required this.image,
      required this.title,
      this.sub = '',
      required this.meta,
      required this.onTap,
      this.trailing,
      this.divider = true});
  final Widget image;
  final String title, sub, meta;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool divider;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: [title, sub, meta].where((s) => s.isNotEmpty).join('. '),
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
                border: divider
                    ? const Border(bottom: BorderSide(color: _kLine))
                    : null),
            child: Row(children: [
              image,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w600,
                              color: _kInk)),
                      if (sub.isNotEmpty)
                        Text(sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontSize: 14, color: _kGray)),
                      Text(meta,
                          style: const TextStyle(fontSize: 14, color: _kGray)),
                    ]),
              ),
              const SizedBox(width: 8),
              trailing ?? const Icon(Icons.add, color: _kInk, size: 26),
            ]),
          ),
        ),
      );
}

String _servingMeta(_Food f, [_Pick? p]) {
  if (p != null) {
    final k = p.amt.kcal;
    return '${k == null ? '—' : k.round()} kcal · ${p.amountLabel}';
  }
  final (label, g) = f.defaultServing;
  final k = _Amt.of(f, g).kcal;
  return '${k == null ? '—' : k.round()} kcal · $label';
}

Widget _sectionHead(String t, {String? action, VoidCallback? onAction}) =>
    Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 2),
      child: Row(children: [
        Expanded(
            child: Semantics(header: true, child: Text(t, style: _serif(24)))),
        if (action != null)
          TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                  foregroundColor: _kOrange, minimumSize: const Size(44, 40)),
              child: Text(action,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600))),
      ]),
    );

/// Material-style tabs with the black underline used on Nutrition / Training / Progress.
Widget _nutTabs(List<String> names, int sel, ValueChanged<int> onTap) =>
    Container(
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _kLine))),
      child: Row(children: [
        for (var i = 0; i < names.length; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == sel,
              label: names[i],
              excludeSemantics: true,
              onTap: () => onTap(i),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: Column(children: [
                  const SizedBox(height: 8),
                  Text(names[i],
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight:
                              i == sel ? FontWeight.w700 : FontWeight.w500,
                          color: i == sel ? _kInk : _kGray)),
                  const SizedBox(height: 8),
                  AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 3,
                      margin:
                          EdgeInsets.symmetric(horizontal: i == sel ? 10 : 40),
                      decoration: BoxDecoration(
                          color: i == sel ? _kInk : Colors.transparent,
                          borderRadius: BorderRadius.circular(2))),
                ]),
              ),
            ),
          ),
      ]),
    );

Widget _searchField(TextEditingController c,
        {FocusNode? focus,
        bool readOnly = false,
        VoidCallback? onTap,
        ValueChanged<String>? onChanged,
        VoidCallback? onClear}) =>
    Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: const Color(0xFFE2E2E6))),
      child: Row(children: [
        const Icon(Icons.search, color: _kInk, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: c,
            focusNode: focus,
            readOnly: readOnly,
            onTap: onTap,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: 16.5, color: _kInk),
            decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Search for a food or meal',
                hintStyle: TextStyle(color: _kGray)),
          ),
        ),
        if (onClear != null && c.text.isNotEmpty)
          IconButton(
              onPressed: onClear,
              tooltip: 'Clear',
              icon: const Icon(Icons.close, size: 20, color: _kGray),
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44)),
      ]),
    );

String _whenLabel(DateTime t) {
  final now = DateTime.now();
  final d = DateTime(t.year, t.month, t.day);
  final today = DateTime(now.year, now.month, now.day);
  final day = d == today
      ? 'Today'
      : d == today.subtract(const Duration(days: 1))
          ? 'Yesterday'
          : '${_EnvisionDashboardState._mo[t.month - 1]} ${t.day}';
  return '$day, ${_hmLabel(t)}';
}

// ---------------- Add meal ----------------
class _AddMealPage extends StatefulWidget {
  const _AddMealPage({required this.day, this.start});
  final DateTime day;
  final _MealBuild? start;
  @override
  State<_AddMealPage> createState() => _AddMealPageState();
}

class _AddMealPageState extends State<_AddMealPage> {
  late _MealBuild b;
  final _q = TextEditingController();
  bool _catalogFailed = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final d = widget.day;
    // A past day keeps that day; today uses the current time.
    final at = DateTime(d.year, d.month, d.day)
            .isAtSameMomentAs(DateTime(now.year, now.month, now.day))
        ? now
        : DateTime(d.year, d.month, d.day, 12);
    b = widget.start ?? _MealBuild(at: at);
    _NutStore.start();
    _NutStore.rev.addListener(_changed);
    _FoodCat.load().then((_) => _changed()).catchError((_) {
      if (mounted) setState(() => _catalogFailed = true);
    });
    if (widget.start == null) _offerDraft();
  }

  Future<void> _offerDraft() async {
    final d = await _NutStore.draft();
    if (d == null || d.items.isEmpty || !mounted) return;
    final keep = await _showEnvSheet<bool>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Finish your meal?'),
            const SizedBox(height: 6),
            Text(
                '${d.displayName} · ${d.items.length} ${d.items.length == 1 ? 'food' : 'foods'} · ${d.kcal.round()} kcal',
                style: const TextStyle(fontSize: 15.5, color: _kGray)),
            const SizedBox(height: 18),
            _Btn('Continue meal', () => Navigator.pop(c, true),
                kind: _BtnKind.orange, height: 54),
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                style: TextButton.styleFrom(
                    foregroundColor: _kGray, minimumSize: const Size(44, 50)),
                child: const Text('Start a new meal',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          ]),
      maxHeight: 0.6,
    );
    if (!mounted) return;
    if (keep == true) {
      setState(() => b = d);
      _openBuilder();
    } else if (keep == false) {
      await _NutStore.keepDraft(null);
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _NutStore.rev.removeListener(_changed);
    _q.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final r = await _showEnvSheet<DateTime>(
        context, (c) => _MealTimeSheet(initial: b.at),
        maxHeight: 0.8);
    if (r != null && mounted) {
      setState(() => b.at = r);
      _NutStore.keepDraft(b);
    }
  }

  Future<void> _pickType() async {
    final r = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Meal'),
            for (final t in _kMealTypes)
              _SettingsRow(
                  null, _mealTypeLabel(t), '', () => Navigator.pop(c, t),
                  chevron: false,
                  divider: t != _kMealTypes.last,
                  color: t == b.mealType ? _kOrange : _kInk),
          ]),
      maxHeight: 0.6,
    );
    if (r != null && mounted) {
      setState(() => b.mealType = r);
      _NutStore.keepDraft(b);
    }
  }

  /// Serving screen, then add to the meal and show it.
  Future<void> _add(_Food f, {_Pick? last}) async {
    final p = await Navigator.of(context)
        .push<_Pick>(_nutRoute(_ServingPage(food: f, start: last)));
    if (p == null || !mounted) return;
    setState(() => b.items.add(p));
    _NutStore.keepDraft(b);
    _openBuilder();
  }

  Future<void> _openBuilder() async {
    final r = await Navigator.of(context)
        .push<String>(_nutRoute(_MealBuilderPage(b: b)));
    if (!mounted) return;
    if (r == 'logged' || r == 'queued' || r == 'discarded') {
      Navigator.pop(context, r);
    } else {
      setState(() {});
    }
  }

  Future<void> _search() async {
    final r = await Navigator.of(context)
        .push<Object>(_nutRoute(_FoodSearchPage(b: b)));
    if (!mounted) return;
    if (r is _Pick) {
      setState(() => b.items.add(r));
      _NutStore.keepDraft(b);
      _openBuilder();
    } else if (r is _MealBuild) {
      setState(() => b = r);
      _openBuilder();
    }
  }

  Future<void> _manual() async {
    final p = await Navigator.of(context)
        .push<_Pick>(_nutRoute(const _CustomFoodPage()));
    if (p == null || !mounted) return;
    setState(() {
      b.items.add(p);
      if (b.items.length == 1) b.logSource = 'custom';
    });
    _NutStore.keepDraft(b);
    _openBuilder();
  }

  Future<void> _saved() async {
    final r = await Navigator.of(context)
        .push<Object>(_nutRoute(_SavedMealsPage(b: b)));
    if (!mounted) return;
    if (r is _MealBuild) {
      setState(() => b = r);
      _openBuilder();
    } else if (r is _Pick) {
      setState(() => b.items.add(r));
      _NutStore.keepDraft(b);
      _openBuilder();
    }
  }

  @override
  Widget build(BuildContext context) {
    final recents = _NutStore.recents(_nutLogs(), n: 5);
    final popular = _FoodCat.popular.take(6).toList();
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              _nutBack(context),
              Semantics(
                  header: true, child: Text('Add meal', style: _serif(36))),
              const SizedBox(height: 14),
              _searchField(_q, readOnly: true, onTap: _search),
              const SizedBox(height: 10),
              Row(children: [
                TextButton(
                  onPressed: _pickType,
                  style: TextButton.styleFrom(
                      foregroundColor: _kInk,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(44, 44)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(_mealTypeLabel(b.mealType),
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w600)),
                    const Icon(Icons.keyboard_arrow_down, size: 22),
                  ]),
                ),
                const Spacer(),
                Flexible(
                  flex: 4,
                  child: TextButton(
                    onPressed: _pickTime,
                    style: TextButton.styleFrom(
                        foregroundColor: _kInk,
                        minimumSize: const Size(44, 44)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.schedule, size: 20),
                      const SizedBox(width: 6),
                      Flexible(
                          child: Text(_whenLabel(b.at),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 15.5))),
                      const Icon(Icons.keyboard_arrow_down, size: 22),
                    ]),
                  ),
                ),
              ]),
              if (b.items.isNotEmpty)
                _FoodRowW(
                  image: _foodPic(b.imageKey, 52),
                  title: 'Your meal',
                  sub: b.displayName,
                  meta:
                      '${b.items.length} ${b.items.length == 1 ? 'food' : 'foods'} · ${b.kcal.round()} kcal',
                  onTap: _openBuilder,
                  trailing: const Icon(Icons.chevron_right, color: _kInk),
                ),
              if (recents.isNotEmpty) ...[
                _sectionHead('Recent foods',
                    action: 'See all', onAction: _search),
                for (final p in recents)
                  _FoodRowW(
                      image: _foodPic(p.food.photoGroup, 52),
                      title: p.food.display,
                      sub: p.food.prep,
                      meta: _servingMeta(p.food, p),
                      onTap: () => _add(p.food, last: p),
                      divider: p != recents.last),
              ],
              _sectionHead('Popular foods'),
              if (popular.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                      _catalogFailed
                          ? 'The food list downloads the first time you’re online. You can still enter a food yourself.'
                          : 'Loading foods…',
                      style: const TextStyle(fontSize: 15, color: _kGray)),
                ),
              for (final f in popular)
                _FoodRowW(
                    image: _foodPic(f.photoGroup, 52),
                    title: f.display,
                    sub: f.prep,
                    meta: _servingMeta(f),
                    onTap: () => _add(f),
                    divider: f != popular.last),
              const SizedBox(height: 12),
              const Divider(height: 1, color: _kLine),
              _SettingsRow(Icons.bookmark_border, 'Saved meals',
                  'Meals you log often and favorite foods', _saved),
              _SettingsRow(Icons.edit_note_rounded, 'Enter manually',
                  'Add your own nutritional information', _manual,
                  divider: false),
            ]),
      ),
    );
  }
}

// ---------------- Search ----------------
class _FoodSearchPage extends StatefulWidget {
  const _FoodSearchPage({required this.b});
  final _MealBuild b;
  @override
  State<_FoodSearchPage> createState() => _FoodSearchPageState();
}

class _FoodSearchPageState extends State<_FoodSearchPage> {
  final _q = TextEditingController();
  final _focus = FocusNode();
  int _tab = 0;
  String _query = '';
  Timer? _deb;
  List<_Food> _res = const [];
  bool _loading = true;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _FoodCat.load().then((_) {
      if (mounted) setState(() => _loading = false);
      _run();
    }).catchError((_) {
      if (mounted)
        setState(() {
          _loading = false;
          _offline = true;
        });
      _run();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _deb?.cancel();
    _q.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed(String v) {
    _deb?.cancel();
    _deb = Timer(const Duration(milliseconds: 180), () {
      if (!mounted) return;
      _query = v;
      _run();
    });
  }

  void _run() {
    // Searches run on the device: results always belong to the latest query, nothing to cancel.
    final r = _query.trim().isEmpty
        ? const <_Food>[]
        : _FoodCat.search(_query, limit: 80);
    if (mounted) setState(() => _res = r);
  }

  Future<void> _pick(_Food f, {_Pick? last}) async {
    final p = await Navigator.of(context)
        .push<_Pick>(_nutRoute(_ServingPage(food: f, start: last)));
    if (p != null && mounted) Navigator.pop(context, p);
  }

  List<Map<String, dynamic>> get _meals {
    final q = _foodTokens(_query);
    bool hit(String name) =>
        q.isEmpty ||
        q.every((w) => _foodTokens(name).any((t) => t.startsWith(w)));
    final logs = [..._nutLogs()]..sort((a, b) {
        final x = a['logged_at'], y = b['logged_at'];
        return (y is Timestamp ? y.millisecondsSinceEpoch : 0)
            .compareTo(x is Timestamp ? x.millisecondsSinceEpoch : 0);
      });
    final seen = <String>{};
    return [
      for (final m in _NutStore.saved)
        if (hit('${m['name']}')) {...m, '__kind': 'saved'},
      for (final l in logs)
        if ((l['ingredients'] as List? ?? const []).isNotEmpty &&
            hit('${l['description']}') &&
            seen.add('${l['description']}'.toLowerCase()))
          {...l, '__kind': 'log'},
    ].take(40).toList();
  }

  _MealBuild _fromMeal(Map<String, dynamic> m) {
    final b = _MealBuild(at: widget.b.at, mealType: widget.b.mealType);
    for (final i in (m['ingredients'] as List? ?? const []).whereType<Map>()) {
      final p = _Pick.fromDoc(i);
      if (p != null) b.items.add(p);
    }
    b.name = '${m['description'] ?? m['name'] ?? ''}';
    b.nameEdited = b.name.isNotEmpty;
    b.logSource = m['__kind'] == 'saved' ? 'saved_meal' : 'copied';
    return b;
  }

  Widget _list() {
    if (_tab == 1) {
      final meals = _meals;
      if (meals.isEmpty) {
        return const Padding(
            padding: EdgeInsets.only(top: 30),
            child: Text('Meals you save or log with ingredients show up here.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: _kGray)));
      }
      return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            for (final m in meals)
              _FoodRowW(
                image: _foodPic('${m['image_key'] ?? 'meal'}', 56),
                title: '${m['description'] ?? m['name'] ?? 'Meal'}',
                sub: m['__kind'] == 'saved'
                    ? 'Saved meal'
                    : 'Logged ${m['logged_at'] is Timestamp ? _whenLabel((m['logged_at'] as Timestamp).toDate()) : ''}',
                meta:
                    '${((m['calories'] ?? 0) as num).round()} kcal · P ${((m['protein'] ?? 0) as num).round()} g · C ${((m['carbs'] ?? 0) as num).round()} g · F ${((m['fat'] ?? 0) as num).round()} g',
                onTap: () => Navigator.pop(context, _fromMeal(m)),
              ),
          ]);
    }
    final List<_Food> foods;
    if (_tab == 2) {
      final mine = [
        for (final r in [..._NutStore.favorites, ..._NutStore.customs])
          _Food.fromSnap(r)
      ];
      final q = _foodTokens(_query);
      foods = mine
          .where((f) => q.every((w) => _foodTokens('${f.display} ${f.name}')
              .any((t) => t.startsWith(w))))
          .toList();
    } else {
      foods = _res;
    }
    final children = <Widget>[];
    if (_tab == 0 && _query.trim().isNotEmpty && !_offline && !_loading) {
      children.add(Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 4),
        child: Text(
            '${foods.length}${foods.length >= 80 ? '+' : ''} results from USDA',
            style: const TextStyle(fontSize: 14, color: _kGray)),
      ));
    }
    for (final f in foods) {
      children.add(_FoodRowW(
          image: _foodPic(f.photoGroup, 56),
          title: f.display,
          sub: [
            if (f.prep.isNotEmpty) f.prep,
            if (f.source == 'custom') 'Your food'
          ].join(' · '),
          meta: _servingMeta(f),
          onTap: () => _pick(f)));
    }
    if (_query.trim().isNotEmpty && foods.isEmpty) {
      children.add(Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Text(
            _offline
                ? 'More food results are available when you’re back online.'
                : (_tab == 2
                    ? 'No saved foods match.'
                    : 'No foods match “${_query.trim()}”.'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: _kGray)),
      ));
    }
    if (_query.trim().isNotEmpty || _tab == 2) {
      children.add(_SettingsRow(Icons.edit_note_rounded, 'Create a custom food',
          'Enter its nutrition yourself', () async {
        final p = await Navigator.of(context)
            .push<_Pick>(_nutRoute(_CustomFoodPage(name: _query.trim())));
        if (p != null && mounted) Navigator.pop(context, p);
      }, divider: false));
    }
    if (_tab == 2 && foods.isEmpty && _query.trim().isEmpty) {
      children.insert(
          0,
          const Padding(
              padding: EdgeInsets.only(top: 24, bottom: 8),
              child: Text('Tap the bookmark on a food to keep it here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: _kGray))));
    }
    if (_loading && _tab == 0) {
      children.add(const Padding(
          padding: EdgeInsets.only(top: 30),
          child: Center(
              child:
                  CircularProgressIndicator(color: _kOrange, strokeWidth: 2))));
    }
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: children);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          bottom: false,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _nutBack(context),
                    Semantics(
                        header: true, child: Text('Search', style: _serif(34))),
                    const SizedBox(height: 12),
                    _searchField(_q, focus: _focus, onChanged: _changed,
                        onClear: () {
                      _q.clear();
                      _changed('');
                    }),
                    const SizedBox(height: 8),
                    _nutTabs(const ['All foods', 'Meals', 'Saved'], _tab,
                        (i) => setState(() => _tab = i)),
                  ]),
            ),
            Expanded(child: _list()),
          ]),
        ),
      );
}

// ---------------- Food details & serving ----------------
class _ServingPage extends StatefulWidget {
  const _ServingPage({required this.food, this.start, this.editing = false});
  final _Food food;
  final _Pick? start;
  final bool editing;
  @override
  State<_ServingPage> createState() => _ServingPageState();
}

class _ServingPageState extends State<_ServingPage> {
  late final List<(String, double)> _units;
  late String _unit;
  late double _gpu;
  late double _amount;
  late final TextEditingController _c;

  @override
  void initState() {
    super.initState();
    final f = widget.food;
    _units = [
      ...f.portions
          .where((p) => p.$2 > 0 && !p.$1.toLowerCase().contains('racc'))
          .take(6),
      ('g', 1),
      ('oz', 28.3495),
    ];
    final s = widget.start;
    if (s != null) {
      _unit = s.unit;
      _gpu = s.gramsPerUnit;
      _amount = s.amount;
    } else {
      final d = f.defaultServing;
      final hasPortion = f.portions.any((p) => p.$1 == d.$1);
      _unit = hasPortion ? d.$1 : 'g';
      _gpu = hasPortion ? d.$2 : 1;
      _amount = hasPortion ? 1 : d.$2;
    }
    if (!_units.any((u) => u.$1 == _unit)) _units.insert(0, (_unit, _gpu));
    _c = TextEditingController(text: _fmtN(_amount, dp: 2));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double get _step => _unit == 'g' ? 10 : (_unit == 'oz' ? 0.5 : 0.5);
  double get _max => _unit == 'g'
      ? math.max(500, (_amount * 2).ceilToDouble())
      : (_unit == 'oz' ? 32 : math.max(6, (_amount * 2).ceilToDouble()));

  void _set(double v, {bool fromField = false}) {
    v = (v * 100).round() / 100;
    if (v < 0) v = 0;
    setState(() => _amount = v);
    if (!fromField) {
      _c.text = _fmtN(v, dp: 2);
      _c.selection = TextSelection.collapsed(offset: _c.text.length);
    }
  }

  void _setUnit((String, double) u) {
    // Keep the same weight when switching units.
    final grams = _amount * _gpu;
    setState(() {
      _unit = u.$1;
      _gpu = u.$2;
    });
    _set(grams / u.$2 >= 0.05 ? grams / u.$2 : 1);
  }

  String _unitLabel(String u) {
    if (u == 'g' || u == 'oz') return u;
    final m = RegExp(r'^([0-9.]+)\s+(.*)$').firstMatch(u);
    if (m == null) return u;
    final n = double.tryParse(m.group(1)!) ?? 1;
    return n == 1 ? m.group(2)! : '× ${m.group(1)} ${m.group(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.food;
    final grams = _amount * _gpu;
    final a = _Amt.of(f, grams);
    final fav = _NutStore.isFav(f.id);
    Widget macro(String l, double? v) => Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l, style: const TextStyle(fontSize: 14, color: _kGray)),
            Text(v == null ? '—' : '${_fmtN(v)} g', style: _serif(26)),
          ]),
        );
    final ok = _amount > 0 && grams <= 5000;
    final mq = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                _nutBack(context,
                    trailing: IconButton(
                        tooltip:
                            fav ? 'Remove from favorites' : 'Add to favorites',
                        onPressed: () async {
                          HapticFeedback.selectionClick();
                          await _NutStore.toggleFav(f);
                          if (mounted) setState(() {});
                        },
                        icon: Icon(fav ? Icons.bookmark : Icons.bookmark_border,
                            color: fav ? _kOrange : _kInk, size: 26))),
                Center(child: _foodPic(f.photoGroup, 170, r: 85)),
                const SizedBox(height: 14),
                Semantics(
                    header: true, child: Text(f.display, style: _serif(32))),
                const SizedBox(height: 2),
                Text(
                    [
                      if (f.prep.isNotEmpty) f.prep,
                      f.source == 'custom'
                          ? 'Your food'
                          : 'USDA FoodData Central',
                    ].join(' · '),
                    style: const TextStyle(fontSize: 15, color: _kGray)),
                const SizedBox(height: 22),
                const Text('Serving size',
                    style: TextStyle(fontSize: 14.5, color: _kGray)),
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _c,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                            RegExp(r'^\d{0,4}([.,]\d{0,2})?'))
                      ],
                      onChanged: (v) => _set(
                          double.tryParse(v.replaceAll(',', '.')) ?? 0,
                          fromField: true),
                      style: _serif(38),
                      decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero),
                    ),
                  ),
                  Expanded(
                    child: PopupMenuButton<(String, double)>(
                      tooltip: 'Unit',
                      color: Colors.white,
                      onSelected: _setUnit,
                      itemBuilder: (_) => [
                        for (final u in _units)
                          PopupMenuItem(
                              value: u,
                              child: Text(u.$1 == 'g'
                                  ? 'grams'
                                  : (u.$1 == 'oz'
                                      ? 'ounces'
                                      : '${u.$1} (${_fmtN(u.$2)} g)'))),
                      ],
                      child: Row(children: [
                        Flexible(
                          child: Text(_unitLabel(_unit),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: _kInk)),
                        ),
                        const Icon(Icons.keyboard_arrow_down, color: _kInk),
                      ]),
                    ),
                  ),
                  IconButton(
                      tooltip: 'Less',
                      onPressed: _amount <= 0
                          ? null
                          : () => _set(math.max(0, _amount - _step)),
                      icon: const Icon(Icons.remove_circle_outline,
                          size: 34, color: _kInk)),
                  IconButton(
                      tooltip: 'More',
                      onPressed: () => _set(_amount + _step),
                      icon: const Icon(Icons.add_circle_outline,
                          size: 34, color: _kInk)),
                ]),
                if (_unit != 'g')
                  Text('${_fmtN(grams)} g',
                      style: const TextStyle(fontSize: 14, color: _kGray)),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                      activeTrackColor: _kOrange,
                      thumbColor: _kOrange,
                      inactiveTrackColor: const Color(0xFFE9E9EC),
                      overlayColor: const Color(0x22FF6500)),
                  child: Slider(
                      value: _amount.clamp(0, _max).toDouble(),
                      min: 0,
                      max: _max,
                      divisions: (_max / (_unit == 'g' ? 5 : 0.25)).round(),
                      label: _fmtN(_amount, dp: 2),
                      onChanged: (v) => _set(v)),
                ),
                const SizedBox(height: 8),
                const Text('Calories',
                    style: TextStyle(fontSize: 14.5, color: _kGray)),
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: a.kcal == null ? '—' : '${a.kcal!.round()}',
                      style: _serif(44)),
                  const TextSpan(
                      text: ' kcal',
                      style: TextStyle(fontSize: 18, color: _kInk)),
                ])),
                const SizedBox(height: 12),
                Row(children: [
                  macro('Protein', a.protein),
                  macro('Carbs', a.carbs),
                  macro('Fat', a.fat)
                ]),
                if ([a.kcal, a.protein, a.carbs, a.fat].contains(null))
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text('— means the source doesn’t report this value.',
                        style: TextStyle(fontSize: 13.5, color: _kGray)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20,
                mq.viewInsets.bottom > 0 ? 10 : mq.padding.bottom + 12),
            child: _Btn(
                widget.editing ? 'Update' : 'Add to meal',
                ok
                    ? () => Navigator.pop(context,
                        _Pick(f, _amount, _unit, _gpu, key: widget.start?.key))
                    : null,
                kind: _BtnKind.orange,
                height: 56),
          ),
        ]),
      ),
    );
  }
}

// ---------------- Your meal ----------------
class _MealBuilderPage extends StatefulWidget {
  const _MealBuilderPage({required this.b});
  final _MealBuild b;
  @override
  State<_MealBuilderPage> createState() => _MealBuilderPageState();
}

class _MealBuilderPageState extends State<_MealBuilderPage>
    with WidgetsBindingObserver {
  _MealBuild get b => widget.b;
  bool _editingName = false;
  late final TextEditingController _name =
      TextEditingController(text: b.displayName);
  bool _saving = false;
  String? _err;

  /// The log's id, fixed for this meal so a retried save never creates a second log.
  late final DocumentReference _doc = b.editingId != null
      ? FirebaseFirestore.instance.collection('food_logs').doc(b.editingId)
      : FirebaseFirestore.instance.collection('food_logs').doc();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.inactive)
      _NutStore.keepDraft(b);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _name.dispose();
    super.dispose();
  }

  void _touch() {
    setState(() {});
    _NutStore.keepDraft(b);
  }

  Future<void> _addFood() async {
    final r = await Navigator.of(context)
        .push<Object>(_nutRoute(_FoodSearchPage(b: b)));
    if (!mounted) return;
    if (r is _Pick) {
      b.items.add(r);
    } else if (r is _MealBuild) {
      b.items.addAll(r.items);
    }
    _touch();
  }

  Future<void> _edit(_Pick p) async {
    final r = await Navigator.of(context).push<_Pick>(
        _nutRoute(_ServingPage(food: p.food, start: p, editing: true)));
    if (r == null || !mounted) return;
    final i = b.items.indexWhere((x) => x.key == p.key);
    if (i >= 0) b.items[i] = r;
    _touch();
  }

  void _remove(_Pick p) {
    final i = b.items.indexOf(p);
    b.items.remove(p);
    _touch();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('${p.food.display} removed'),
          action: SnackBarAction(
              label: 'Undo',
              textColor: _kOrange,
              onPressed: () {
                if (!mounted) return;
                b.items.insert(math.min(i, b.items.length), p);
                _touch();
              })));
  }

  Future<void> _photo() async {
    final bytes = await _captureBytes(context, 'Meal photo');
    if (bytes == null || !mounted) return;
    b.photo = bytes;
    if (!kIsWeb) {
      try {
        final d = await getApplicationDocumentsDirectory();
        final f = File('${d.path}/env_draft_photo.jpg');
        await f.writeAsBytes(bytes, flush: true);
        b.photoFile = f.path;
      } catch (_) {}
    }
    _touch();
  }

  Future<void> _discard() async {
    final ok = await _showEnvSheet<bool>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Discard this meal?'),
            const SizedBox(height: 6),
            const Text('The foods you added will be removed.',
                style: TextStyle(fontSize: 15.5, color: _kGray)),
            const SizedBox(height: 18),
            _Btn('Keep editing', () => Navigator.pop(c, false),
                kind: _BtnKind.orange, height: 54),
            TextButton(
                onPressed: () => Navigator.pop(c, true),
                style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFD32F2F),
                    minimumSize: const Size(44, 50)),
                child: const Text('Discard',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          ]),
      maxHeight: 0.6,
    );
    if (ok != true || !mounted) return;
    await _NutStore.keepDraft(null);
    if (mounted) Navigator.pop(context, 'discarded');
  }

  Future<void> _when() async {
    final r = await _showEnvSheet<DateTime>(
        context, (c) => _MealTimeSheet(initial: b.at),
        maxHeight: 0.8);
    if (r != null && mounted) {
      b.at = r;
      _touch();
    }
  }

  Future<void> _type() async {
    final r = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Meal'),
            for (final t in _kMealTypes)
              _SettingsRow(
                  null, _mealTypeLabel(t), '', () => Navigator.pop(c, t),
                  chevron: false,
                  divider: t != _kMealTypes.last,
                  color: t == b.mealType ? _kOrange : _kInk),
          ]),
      maxHeight: 0.6,
    );
    if (r != null && mounted) {
      b.mealType = r;
      _touch();
    }
  }

  /// Saves locally first (Firestore's on-device queue), then uploads the photo; an offline photo waits in the queue.
  Future<void> _log() async {
    if (_saving || b.items.isEmpty) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _err = 'Please sign in again.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _err = null;
    });
    final me = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final photo = b.photo;
    final doc = {
      ...b.toLog(),
      'client': me,
      'created_by': me,
      'logged_at': Timestamp.fromDate(b.at),
      'image_url': '',
      'image_path': '',
      'image_kind': photo == null ? 'generic' : 'client_photo_pending',
      'image_pending': photo != null,
      'updated_at': FieldValue.serverTimestamp(),
      'revision': FieldValue.increment(1),
      if (b.editingId == null) 'created_at': FieldValue.serverTimestamp(),
    };
    bool synced;
    try {
      synced =
          await _queued(b.editingId == null ? _doc.set(doc) : _doc.update(doc));
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _err = 'Your meal wasn’t saved. Try again.';
        });
      }
      return;
    }
    if (photo != null) await _MediaQ.add(_doc.id, photo);
    if (b.saveAsMeal) await _NutStore.saveMeal(b);
    for (final p in b.items) {
      _FoodCat.extra.putIfAbsent(p.food.id, () => p.food);
    }
    await _NutStore.keepDraft(null);
    if (b.photoFile != null && !kIsWeb) {
      try {
        await File(b.photoFile!).delete();
      } catch (_) {}
    }
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.pop(context, synced ? 'logged' : 'queued');
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    Widget macro(String l, double v) => Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l, style: const TextStyle(fontSize: 14, color: _kGray)),
            Text('${v.round()} g', style: _serif(26)),
          ]),
        );
    return PopScope(
      canPop: true,
      onPopInvoked: (_) => _NutStore.keepDraft(b),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  _nutBack(context,
                      trailing: IconButton(
                          tooltip: 'Discard meal',
                          onPressed: _discard,
                          icon: const Icon(Icons.delete_outline,
                              color: _kInk, size: 26))),
                  Semantics(
                      header: true,
                      child: Text('Your meal', style: _serif(36))),
                  const SizedBox(height: 12),
                  Center(
                    child: b.photo != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Image.memory(b.photo!,
                                height: 190,
                                width: double.infinity,
                                fit: BoxFit.cover))
                        : _foodPic(b.imageKey, 170, r: 85),
                  ),
                  const SizedBox(height: 14),
                  if (_editingName)
                    TextField(
                      controller: _name,
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      maxLength: 60,
                      style: _serif(28),
                      onSubmitted: (_) => setState(() => _editingName = false),
                      onChanged: (v) {
                        b.name = v;
                        b.nameEdited = v.trim().isNotEmpty;
                        _NutStore.keepDraft(b);
                      },
                      decoration: const InputDecoration(
                          counterText: '',
                          isDense: true,
                          enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFFE2E2E6))),
                          focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: _kOrange))),
                    )
                  else
                    Row(children: [
                      Expanded(
                          child: Text(
                              b.displayName.isEmpty
                                  ? 'Name your meal'
                                  : b.displayName,
                              style: _serif(28))),
                      IconButton(
                          tooltip: 'Edit name',
                          onPressed: () => setState(() {
                                _name.text = b.displayName;
                                _editingName = true;
                              }),
                          icon: const Icon(Icons.edit_outlined, color: _kInk)),
                    ]),
                  Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TextButton(
                            onPressed: _type,
                            style: TextButton.styleFrom(
                                foregroundColor: _kGray,
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(44, 36)),
                            child: Text(_mealTypeLabel(b.mealType),
                                style: const TextStyle(fontSize: 15))),
                        const Text(' · ', style: TextStyle(color: _kGray)),
                        TextButton(
                            onPressed: _when,
                            style: TextButton.styleFrom(
                                foregroundColor: _kGray,
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(44, 36)),
                            child: Text(_whenLabel(b.at),
                                style: const TextStyle(fontSize: 15))),
                      ]),
                  const SizedBox(height: 12),
                  const Text('Total calories',
                      style: TextStyle(fontSize: 14.5, color: _kGray)),
                  Text.rich(TextSpan(children: [
                    TextSpan(text: '${b.kcal.round()}', style: _serif(44)),
                    const TextSpan(
                        text: ' kcal',
                        style: TextStyle(fontSize: 18, color: _kInk)),
                  ])),
                  const SizedBox(height: 10),
                  Row(children: [
                    macro('Protein', b.protein),
                    macro('Carbs', b.carbs),
                    macro('Fat', b.fat)
                  ]),
                  if (b.missingNutrients)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                          'Some foods don’t list every value, so totals may be low.',
                          style: TextStyle(fontSize: 13.5, color: _kGray)),
                    ),
                  const SizedBox(height: 18),
                  Text('Ingredients', style: _serif(24)),
                  for (final p in b.items)
                    Dismissible(
                      key: ValueKey(p.key),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => _remove(p),
                      background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 16),
                          child: const Icon(Icons.delete_outline,
                              color: Color(0xFFD32F2F))),
                      child: _FoodRowW(
                          image: _foodPic(p.food.photoGroup, 48),
                          title: p.food.display,
                          meta:
                              '${p.amountLabel} · ${p.amt.kcal == null ? '—' : p.amt.kcal!.round()} kcal',
                          onTap: () => _edit(p),
                          trailing: PopupMenuButton<String>(
                            tooltip: 'More',
                            color: Colors.white,
                            icon: const Icon(Icons.more_horiz, color: _kInk),
                            onSelected: (v) async {
                              if (v == 'edit') _edit(p);
                              if (v == 'remove') _remove(p);
                              if (v == 'replace') {
                                final r = await Navigator.of(context)
                                    .push<Object>(
                                        _nutRoute(_FoodSearchPage(b: b)));
                                if (r is _Pick && mounted) {
                                  final i = b.items.indexOf(p);
                                  if (i >= 0) b.items[i] = r;
                                  _touch();
                                }
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                  value: 'edit', child: Text('Change amount')),
                              PopupMenuItem(
                                  value: 'replace',
                                  child: Text('Replace food')),
                              PopupMenuItem(
                                  value: 'remove',
                                  child: Text('Remove',
                                      style:
                                          TextStyle(color: Color(0xFFD32F2F)))),
                            ],
                          )),
                    ),
                  _SettingsRow(Icons.add, 'Add another food', '', _addFood,
                      chevron: false),
                  _SettingsRow(
                      Icons.photo_camera_outlined,
                      b.photo == null ? 'Add meal photo' : 'Replace meal photo',
                      b.photo == null
                          ? 'Optional. Your coach sees it with the meal.'
                          : '',
                      _photo),
                  Container(
                    constraints: const BoxConstraints(minHeight: 64),
                    child: Row(children: [
                      const Icon(Icons.bookmark_border, color: _kInk, size: 26),
                      const SizedBox(width: 18),
                      const Expanded(
                          child: Text('Save as a reusable meal',
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: _kInk))),
                      Switch.adaptive(
                          value: b.saveAsMeal,
                          activeColor: _kOrange,
                          onChanged: (v) {
                            b.saveAsMeal = v;
                            _touch();
                          }),
                    ]),
                  ),
                  if (_err != null)
                    Text(_err!,
                        style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFD32F2F))),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20,
                  mq.viewInsets.bottom > 0 ? 10 : mq.padding.bottom + 12),
              child: _Btn(
                  _saving
                      ? 'Logging…'
                      : (b.editingId == null ? 'Log meal' : 'Save changes'),
                  _saving || b.items.isEmpty ? null : _log,
                  kind: _BtnKind.orange,
                  height: 56),
            ),
          ]),
        ),
      ),
    );
  }
}

// ---------------- Saved meals & favorites ----------------
class _SavedMealsPage extends StatefulWidget {
  const _SavedMealsPage({required this.b});
  final _MealBuild b;
  @override
  State<_SavedMealsPage> createState() => _SavedMealsPageState();
}

class _SavedMealsPageState extends State<_SavedMealsPage> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _NutStore.rev.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _NutStore.rev.removeListener(_changed);
    super.dispose();
  }

  void _open(Map<String, dynamic> m) {
    final b = _MealBuild(at: widget.b.at, mealType: widget.b.mealType);
    for (final i in (m['ingredients'] as List? ?? const []).whereType<Map>()) {
      final p = _Pick.fromDoc(i);
      if (p != null) b.items.add(p);
    }
    b.name = '${m['name'] ?? ''}';
    b.nameEdited = b.name.isNotEmpty;
    b.logSource = 'saved_meal';
    Navigator.pop(context, b);
  }

  Future<void> _delete(Map<String, dynamic> m) async {
    final ok = await _showEnvSheet<bool>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Delete “${m['name']}”?'),
            const SizedBox(height: 6),
            const Text('Meals you already logged stay as they are.',
                style: TextStyle(fontSize: 15.5, color: _kGray)),
            const SizedBox(height: 18),
            _Btn('Keep meal', () => Navigator.pop(c, false),
                kind: _BtnKind.orange, height: 54),
            TextButton(
                onPressed: () => Navigator.pop(c, true),
                style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFD32F2F),
                    minimumSize: const Size(44, 50)),
                child: const Text('Delete',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          ]),
      maxHeight: 0.6,
    );
    if (ok == true) await _NutStore.deleteSaved('${m['__id']}');
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final meals = _NutStore.saved;
    final favs = _NutStore.favorites.map(_Food.fromSnap).toList();
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _nutBack(context),
                  Semantics(
                      header: true,
                      child: Text('Saved meals', style: _serif(34))),
                  const SizedBox(height: 10),
                  _nutTabs(const ['My meals', 'Favorites'], _tab,
                      (i) => setState(() => _tab = i)),
                ]),
          ),
          Expanded(
            child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                children: [
                  if (_tab == 0) ...[
                    if (meals.isEmpty)
                      const Padding(
                          padding: EdgeInsets.only(top: 28),
                          child: Text(
                              'Build a meal and switch on “Save as a reusable meal” to keep it here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 15, color: _kGray))),
                    for (final m in meals)
                      GestureDetector(
                        onLongPress: () => _delete(m),
                        child: _FoodRowW(
                          image: _foodPic('${m['image_key'] ?? 'meal'}', 60),
                          title: '${m['name'] ?? 'Meal'}',
                          meta:
                              '${((m['calories'] ?? 0) as num).round()} kcal · P ${((m['protein'] ?? 0) as num).round()} g · C ${((m['carbs'] ?? 0) as num).round()} g · F ${((m['fat'] ?? 0) as num).round()} g',
                          onTap: () => _open(m),
                          trailing: PopupMenuButton<String>(
                              tooltip: 'More',
                              color: Colors.white,
                              icon:
                                  const Icon(Icons.chevron_right, color: _kInk),
                              onSelected: (v) =>
                                  v == 'delete' ? _delete(m) : _open(m),
                              itemBuilder: (_) => const [
                                    PopupMenuItem(
                                        value: 'open',
                                        child: Text('Use this meal')),
                                    PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete',
                                            style: TextStyle(
                                                color: Color(0xFFD32F2F)))),
                                  ]),
                        ),
                      ),
                  ] else ...[
                    if (favs.isEmpty)
                      const Padding(
                          padding: EdgeInsets.only(top: 28),
                          child: Text(
                              'Tap the bookmark on a food to keep it here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 15, color: _kGray))),
                    for (final f in favs)
                      _FoodRowW(
                          image: _foodPic(f.photoGroup, 56),
                          title: f.display,
                          sub: f.prep,
                          meta: _servingMeta(f),
                          onTap: () async {
                            final p = await Navigator.of(context)
                                .push<_Pick>(_nutRoute(_ServingPage(food: f)));
                            if (p != null && context.mounted)
                              Navigator.pop(context, p);
                          }),
                  ],
                ]),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, mq.padding.bottom + 12),
            child: _Btn('Create new meal', () {
              final b = _MealBuild(at: widget.b.at, mealType: widget.b.mealType)
                ..saveAsMeal = true;
              Navigator.pop(context, b);
            }, kind: _BtnKind.orange, height: 56),
          ),
        ]),
      ),
    );
  }
}

// ---------------- Custom food ----------------
class _CustomFoodPage extends StatefulWidget {
  const _CustomFoodPage({this.name = ''});
  final String name;
  @override
  State<_CustomFoodPage> createState() => _CustomFoodPageState();
}

class _CustomFoodPageState extends State<_CustomFoodPage> {
  late final _n = TextEditingController(text: widget.name);
  final _k = TextEditingController(),
      _p = TextEditingController(),
      _c = TextEditingController(),
      _f = TextEditingController();
  final _serving = TextEditingController(text: '1 serving');
  final _grams = TextEditingController();
  bool _keep = true;
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    for (final c in [_n, _k, _p, _c, _f, _serving, _grams]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _v(TextEditingController c) {
    final t = c.text.trim().replaceAll(',', '.');
    return t.isEmpty ? null : double.tryParse(t);
  }

  String? get _problem {
    if (_n.text.trim().isEmpty) return 'Give the food a name.';
    for (final (c, l, max) in [
      (_k, 'Calories', 5000.0),
      (_p, 'Protein', 500.0),
      (_c, 'Carbs', 500.0),
      (_f, 'Fat', 500.0)
    ]) {
      if (c.text.trim().isEmpty) continue;
      final v = _v(c);
      if (v == null || v < 0 || v > max)
        return '$l should be a number from 0 to ${max.round()}.';
    }
    if (_grams.text.trim().isNotEmpty &&
        ((_v(_grams) ?? 0) <= 0 || (_v(_grams) ?? 0) > 5000)) {
      return 'Serving weight should be more than 0 g.';
    }
    if (_serving.text.trim().isEmpty)
      return 'Describe one serving, like “1 muffin”.';
    if (_k.text.trim().isEmpty &&
        _p.text.trim().isEmpty &&
        _c.text.trim().isEmpty &&
        _f.text.trim().isEmpty) {
      return 'Enter at least the calories.';
    }
    return null;
  }

  Future<void> _add() async {
    final pr = _problem;
    if (pr != null) {
      setState(() => _err = pr);
      return;
    }
    setState(() => _busy = true);
    // Without a weight, one serving counts as 100 g so amounts still scale; the label stays the client's own.
    final g = _v(_grams) ?? 100;
    final label = _serving.text.trim().startsWith(RegExp(r'\d'))
        ? _serving.text.trim()
        : '1 ${_serving.text.trim()}';
    final f = await _NutStore.addCustom(
        name: _n.text.trim(),
        servingGrams: g,
        servingLabel: label,
        kcal: _v(_k),
        protein: _v(_p),
        carbs: _v(_c),
        fat: _v(_f),
        keep: _keep);
    if (mounted) Navigator.pop(context, _Pick(f, 1, label, g));
  }

  Widget _field(String label, TextEditingController c,
          {bool number = false, String hint = ''}) =>
      Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 14.5, color: _kGray)),
          const SizedBox(height: 4),
          TextField(
            controller: c,
            onChanged: (_) => setState(() => _err = null),
            keyboardType: number
                ? const TextInputType.numberWithOptions(decimal: true)
                : TextInputType.text,
            textCapitalization:
                number ? TextCapitalization.none : TextCapitalization.sentences,
            inputFormatters: number
                ? [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d{0,4}([.,]\d{0,1})?'))
                  ]
                : null,
            style: const TextStyle(fontSize: 17, color: _kInk),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Color(0xFFB8B8BF)),
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E2E6))),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _kOrange)),
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                _nutBack(context),
                Semantics(
                    header: true,
                    child: Text('Add custom food', style: _serif(34))),
                _field('Food name', _n, hint: 'Protein muffin'),
                _field('Calories', _k, number: true),
                Row(children: [
                  Expanded(child: _field('Protein (g)', _p, number: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _field('Carbs (g)', _c, number: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _field('Fat (g)', _f, number: true)),
                ]),
                Row(children: [
                  Expanded(
                      flex: 3,
                      child:
                          _field('Serving size', _serving, hint: '1 muffin')),
                  const SizedBox(width: 10),
                  Expanded(
                      flex: 2,
                      child:
                          _field('Weight (g, optional)', _grams, number: true)),
                ]),
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                      'Leave a value blank if you don’t know it. It won’t be counted as zero.',
                      style: TextStyle(fontSize: 13.5, color: _kGray)),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  const Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Save to my foods',
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: _kInk)),
                          Text('Reuse this food in the future',
                              style: TextStyle(fontSize: 14, color: _kGray)),
                        ]),
                  ),
                  Switch.adaptive(
                      value: _keep,
                      activeColor: _kOrange,
                      onChanged: (v) => setState(() => _keep = v)),
                ]),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20,
                mq.viewInsets.bottom > 0 ? 10 : mq.padding.bottom + 12),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_err != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_err!,
                          style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFD32F2F))),
                    ),
                  _Btn(_busy ? 'Adding…' : 'Add food', _busy ? null : _add,
                      kind: _BtnKind.orange, height: 56),
                ]),
          ),
        ]),
      ),
    );
  }
}

/// Opens Add meal for a day. Returns 'logged', 'queued' (saved on the device) or null.
Future<String?> _openAddMeal(BuildContext context, DateTime day) =>
    Navigator.of(context, rootNavigator: true)
        .push<String>(_nutRoute(_AddMealPage(day: day)));

// ================= Coach messages: full-screen conversation (2026-12-10) =================
// Same `messages` collection and fields as before and as the coach web app (coachRef, clientRef, senderRef, text,
// read, createdAt). New optional `attachments: [{type: image|video, path, w?, h?}]` live in Storage under
// message_media/{clientUid}/. States shown: Sending (still on this device), Sent, Read (the coach opened it).
// No "delivered" or online status: the backend doesn't track them.

/// Coach feedback a message answers. It travels inside the message text, so the coach reads it on the
/// web app too and the `messages` fields stay as they are. This app shows it as a quote.
class _ChatQuote {
  const _ChatQuote(this.kind, this.on, this.text);
  final String kind; // comment | note | feedback
  final String on; // the meal or exercise ('' = none)
  final String text;

  static final _re = RegExp(
      r'^Replying to your (comment|note|feedback)(?: on (.+?))?: “([^”]*)”(?:\n\n([\s\S]*))?$');

  String get label =>
      'Coach ${kind == 'note' ? 'note' : kind}${on.isEmpty ? '' : ' on $on'}';

  static String _clean(String s, int max) {
    final c = s
        .replaceAll(RegExp('[“”]'), '"')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return c.characters.length <= max
        ? c
        : '${c.characters.take(max).toString().trimRight()}…';
  }

  /// Whether this quote was made from that comment, or about that meal or exercise.
  bool quotes(dynamic comment) => _clean('${comment ?? ''}', 240) == text;
  bool isOn(String name) => _clean(name, 60) == on;

  String wrap(String reply) {
    final o = _clean(on, 60);
    return 'Replying to your $kind${o.isEmpty ? '' : ' on $o'}: “${_clean(text, 240)}”${reply.isEmpty ? '' : '\n\n$reply'}';
  }

  /// Splits a message into the quoted feedback (if any) and the reply.
  static (_ChatQuote?, String) split(String s) {
    final m = _re.firstMatch(s);
    return m == null
        ? (null, s)
        : (_ChatQuote(m[1]!, m[2] ?? '', m[3]!), m[4] ?? '');
  }
}

/// "Reply" under a coach's comment.
Widget _replyLink(VoidCallback onTap) => Semantics(
      button: true,
      label: 'Reply to this comment',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: const SizedBox(
          height: 44,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.reply_rounded, size: 20, color: _kInk),
            SizedBox(width: 6),
            Text('Reply',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: _kInk)),
          ]),
        ),
      ),
    );

/// Unsent text per coach, kept while the app runs.
final Map<String, String> _kChatDrafts = {};
final Map<String, Future<String>> _kChatUrls = {};

Future<String> _chatUrl(String path) => _kChatUrls.putIfAbsent(path, () {
      final f = FirebaseStorage.instance.ref(path).getDownloadURL();
      f.catchError((_) {
        _kChatUrls.remove(path);
        return '';
      });
      return f;
    });

class _ChatAttach {
  _ChatAttach(this.bytes, this.video, this.ext);
  final Uint8List bytes;
  final bool video;
  final String ext;
}

/// A message being sent with media, kept so a failed upload can be retried from the conversation.
class _ChatPending {
  _ChatPending(this.id, this.text, this.att, this.at);
  final String id;
  final String text;
  final _ChatAttach att;
  final DateTime at;
  bool failed = false;
}

class _CoachChatPage extends StatefulWidget {
  const _CoachChatPage(
      {required this.coachRef,
      required this.coachName,
      required this.coachPhoto,
      this.quote,
      this.onOpenQuote,
      this.onCoachProfile});
  final DocumentReference coachRef;
  final String coachName, coachPhoto;
  final _ChatQuote? quote; // the comment being answered
  final void Function(_ChatQuote q, DateTime sentAt)? onOpenQuote;
  final VoidCallback? onCoachProfile;
  @override
  State<_CoachChatPage> createState() => _CoachChatPageState();
}

class _CoachChatPageState extends State<_CoachChatPage>
    with WidgetsBindingObserver {
  final _db = FirebaseFirestore.instance;
  late final DocumentReference _me =
      _db.collection('users').doc(FirebaseAuth.instance.currentUser!.uid);
  late final _text =
      TextEditingController(text: _kChatDrafts[widget.coachRef.id] ?? '');
  final _focus = FocusNode();
  final _scroll = ScrollController();
  StreamSubscription? _sub;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _live = [];
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> _older = [];
  final List<_ChatPending> _pending = [];
  _ChatAttach? _att;
  late _ChatQuote? _quote = widget.quote;
  bool _loaded = false,
      _indexed = true,
      _loadingOlder = false,
      _noMore = false,
      _sending = false;
  bool _nearBottom = true, _newBelow = false;
  bool _resumed = true;
  String? _err;
  static const _page = 40;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_onScroll);
    _text.addListener(() {
      _kChatDrafts[widget.coachRef.id] = _text.text;
      setState(() {});
    });
    if (_quote != null) {
      Future.delayed(const Duration(milliseconds: 450), () {
        if (mounted) _focus.requestFocus();
      });
    }
    _listen();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    _resumed = s == AppLifecycleState.resumed;
    if (_resumed) _markRead();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Query<Map<String, dynamic>> get _base =>
      _db.collection('messages').where('clientRef', isEqualTo: _me);

  /// Newest page live. Uses the clientRef + createdAt index; without it, falls back to the whole thread.
  void _listen() {
    _sub?.cancel();
    final q = _indexed
        ? _base.orderBy('createdAt', descending: true).limit(_page)
        : _base;
    _sub = q.snapshots(includeMetadataChanges: true).listen((s) {
      final mine = s.docs
          .where((d) =>
              (d.data()['coachRef'] as DocumentReference?)?.id ==
              widget.coachRef.id)
          .toList();
      final grew = _live.isNotEmpty &&
          mine.isNotEmpty &&
          mine.first.id != _live.first.id;
      setState(() {
        _live = mine;
        _loaded = true;
        if (!_indexed) _noMore = true;
        if (grew && !_nearBottom) _newBelow = true;
      });
      _markRead();
    }, onError: (e) {
      if (_indexed &&
          e is FirebaseException &&
          e.code == 'failed-precondition') {
        _indexed = false;
        _listen();
      } else if (mounted) {
        setState(() {
          _loaded = true;
          _err = 'Messages couldn’t load. Check your connection.';
        });
      }
    });
  }

  Future<void> _loadOlder() async {
    if (!_indexed || _loadingOlder || _noMore || _live.length < _page) return;
    setState(() => _loadingOlder = true);
    try {
      final last = _older.isNotEmpty ? _older.last : _live.last;
      final q = await _base
          .orderBy('createdAt', descending: true)
          .startAfterDocument(last)
          .limit(_page)
          .get();
      final mine = q.docs.where((d) =>
          (d.data()['coachRef'] as DocumentReference?)?.id ==
          widget.coachRef.id);
      setState(() {
        _older.addAll(mine);
        _noMore = q.docs.length < _page;
      });
    } catch (_) {}
    if (mounted) setState(() => _loadingOlder = false);
  }

  void _onScroll() {
    // The list is reversed: offset 0 is the newest message.
    final near = _scroll.offset < 120;
    if (near != _nearBottom) setState(() => _nearBottom = near);
    if (near && _newBelow) setState(() => _newBelow = false);
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300)
      _loadOlder();
  }

  /// Marks the coach's messages read once they are on screen (this page open and the app in front).
  void _markRead() {
    if (!_resumed || !mounted) return;
    for (final d in _live) {
      final m = d.data();
      final s = m['senderRef'];
      if (s is DocumentReference &&
          s.id != _me.id &&
          m['read'] != true &&
          !d.metadata.hasPendingWrites) {
        d.reference.update({'read': true}).catchError((_) {});
      }
    }
  }

  Future<void> _pick({required bool camera}) async {
    _focus.unfocus();
    try {
      if (camera) {
        final b = await _cameraBytes(context);
        if (b != null && mounted)
          setState(() => _att = _ChatAttach(b, false, 'jpg'));
        return;
      }
      final x = await ImagePicker()
          .pickMedia(imageQuality: 85, maxWidth: 2000, maxHeight: 2000);
      if (x == null || !mounted) return;
      final n = x.name.toLowerCase();
      final video = n.endsWith('.mp4') ||
          n.endsWith('.mov') ||
          n.endsWith('.m4v') ||
          (x.mimeType ?? '').startsWith('video');
      final bytes = await x.readAsBytes();
      final limit = video ? 100 * 1024 * 1024 : 10 * 1024 * 1024;
      if (bytes.length > limit) {
        if (mounted) {
          _envBanner(context, 'error',
              video ? 'That video is too large' : 'That photo is too large',
              message: video
                  ? 'Choose a video under 100 MB.'
                  : 'Choose a photo under 10 MB.');
        }
        return;
      }
      setState(() => _att = _ChatAttach(
          bytes, video, video ? (n.endsWith('.mov') ? 'mov' : 'mp4') : 'jpg'));
    } catch (_) {
      if (mounted) {
        _envBanner(context, 'error', 'Couldn’t open your photos',
            message: 'Check Envision’s permissions in Settings.');
      }
    }
  }

  Future<void> _send() async {
    final typed = _text.text.trim();
    final att = _att;
    if ((typed.isEmpty && att == null) || _sending) return;
    final quote = _quote;
    final text = quote == null ? typed : quote.wrap(typed);
    _quote = null;
    HapticFeedback.lightImpact();
    final ref =
        _db.collection('messages').doc(); // stable id: retries never duplicate
    if (att == null) {
      _text.clear();
      _kChatDrafts.remove(widget.coachRef.id);
      // Text goes through Firestore's own queue: offline it shows as Sending and goes out when back online.
      ref.set({
        'coachRef': widget.coachRef,
        'clientRef': _me,
        'senderRef': _me,
        'text': text,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
        'clientCreatedAt': Timestamp.now(),
      }).catchError((e) {
        if (mounted) {
          _text.text = typed;
          _quote = quote;
          setState(() => _err =
              e is FirebaseException && e.code == 'permission-denied'
                  ? 'You can’t message this coach anymore.'
                  : 'Your message wasn’t sent. Try again.');
        }
      });
      _jumpToLatest();
      return;
    }
    final p = _ChatPending(ref.id, text, att, DateTime.now());
    setState(() {
      _pending.add(p);
      _att = null;
      _text.clear();
    });
    _kChatDrafts.remove(widget.coachRef.id);
    _jumpToLatest();
    await _upload(p);
  }

  Future<void> _upload(_ChatPending p) async {
    setState(() => p.failed = false);
    final uid = _me.id;
    final path = 'message_media/$uid/${p.id}.${p.att.ext}';
    try {
      await FirebaseStorage.instance
          .ref(path)
          .putData(
              p.att.bytes,
              SettableMetadata(
                  contentType: p.att.video
                      ? (p.att.ext == 'mov' ? 'video/quicktime' : 'video/mp4')
                      : 'image/jpeg',
                  cacheControl: 'private, max-age=31536000'))
          .timeout(Duration(seconds: p.att.video ? 300 : 60));
      await _db.collection('messages').doc(p.id).set({
        'coachRef': widget.coachRef,
        'clientRef': _me,
        'senderRef': _me,
        'text': p.text,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
        'clientCreatedAt': Timestamp.fromDate(p.at),
        'attachments': [
          {'type': p.att.video ? 'video' : 'image', 'path': path}
        ],
      }).timeout(const Duration(seconds: 20));
      if (mounted) setState(() => _pending.remove(p));
    } catch (_) {
      if (mounted) setState(() => p.failed = true);
    }
  }

  void _jumpToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(0,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
    setState(() => _newBelow = false);
  }

  DateTime _at(Map<String, dynamic> m) {
    final c = m['createdAt'] ?? m['clientCreatedAt'];
    return c is Timestamp ? c.toDate() : DateTime.now();
  }

  String _dayLabelChat(DateTime d) {
    final now = DateTime.now();
    final t = DateTime(now.year, now.month, now.day);
    final x = DateTime(d.year, d.month, d.day);
    if (x == t) return 'Today';
    if (x == t.subtract(const Duration(days: 1))) return 'Yesterday';
    const months = [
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
    return '${months[d.month - 1]} ${d.day}${d.year != now.year ? ', ${d.year}' : ''}';
  }

  Widget _avatar(double s) => GestureDetector(
        onTap: widget.onCoachProfile,
        child: _ProfileAvatar(
            url: widget.coachPhoto, name: widget.coachName, size: s),
      );

  /// The quoted feedback: a thin bar, what it was about, and the comment.
  Widget _quoteBlock(_ChatQuote q, Color c, {int maxLines = 5}) => Container(
        padding: const EdgeInsets.only(left: 10),
        decoration: BoxDecoration(
            border:
                Border(left: BorderSide(color: c.withAlpha(150), width: 3))),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(q.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700, color: c)),
              const SizedBox(height: 2),
              Text(q.text,
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, height: 1.3, color: c)),
            ]),
      );

  void _openQuote(_ChatQuote q, DateTime? at) {
    _focus.unfocus();
    HapticFeedback.selectionClick();
    widget.onOpenQuote!(q, at ?? DateTime.now());
  }

  Widget _withQuote(String text, Color c, DateTime? at) {
    final (q, reply) = _ChatQuote.split(text);
    if (q == null) return _textWithLinks(text, c);
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.onOpenQuote == null)
            _quoteBlock(q, c)
          else
            Semantics(
              button: true,
              label: '${q.label}: ${q.text}. Open',
              excludeSemantics: true,
              onTap: () => _openQuote(q, at),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _openQuote(q, at),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(child: _quoteBlock(q, c)),
                    const SizedBox(width: 6),
                    Icon(Icons.chevron_right_rounded, size: 22, color: c),
                  ]),
                ),
              ),
            ),
          if (reply.isNotEmpty) const SizedBox(height: 8),
          if (reply.isNotEmpty) _textWithLinks(reply, c),
        ]);
  }

  Widget _textWithLinks(String t, Color c) {
    final re = RegExp(r'(https?://[^\s]+)');
    final spans = <InlineSpan>[];
    var i = 0;
    for (final m in re.allMatches(t)) {
      if (m.start > i) spans.add(TextSpan(text: t.substring(i, m.start)));
      final url = m.group(0)!;
      spans.add(TextSpan(
          text: url,
          style: const TextStyle(decoration: TextDecoration.underline),
          recognizer: TapGestureRecognizer()
            ..onTap = () => launchUrl(Uri.parse(url),
                mode: LaunchMode.externalApplication)));
      i = m.end;
    }
    if (i < t.length) spans.add(TextSpan(text: t.substring(i)));
    return Text.rich(TextSpan(children: spans),
        style: TextStyle(fontSize: 16.5, height: 1.35, color: c));
  }

  Widget _media(Map a, bool mine, {Uint8List? local}) {
    final video = a['type'] == 'video';
    final w = MediaQuery.of(context).size.width * 0.62;
    Widget frame(Widget child) => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child:
            SizedBox(width: w, height: w * (video ? 0.62 : 1.1), child: child));
    if (local != null) {
      return frame(video
          ? const ColoredBox(
              color: Color(0xFF161618),
              child: Center(
                  child: Icon(Icons.videocam_outlined,
                      color: Colors.white, size: 34)))
          : Image.memory(local, fit: BoxFit.cover));
    }
    final path = '${a['path'] ?? ''}';
    return FutureBuilder<String>(
      future: _chatUrl(path),
      builder: (c, s) {
        final url = s.data ?? '';
        if (url.isEmpty)
          return frame(const ColoredBox(color: Color(0xFFF2F2F4)));
        if (video) {
          return GestureDetector(
            onTap: () => Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                    builder: (_) =>
                        _VideoPlayerPage(url: url, title: 'Video'))),
            child: frame(const ColoredBox(
                color: Color(0xFF161618),
                child: Center(
                    child: Icon(Icons.play_circle_fill_rounded,
                        color: Colors.white, size: 54)))),
          );
        }
        return GestureDetector(
          onTap: () => showDialog(
              context: context,
              barrierColor: Colors.black,
              builder: (d) => GestureDetector(
                  onTap: () => Navigator.pop(d),
                  child: InteractiveViewer(child: Image.network(url)))),
          child: frame(Image.network(url,
              fit: BoxFit.cover, cacheWidth: (w * 3).round())),
        );
      },
    );
  }

  Widget _bubble({
    required bool mine,
    required String text,
    List attachments = const [],
    Uint8List? localMedia,
    bool localVideo = false,
    required bool firstOfGroup,
    required bool lastOfGroup,
    String? footer,
    Widget? trailing,
    DateTime? at,
  }) {
    final r = const Radius.circular(20), s = const Radius.circular(6);
    final radius = BorderRadius.only(
        topLeft: !mine && !firstOfGroup ? s : r,
        bottomLeft: !mine && !lastOfGroup ? s : r,
        topRight: mine && !firstOfGroup ? s : r,
        bottomRight: mine && !lastOfGroup ? s : r);
    final maxW = MediaQuery.of(context).size.width * 0.74;
    return Padding(
      padding: EdgeInsets.only(top: firstOfGroup ? 10 : 2),
      child: Column(
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Row(
                mainAxisAlignment:
                    mine ? MainAxisAlignment.end : MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (!mine)
                    SizedBox(
                        width: 40, child: lastOfGroup ? _avatar(34) : null),
                  if (!mine) const SizedBox(width: 6),
                  Flexible(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxW),
                      child: Column(
                          crossAxisAlignment: mine
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            for (final a in attachments.whereType<Map>())
                              Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: _media(a, mine)),
                            if (localMedia != null)
                              Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: _media({
                                    'type': localVideo ? 'video' : 'image'
                                  }, mine, local: localMedia)),
                            if (text.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 15, vertical: 10),
                                decoration: BoxDecoration(
                                    color: mine
                                        ? _kOrange
                                        : const Color(0xFFF2F2F4),
                                    borderRadius: radius),
                                child: _withQuote(
                                    text, mine ? Colors.white : _kInk, at),
                              ),
                          ]),
                    ),
                  ),
                  if (trailing != null) trailing,
                ]),
            if (footer != null)
              Padding(
                padding: EdgeInsets.only(top: 4, left: mine ? 0 : 52),
                child: Text(footer,
                    style: const TextStyle(fontSize: 13, color: _kGray)),
              ),
          ]),
    );
  }

  List<Widget> _rows() {
    final all = [
      ..._live,
      ..._older.where((o) => !_live.any((l) => l.id == o.id))
    ];
    final msgs = all.map((d) => (d, d.data())).toList()
      ..sort((a, b) => _at(b.$2).compareTo(_at(a.$2))); // newest first
    final out = <Widget>[];
    for (final p in _pending.reversed) {
      out.add(_bubble(
        mine: true,
        text: p.text,
        localMedia: p.att.bytes,
        localVideo: p.att.video,
        firstOfGroup: true,
        lastOfGroup: true,
        footer: p.failed ? 'Not sent' : 'Sending…',
        trailing: p.failed
            ? IconButton(
                tooltip: 'Retry',
                onPressed: () => _upload(p),
                icon:
                    const Icon(Icons.refresh_rounded, color: Color(0xFFD32F2F)))
            : null,
      ));
    }
    String? lastMineFooterId;
    for (final (d, m) in msgs) {
      if ((m['senderRef'] as DocumentReference?)?.id == _me.id) {
        lastMineFooterId = d.id;
        break;
      }
    }
    for (var i = 0; i < msgs.length; i++) {
      final (d, m) = msgs[i];
      final mine = (m['senderRef'] as DocumentReference?)?.id == _me.id;
      final at = _at(m);
      bool same(int j) {
        if (j < 0 || j >= msgs.length) return false;
        final o = msgs[j].$2;
        final om = (o['senderRef'] as DocumentReference?)?.id == _me.id;
        final ot = _at(o);
        return om == mine &&
            ot.difference(at).inMinutes.abs() < 5 &&
            DateUtils.isSameDay(ot, at);
      }

      final newerSame = same(i - 1), olderSame = same(i + 1);
      String? footer;
      if (!newerSame) {
        footer = _hmLabel(at);
        if (mine && d.id == lastMineFooterId) {
          footer += d.metadata.hasPendingWrites
              ? ' · Sending…'
              : (m['read'] == true ? ' · Read' : ' · Sent');
        }
      }
      out.add(_bubble(
        mine: mine,
        text: '${m['text'] ?? ''}',
        attachments:
            m['attachments'] is List ? m['attachments'] as List : const [],
        firstOfGroup: !olderSame,
        lastOfGroup: !newerSame,
        footer: footer,
        at: at,
      ));
      final next = i + 1 < msgs.length ? _at(msgs[i + 1].$2) : null;
      if (next == null || !DateUtils.isSameDay(next, at)) {
        out.add(Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 4),
          child: Center(
              child: Text(_dayLabelChat(at),
                  style: const TextStyle(fontSize: 14, color: _kGray))),
        ));
      }
    }
    if (_loadingOlder) {
      out.add(const Padding(
          padding: EdgeInsets.all(12),
          child: Center(
              child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: _kOrange)))));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.coachName.isEmpty ? 'Your coach' : widget.coachName;
    final rows = _loaded ? _rows() : const <Widget>[];
    final canSend = _text.text.trim().isNotEmpty || _att != null;
    final mq = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
            child: Row(children: [
              IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: _kInk, size: 24)),
              Expanded(
                child: Semantics(
                  button: widget.onCoachProfile != null,
                  label: '$name, your coach',
                  excludeSemantics: true,
                  onTap: widget.onCoachProfile,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onCoachProfile,
                    child: Row(children: [
                      _ProfileAvatar(
                          url: widget.coachPhoto,
                          name: widget.coachName,
                          size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                      color: _kInk)),
                              const Text('Your coach',
                                  style:
                                      TextStyle(fontSize: 14.5, color: _kGray)),
                            ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => _focus.unfocus(),
              child: !_loaded
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: _kOrange, strokeWidth: 2))
                  : rows.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 36),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _ProfileAvatar(
                                      url: widget.coachPhoto,
                                      name: widget.coachName,
                                      size: 64),
                                  const SizedBox(height: 14),
                                  Text('Start a conversation',
                                      style: _serif(26),
                                      textAlign: TextAlign.center),
                                  const SizedBox(height: 6),
                                  Text(
                                      _err ??
                                          'Ask your coach a question, share an update, or talk about your training.',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontSize: 15.5,
                                          height: 1.4,
                                          color: _kGray)),
                                ]),
                          ),
                        )
                      : Stack(children: [
                          ListView(
                            controller: _scroll,
                            reverse: true,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.fromLTRB(14, 8, 16, 12),
                            children: rows,
                          ),
                          if (_newBelow)
                            Positioned(
                              bottom: 10,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Semantics(
                                  button: true,
                                  label: 'New messages. Jump to latest',
                                  child: GestureDetector(
                                    onTap: _jumpToLatest,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                      decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          boxShadow: const [
                                            BoxShadow(
                                                color: Color(0x22000000),
                                                blurRadius: 10)
                                          ]),
                                      child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text('New messages',
                                                style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight:
                                                        FontWeight.w600)),
                                            Icon(Icons.arrow_downward_rounded,
                                                size: 18),
                                          ]),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ]),
            ),
          ),
          if (_err != null && rows.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Text(_err!,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFD32F2F))),
            ),
          if (_quote != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 4, 4),
              child: Row(children: [
                Expanded(child: _quoteBlock(_quote!, _kInk, maxLines: 2)),
                IconButton(
                    tooltip: 'Remove the quoted comment',
                    onPressed: () => setState(() => _quote = null),
                    icon: const Icon(Icons.close, color: _kGray, size: 22)),
              ]),
            ),
          if (_att != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
              child: Row(children: [
                Stack(clipBehavior: Clip.none, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                        width: 72,
                        height: 72,
                        child: _att!.video
                            ? const ColoredBox(
                                color: Color(0xFF161618),
                                child: Icon(Icons.videocam_outlined,
                                    color: Colors.white))
                            : Image.memory(_att!.bytes, fit: BoxFit.cover)),
                  ),
                  Positioned(
                    top: -10,
                    right: -10,
                    child: IconButton(
                        tooltip: 'Remove attachment',
                        onPressed: () => setState(() => _att = null),
                        icon: const Icon(Icons.cancel, color: _kInk, size: 24)),
                  ),
                ]),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                      _att!.video
                          ? 'Video ready to send'
                          : 'Photo ready to send',
                      style: const TextStyle(fontSize: 14.5, color: _kGray)),
                ),
              ]),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                8, 6, 12, mq.viewInsets.bottom > 0 ? 8 : mq.padding.bottom + 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              IconButton(
                  tooltip: 'Take a photo',
                  onPressed: () => _pick(camera: true),
                  icon: const Icon(Icons.photo_camera_outlined,
                      color: _kInk, size: 28)),
              IconButton(
                  tooltip: 'Choose a photo or video',
                  onPressed: () => _pick(camera: false),
                  icon:
                      const Icon(Icons.photo_outlined, color: _kInk, size: 28)),
              const SizedBox(width: 4),
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFE2E2E6))),
                  child: TextField(
                    controller: _text,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    keyboardType: TextInputType.multiline,
                    style: const TextStyle(fontSize: 16.5, color: _kInk),
                    decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: _quote == null
                            ? 'Message your coach…'
                            : 'Write a reply…',
                        hintStyle: const TextStyle(color: _kGray),
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 13)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                enabled: canSend,
                label: 'Send',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: canSend ? _send : null,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: canSend ? 1 : 0.4,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                          color: _kOrange, shape: BoxShape.circle),
                      child: const Icon(Icons.send_rounded,
                          color: Colors.white, size: 22),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ================= Nutrition expansion: rules without UI (2026-12-14) =================
// Hydration, nutrient totals, supplements and the calorie estimate. One record per thing that happened:
//  - plain water            -> hydration_logs
//  - any other drink        -> its food_logs entry, whose ingredient carries drink_ml (never a second record)
//  - supplement taken       -> supplement_logs/{supplement}_{day}_{slot}; one with calories also writes the linked
//                              food_logs/supp_{same id}, so every calorie total in both apps already includes it once

const double _kMlPerOz = 29.5735;
const double _kMaxWaterMl = 5000;

String _ymd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// "24 oz" or "710 ml".
String _volLabel(num ml, bool metric) => metric
    ? '${_fmtThousands(ml.round())} ml'
    : '${_fmtN(ml / _kMlPerOz, dp: 0)} oz';

/// 5, 2.5, 0.25: no trailing zeros.
String _fmtAmt(double v) =>
    v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

String _fmtThousands(int v) => v
    .toString()
    .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

/// Millilitres of hydration in an amount of this food, or null when it isn't a drink. Alcohol, powders and
/// concentrates never count. Drinks weigh close to 1 g per ml, which is precise enough here.
double? _drinkMl(_Food f, double grams) {
  final n = f.name.toLowerCase();
  if (f.source == 'custom') {
    return RegExp(r'\b(fl\.? ?oz|ml|milliliters?)\b')
            .hasMatch(f.basisLabel.toLowerCase())
        ? grams
        : null;
  }
  final zeroProof = n.contains('non-alcoholic') || n.contains('nonalcoholic');
  if (!zeroProof &&
      RegExp(r'alcohol|\b(beer|malt liquor|wine|liqueur|sake|daiquiri|pina colada|martini|whiskey|vodka|rum|gin)\b')
          .hasMatch(n)) return null;
  // "Orange juice from concentrate" is a drink; "frozen concentrate, undiluted" is not.
  final made = RegExp(
          r'\b(prepared with|reconstituted|diluted with|ready-to-drink|ready to drink|from concentrate)\b')
      .hasMatch(n);
  if (!made &&
      RegExp(r'\b(powder|powdered|dry|dried|mix|instant|unprepared|undiluted|concentrate|evaporated|condensed)\b')
          .hasMatch(n)) return null;
  final head = n.split(',').first.trim();
  final milk = head == 'milk' ||
      RegExp(r'\b(soymilk|(oat|almond|soy|rice|coconut|cashew) milk)\b')
              .hasMatch(n) &&
          !n.contains('coconut milk, canned');
  final drink = f.category == 'Beverages' ||
      (milk &&
          const {
            'Dairy and Egg Products',
            'Legumes and Legume Products',
            'Beverages'
          }.contains(f.category)) ||
      (RegExp(r'\bjuice\b').hasMatch(head) &&
          RegExp(r'Juices|Vegetables').hasMatch(f.category));
  return drink ? grams : null;
}

double _mealDrinkMl(Map<String, dynamic> m) {
  final s = m['servings'] is num && (m['servings'] as num) > 0
      ? (m['servings'] as num).toDouble()
      : 1.0;
  var t = 0.0;
  for (final i in (m['ingredients'] as List? ?? const []).whereType<Map>()) {
    if (i['drink_ml'] is num && (i['drink_ml'] as num) > 0)
      t += (i['drink_ml'] as num) * s;
  }
  return t;
}

/// The day a log belongs to: the day saved with it, else its time on this phone.
String _logYmd(Map<String, dynamic> m, [String field = 'logged_at']) {
  final d = m['local_date'];
  if (d is String && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d)) return d;
  final t = m[field];
  return t is Timestamp ? _ymd(t.toDate()) : '';
}

class _Hydration {
  const _Hydration(this.water, this.drinks);
  final double water, drinks;
  double get total => water + drinks;
  static _Hydration of(String day, List<Map<String, dynamic>> waterLogs,
      List<Map<String, dynamic>> foodLogs) {
    var w = 0.0, d = 0.0;
    for (final l in waterLogs) {
      if (_logYmd(l) == day && l['amount_ml'] is num)
        w += l['amount_ml'] as num;
    }
    for (final f in foodLogs) {
      if (_logYmd(f) == day) d += _mealDrinkMl(f);
    }
    return _Hydration(w, d);
  }
}

// ---- nutrients ----
enum _NGoal { target, limit, none }

class _Nutrient {
  const _Nutrient(this.key, this.label, this.unit, this.group,
      [this.kind = _NGoal.none, this.dv]);
  final String key, label, unit, group;
  final _NGoal kind;

  /// FDA Daily Value for adults and children 4+ (21 CFR 101.9), used as a general reference only.
  final double? dv;
}

const List<_Nutrient> _kNutrients = [
  _Nutrient('sat_fat', 'Saturated fat', 'g', 'Fats', _NGoal.limit, 20),
  _Nutrient('trans_fat', 'Trans fat', 'g', 'Fats'),
  _Nutrient('mono_fat', 'Monounsaturated fat', 'g', 'Fats'),
  _Nutrient('poly_fat', 'Polyunsaturated fat', 'g', 'Fats'),
  _Nutrient('cholesterol', 'Cholesterol', 'mg', 'Fats', _NGoal.limit, 300),
  _Nutrient(
      'fiber', 'Fiber', 'g', 'Carbohydrates and sugars', _NGoal.target, 28),
  _Nutrient('sugar', 'Total sugar', 'g', 'Carbohydrates and sugars'),
  _Nutrient('added_sugar', 'Added sugar', 'g', 'Carbohydrates and sugars',
      _NGoal.limit, 50),
  _Nutrient('sodium', 'Sodium', 'mg', 'Minerals', _NGoal.limit, 2300),
  _Nutrient('potassium', 'Potassium', 'mg', 'Minerals', _NGoal.target, 4700),
  _Nutrient('calcium', 'Calcium', 'mg', 'Minerals', _NGoal.target, 1300),
  _Nutrient('iron', 'Iron', 'mg', 'Minerals', _NGoal.target, 18),
  _Nutrient('magnesium', 'Magnesium', 'mg', 'Minerals', _NGoal.target, 420),
  _Nutrient('zinc', 'Zinc', 'mg', 'Minerals', _NGoal.target, 11),
  _Nutrient('vitamin_a', 'Vitamin A', 'µg', 'Vitamins', _NGoal.target, 900),
  _Nutrient('vitamin_c', 'Vitamin C', 'mg', 'Vitamins', _NGoal.target, 90),
  _Nutrient('vitamin_d', 'Vitamin D', 'µg', 'Vitamins', _NGoal.target, 20),
  _Nutrient('vitamin_e', 'Vitamin E', 'mg', 'Vitamins', _NGoal.target, 15),
  _Nutrient('vitamin_b6', 'Vitamin B6', 'mg', 'Vitamins', _NGoal.target, 1.7),
  _Nutrient('vitamin_b12', 'Vitamin B12', 'µg', 'Vitamins', _NGoal.target, 2.4),
  _Nutrient('folate', 'Folate', 'µg', 'Vitamins', _NGoal.target, 400),
];
const _kNutrientGroups = [
  'Fats',
  'Carbohydrates and sugars',
  'Vitamins',
  'Minerals'
];

/// USDA vitamins, minerals and fat types per 100 g, from a companion to the food list (food-library/nutrients.json).
class _Micro {
  static Map<String, int> _col = {};
  static Map<String, List> _rows = {};
  static bool get ready => _rows.isNotEmpty;

  /// Null when USDA doesn't report it for this food.
  static double? of(String id, String key) {
    final r = _rows[id], c = _col[key];
    if (r == null || c == null || c >= r.length) return null;
    final v = r[c];
    return v is num ? v.toDouble() : null;
  }

  static void ingest(String raw) {
    final d = jsonDecode(raw) as Map;
    _col = {for (final (i, k) in (d['keys'] as List).indexed) '$k': i};
    _rows = {
      for (final e in (d['foods'] as Map).entries) '${e.key}': e.value as List
    };
  }

  static Future<void>? _loading;

  /// Stored on the phone after the first download, so the page works offline.
  static Future<void> load() => ready
      ? Future.value()
      : _loading ??= _load().whenComplete(() => _loading = null);

  static Future<void> _load() async {
    File? f;
    if (!kIsWeb) {
      try {
        f = File(
            '${(await getApplicationDocumentsDirectory()).path}/envision_nutrients_v1.json');
        if (await f.exists()) {
          ingest(await f.readAsString());
          return;
        }
      } catch (_) {}
    }
    final r = await http
        .get(Uri.parse('$_kWebBase/food-library/nutrients.json'))
        .timeout(const Duration(seconds: 25));
    if (r.statusCode != 200) throw Exception('nutrients ${r.statusCode}');
    final raw = utf8.decode(r.bodyBytes);
    ingest(raw);
    try {
      await f?.writeAsString(raw, flush: true);
    } catch (_) {}
  }
}

/// Amount of one nutrient on a day, and how much of the day's calories the foods reporting it cover (0-100).
class _NSum {
  double value = 0;
  double kcal = 0;
  bool known = false;
  int coverage = 0;
}

/// Adds up nutrients for a day. A food that doesn't report a nutrient leaves it unknown: it is never counted as zero.
Map<String, _NSum> _dayNutrients(List<Map<String, dynamic>> meals,
    List<Map<String, dynamic>> supplementLogs) {
  final out = {for (final n in _kNutrients) n.key: _NSum()};
  var dayKcal = 0.0;
  for (final m in meals) {
    dayKcal += m['calories'] is num ? (m['calories'] as num).toDouble() : 0;
    // A supplement's food entry only carries its calories; its vitamins come from supplement_logs below.
    if (m['nutrition_overridden'] == true || m['log_source'] == 'supplement')
      continue;
    final s = m['servings'] is num && (m['servings'] as num) > 0
        ? (m['servings'] as num).toDouble()
        : 1.0;
    for (final i in (m['ingredients'] as List? ?? const []).whereType<Map>()) {
      final g = i['grams'] is num ? (i['grams'] as num).toDouble() : null;
      if (g == null) continue;
      final own = i['per100g'] is Map ? i['per100g'] as Map : const {};
      final id = '${i['usda_id'] ?? i['food_id'] ?? ''}';
      final cat = _FoodCat.byId(id)?.per100g ?? const <String, double?>{};
      final kcal = i['calories'] is num ? (i['calories'] as num) * s : 0.0;
      for (final n in _kNutrients) {
        final v = own[n.key] is num
            ? (own[n.key] as num).toDouble()
            : cat[n.key] ?? _Micro.of(id, n.key);
        if (v == null) continue;
        out[n.key]!
          ..known = true
          ..value += v * g / 100 * s
          ..kcal += kcal;
      }
    }
  }
  for (final l in supplementLogs) {
    final ns = l['nutrients'];
    if (ns is! Map) continue;
    for (final n in _kNutrients) {
      if (ns[n.key] is num) {
        out[n.key]!
          ..known = true
          ..value += (ns[n.key] as num).toDouble();
      }
    }
  }
  for (final s in out.values) {
    s.coverage =
        dayKcal > 0 ? math.min(100, (s.kcal / dayKcal * 100).round()) : 0;
  }
  return out;
}

// ---- supplements ----
/// Doses of a supplement on a day: its times of day, or one dose at any time. Empty when it isn't planned that day.
List<String> _supplementSlots(Map<String, dynamic> s, DateTime day) {
  if (s['as_needed'] == true || s['archived'] == true) return const [];
  final days = (s['days'] as List? ?? const [])
      .whereType<num>()
      .map((e) => e.toInt())
      .toSet();
  if (days.isNotEmpty && !days.contains(day.weekday)) return const [];
  final times = (s['times'] as List? ?? const [])
      .whereType<String>()
      .where((t) => RegExp(r'^\d{2}:\d{2}$').hasMatch(t))
      .toList()
    ..sort();
  return times.isEmpty ? const ['any'] : times;
}

/// Fixed per supplement, day and dose, so a double tap or a retry can't record it twice.
String _supplementLogId(String supplementId, DateTime day, String slot) =>
    '${supplementId}_${_ymd(day)}_${slot.replaceAll(':', '')}';

String _slotLabel(String slot) {
  if (slot == 'any') return 'Any time';
  final p = slot.split(':');
  return _hmLabel(DateTime(2026, 1, 1, int.parse(p[0]), int.parse(p[1])));
}

bool _supplementHasEnergy(Map<String, dynamic> s) {
  final n = s['nutrients'];
  return n is Map &&
      ['kcal', 'protein', 'carbs', 'fat']
          .any((k) => n[k] is num && (n[k] as num) > 0);
}

// ---- calorie estimate ----
/// Estimated daily calories for adults: Mifflin-St Jeor resting energy x activity, then a modest change for the goal.
///  - losing: 20% below maintenance, at most 500 kcal, and never below resting energy or 1,200 / 1,500 kcal
///  - no automatic target under 18, or when the person says pregnancy, an eating disorder or a condition applies
///  - no deficit when the person is already underweight (BMI under 18.5)
enum _EGoal { lose, maintain, gain, muscle, perform }

const Map<_EGoal, String> _kEGoalLabel = {
  _EGoal.lose: 'Lose weight',
  _EGoal.maintain: 'Maintain weight',
  _EGoal.gain: 'Gain weight',
  _EGoal.muscle: 'Build muscle',
  _EGoal.perform: 'Improve performance',
};
const List<(double, String, String)> _kActivity = [
  (1.2, 'Mostly sitting', 'Little or no exercise'),
  (1.375, 'Lightly active', 'Light exercise 1 to 3 days a week'),
  (1.55, 'Active', 'Exercise 3 to 5 days a week'),
  (1.725, 'Very active', 'Hard exercise 6 to 7 days a week'),
];

class _Estimate {
  const _Estimate(
      {this.bmr = 0,
      this.maintenance = 0,
      this.target = 0,
      this.protein = 0,
      this.carbs = 0,
      this.fat = 0,
      this.goal = _EGoal.maintain,
      this.note = '',
      this.blocked = ''});
  final int bmr, maintenance, target, protein, carbs, fat;

  /// The goal actually used (a deficit can be turned into maintenance for safety).
  final _EGoal goal;
  final String note;

  /// Why no target is given. Empty when there is one.
  final String blocked;

  /// Rough change per week in kg from the calorie difference (about 7,700 kcal per kg).
  double get weeklyKg => (target - maintenance) * 7 / 7700;

  static _Estimate of({
    required int age,
    required double cm,
    required double kg,

    /// 'male', 'female', or anything else for the midpoint of the two formulas.
    required String sex,
    required double activity,
    required _EGoal goal,
    bool needsGuidance = false,
  }) {
    if (age < 18) {
      return const _Estimate(
          blocked:
              'We don’t estimate calorie targets for anyone under 18. Ask your coach, a parent or a doctor for guidance.');
    }
    if (needsGuidance) {
      return const _Estimate(
          blocked:
              'An automatic target isn’t right for your situation. Your doctor or a registered dietitian can set one with you, and you can enter it here.');
    }
    final bmr = 10 * kg +
        6.25 * cm -
        5 * age +
        (sex == 'male' ? 5 : (sex == 'female' ? -161 : -78));
    final tdee = bmr * activity;
    final m = cm / 100, bmi = kg / (m * m);
    var g = goal;
    var note = '';
    if (g == _EGoal.lose && bmi < 18.5) {
      g = _EGoal.maintain;
      note =
          'Your weight is already below the usual healthy range for your height, so this keeps it steady. Talk to a doctor before losing weight.';
    }
    final floor = math.max(
        bmr, sex == 'male' ? 1500.0 : (sex == 'female' ? 1200.0 : 1350.0));
    var target = switch (g) {
      _EGoal.lose => tdee - math.min(tdee * 0.2, 500),
      _EGoal.gain => tdee + math.min(tdee * 0.1, 400),
      _EGoal.muscle => tdee + math.min(tdee * 0.08, 300),
      _ => tdee,
    };
    if (g == _EGoal.lose && target < floor) {
      target = math.min(floor, tdee);
      note =
          'We kept your target at a level that covers your body’s basic needs.';
    }
    int r10(double v) => (v / 10).round() * 10;
    final kcal = r10(target);
    // Above BMI 30, protein follows a lower reference weight so it doesn't run too high.
    final ref = bmi > 30 ? 27 * m * m : kg;
    final perKg = switch (g) {
      _EGoal.lose || _EGoal.muscle => 1.8,
      _EGoal.gain || _EGoal.perform => 1.6,
      _ => 1.4
    };
    final p = math.min(ref * perKg, kcal * 0.35 / 4).round();
    final f = (kcal * 0.3 / 9).round();
    final c = math.max(0, ((kcal - p * 4 - f * 9) / 4).round());
    return _Estimate(
        bmr: r10(bmr),
        maintenance: r10(tdee),
        target: kcal,
        protein: p,
        carbs: c,
        fat: f,
        goal: g,
        note: note);
  }
}

/// Whole years between a birthday and [now].
int _ageOn(DateTime birth, DateTime now) =>
    now.year -
    birth.year -
    ((now.month < birth.month ||
            (now.month == birth.month && now.day < birth.day))
        ? 1
        : 0);

// ================= Nutrition expansion: data and screens (2026-12-14) =================
// Hydration, Nutrients, Supplements and the calorie estimate. Opened from one quiet strip on Nutrition.

/// Water, supplements and doses for the signed-in client. Live listeners; Firestore's on-device queue covers offline.
class _NxStore {
  static String? _uid;
  static final List<StreamSubscription> _subs = [];
  static List<Map<String, dynamic>> water = [], supplements = [], taken = [];
  static bool failed = false;
  static final _Rev rev = _Rev();

  /// Writes documents together (null data deletes). Returns false when they're saved on the phone and still to sync.
  static Future<bool> Function(List<(String, Map<String, dynamic>?)> docs)
      save = _save;

  static Future<bool> _save(List<(String, Map<String, dynamic>?)> docs) {
    final db = FirebaseFirestore.instance;
    final me =
        db.collection('users').doc(FirebaseAuth.instance.currentUser!.uid);
    final b = db.batch();
    for (final (path, data) in docs) {
      if (data == null) {
        b.delete(db.doc(path));
      } else {
        b.set(
            db.doc(path),
            {...data, 'client': me, 'updated_at': FieldValue.serverTimestamp()},
            SetOptions(merge: true));
      }
    }
    return _queued(b.commit());
  }

  /// The food entry a supplement dose wrote, when it's still there. The rules refuse to delete a missing document, and
  /// one refusal fails the whole batch, so look first (the client may have removed it from their meals).
  static Future<bool> Function(String logId) hasLinkedFood = _hasLinkedFood;

  static Future<bool> _hasLinkedFood(String logId) async {
    final db = FirebaseFirestore.instance;
    final r = await db
        .collection('food_logs')
        .where('client',
            isEqualTo: db
                .collection('users')
                .doc(FirebaseAuth.instance.currentUser!.uid))
        .where('supplement_log', isEqualTo: logId)
        .limit(1)
        .get();
    return r.docs.isNotEmpty;
  }

  static Future<void> Function(Map<String, dynamic> data) saveUser = _saveUser;

  static Future<void> _saveUser(Map<String, dynamic> data) =>
      _queued(FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser!.uid)
          .update(data));

  static void start() {
    final uid = _NutStore._me;
    if (uid == null || uid == _uid) return;
    stop();
    _uid = uid;
    final db = FirebaseFirestore.instance;
    final me = db.collection('users').doc(uid);
    void listen(String name, String? since,
        void Function(List<Map<String, dynamic>>) set) {
      Query<Map<String, dynamic>> q =
          db.collection(name).where('client', isEqualTo: me);
      // Recent history only; without the index (or offline before it's built) fall back to everything.
      if (since != null) {
        q = q.where(since,
            isGreaterThanOrEqualTo: Timestamp.fromDate(
                DateTime.now().subtract(const Duration(days: 92))));
      }
      _subs.add(q.snapshots().listen((s) {
        failed = false;
        set([
          for (final d in s.docs) {...d.data(), '__id': d.id}
        ]);
        rev.bump();
      }, onError: (_) {
        if (since != null) {
          listen(name, null, set);
        } else {
          failed = true;
          rev.bump();
        }
      }));
    }

    listen('hydration_logs', 'logged_at', (r) => water = r);
    listen(
        'supplements',
        null,
        (r) => supplements = r
          ..sort((a, b) => '${a['name']}'
              .toLowerCase()
              .compareTo('${b['name']}'.toLowerCase())));
    listen('supplement_logs', 'taken_at', (r) => taken = r);
  }

  static void stop() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    water = [];
    supplements = [];
    taken = [];
    _uid = null;
  }

  static int _seq = 0;
  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${(_seq++).toRadixString(36)}${math.Random().nextInt(1 << 30).toRadixString(36)}';

  /// A log on [day]: now when it's today, otherwise midday of that day.
  static Map<String, dynamic> stamp(DateTime day, String field) {
    final now = DateTime.now();
    final at = DateUtils.isSameDay(day, now)
        ? now
        : DateTime(day.year, day.month, day.day, 12);
    return {
      field: Timestamp.fromDate(at),
      'local_date': _ymd(at),
      'tz_offset_min': at.timeZoneOffset.inMinutes
    };
  }
}

/// What the expansion screens need from the dashboard.
class _NxData {
  const _NxData(
      {required this.user,
      required this.goal,
      required this.meals,
      required this.coachGoal,
      this.weightKg,
      this.estimateDefaults});
  final Map<String, dynamic> Function() user;

  /// The nutrition goal in force on a day.
  final Map<String, dynamic>? Function(DateTime day) goal;
  final List<Map<String, dynamic>> Function() meals;

  /// True when a coach set the nutrition goal.
  final bool Function() coachGoal;
  final double? Function()? weightKg;
  final Future<Map<String, dynamic>> Function()? estimateDefaults;

  bool get metric {
    final p = '${user()['volume_unit_pref'] ?? ''}';
    if (p.isNotEmpty) return p == 'ml';
    return '${user()['weight_unit_pref'] ?? ''}'.startsWith('k');
  }

  double? coachWaterMl(DateTime day) {
    final g = goal(day);
    return coachGoal() &&
            g != null &&
            g['water_ml'] is num &&
            (g['water_ml'] as num) > 0
        ? (g['water_ml'] as num).toDouble()
        : null;
  }

  double? waterGoalMl(DateTime day) {
    final own = user()['water_goal_ml'];
    return coachWaterMl(day) ?? (own is num && own > 0 ? own.toDouble() : null);
  }

  List<Map<String, dynamic>> mealsOn(DateTime day) =>
      meals().where((m) => _logYmd(m) == _ymd(day)).toList();
}

bool _nxFuture(DateTime d) =>
    DateTime(d.year, d.month, d.day).isAfter(DateTime.now());

void _nxSaved(BuildContext context, bool synced) {
  if (!synced && context.mounted) {
    _envBanner(context, 'info', 'Saved on this device',
        message: 'It syncs when you’re back online.');
  }
}

void _nxFailed(BuildContext context) {
  if (context.mounted)
    _envBanner(context, 'error', 'That didn’t save',
        message: 'Check your connection and try again.');
}

/// Thin progress line used across the nutrition screens.
Widget _nxBar(double value, {double h = 4, Color color = _kOrange}) =>
    ClipRRect(
      borderRadius: BorderRadius.circular(h),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.isFinite ? value.clamp(0.0, 1.0) : 0),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        builder: (_, v, __) => LinearProgressIndicator(
            value: v,
            minHeight: h,
            color: color,
            backgroundColor: const Color(0xFFEDEDEF)),
      ),
    );

/// Date selector row for the sub-screens (no future days).
Widget _nxDate(
    BuildContext context, DateTime day, ValueChanged<DateTime> onPick) {
  Widget arrow(IconData i, String tip, VoidCallback? f) => IconButton(
      onPressed: f,
      tooltip: tip,
      icon: Icon(i,
          size: 26, color: f == null ? const Color(0xFFC9C9CE) : _kInk));
  final next = DateTime(day.year, day.month, day.day + 1);
  return Row(children: [
    arrow(Icons.chevron_left_rounded, 'Previous day',
        () => onPick(DateTime(day.year, day.month, day.day - 1))),
    Expanded(
      child: TextButton(
        onPressed: () async {
          final d = await _pickLogDay(context, day);
          if (d != null) onPick(DateTime(d.year, d.month, d.day));
        },
        style: TextButton.styleFrom(
            foregroundColor: _kInk, minimumSize: const Size(44, 44)),
        child: Text(_dayLabel(day),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
      ),
    ),
    arrow(Icons.chevron_right_rounded, 'Next day',
        _nxFuture(next) ? null : () => onPick(next)),
  ]);
}

/// Hydration, Nutrients and Supplements on one line under the calorie summary.
class _NxStrip extends StatelessWidget {
  const _NxStrip({required this.data, required this.day});
  final _NxData data;
  final DateTime day;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _NxStore.rev,
        builder: (context, _) {
          final h = _Hydration.of(_ymd(day), _NxStore.water, data.mealsOn(day));
          final goal = data.waterGoalMl(day);
          final fiber = _dayNutrients(data.mealsOn(day), const [])['fiber']!;
          final doses = [
            for (final s in _NxStore.supplements)
              for (final t in _supplementSlots(s, day))
                _supplementLogId('${s['__id']}', day, t)
          ];
          final done =
              _NxStore.taken.where((t) => doses.contains(t['__id'])).length;
          Widget item(IconData i, String label, String value, double? progress,
                  Widget page) =>
              Expanded(
                child: Semantics(
                  button: true,
                  label: '$label, $value',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context, rootNavigator: true)
                        .push(_nutRoute(page)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(i, size: 24, color: _kInk),
                            const SizedBox(height: 6),
                            Text(label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 14, color: _kGray)),
                            Text(value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600,
                                    color: _kInk)),
                            const SizedBox(height: 6),
                            SizedBox(
                                height: 4,
                                child:
                                    progress == null ? null : _nxBar(progress)),
                          ]),
                    ),
                  ),
                ),
              );
          const gap = SizedBox(width: 16);
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            item(
                Icons.water_drop_outlined,
                'Hydration',
                h.total > 0 || goal != null
                    ? _volLabel(h.total, data.metric)
                    : 'Add water',
                goal == null ? null : h.total / goal,
                _HydrationPage(data: data, day: day)),
            gap,
            item(
                Icons.bar_chart_rounded,
                'Nutrients',
                fiber.known
                    ? 'Fiber ${_fmtN(fiber.value, dp: 0)} g'
                    : 'See details',
                null,
                _NutrientsPage(data: data, day: day)),
            gap,
            item(
                Icons.medication_outlined,
                'Supplements',
                _NxStore.supplements.where((s) => s['archived'] != true).isEmpty
                    ? 'Add'
                    : (doses.isEmpty
                        ? 'None today'
                        : '$done of ${doses.length}'),
                doses.isEmpty ? null : done / doses.length,
                _SupplementsPage(day: day)),
          ]);
        },
      );
}

// ---------------- Hydration ----------------
class _HydrationPage extends StatefulWidget {
  const _HydrationPage({required this.data, required this.day});
  final _NxData data;
  final DateTime day;
  @override
  State<_HydrationPage> createState() => _HydrationPageState();
}

class _HydrationPageState extends State<_HydrationPage> {
  late DateTime _day = _nxFuture(widget.day)
      ? DateUtils.dateOnly(DateTime.now())
      : DateUtils.dateOnly(widget.day);
  bool _busy = false;
  _NxData get d => widget.data;

  Future<void> _add(double ml) async {
    if (_busy || ml <= 0) return;
    setState(() => _busy = true);
    HapticFeedback.lightImpact();
    try {
      final id = _NxStore.newId();
      final ok = await _NxStore.save([
        (
          'hydration_logs/$id',
          {
            'amount_ml': ml,
            'kind': 'water',
            ..._NxStore.stamp(_day, 'logged_at')
          }
        )
      ]);
      if (mounted) _nxSaved(context, ok);
    } catch (_) {
      if (mounted) _nxFailed(context);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<double?> _amount(String title,
      {double? start, String action = 'Add', VoidCallback? onDelete}) {
    final c = TextEditingController(
        text: start == null
            ? ''
            : _fmtN(d.metric ? start : start / _kMlPerOz, dp: 1));
    return _showEnvSheet<double>(
      context,
      (ctx) => StatefulBuilder(builder: (ctx, set) {
        final v = _parseNum(c);
        final ml = v == null ? null : (d.metric ? v : v * _kMlPerOz);
        final ok = ml != null && ml > 0 && ml <= _kMaxWaterMl;
        return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHead(ctx, title),
              _fieldRow(
                  null,
                  'Amount',
                  _numField(
                      c, d.metric ? 'ml' : 'oz', 'Amount', () => set(() {}))),
              if (v != null && !ok)
                Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                        'Enter up to ${_volLabel(_kMaxWaterMl, d.metric)}.',
                        style: const TextStyle(
                            fontSize: 14, color: Color(0xFFD32F2F)))),
              const SizedBox(height: 18),
              _Btn(action, ok ? () => Navigator.pop(ctx, ml) : null,
                  kind: _BtnKind.orange, height: 54),
              if (onDelete != null)
                TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onDelete();
                    },
                    style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFD32F2F),
                        minimumSize: const Size(44, 50)),
                    child: const Text('Delete',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600))),
            ]);
      }),
      maxHeight: 0.7,
    );
  }

  Future<void> _custom() async {
    final ml = await _amount('Add water');
    if (ml != null) await _add(ml);
  }

  Future<void> _editLog(Map<String, dynamic> l) async {
    final path = 'hydration_logs/${l['__id']}';
    Future<void> run(Map<String, dynamic>? data) async {
      try {
        final ok = await _NxStore.save([(path, data)]);
        if (mounted) _nxSaved(context, ok);
      } catch (_) {
        if (mounted) _nxFailed(context);
      }
    }

    final ml = await _amount('Edit water',
        start: (l['amount_ml'] as num).toDouble(),
        action: 'Save',
        onDelete: () => run(null));
    if (ml != null) await run({'amount_ml': ml});
  }

  Future<void> _goal() async {
    if (d.coachWaterMl(_day) != null) {
      _envBanner(context, 'info', 'Your coach sets this goal',
          message: 'Message your coach if you want it changed.');
      return;
    }
    final ml = await _amount('Daily water goal',
        start: d.waterGoalMl(_day), action: 'Save goal');
    if (ml == null) return;
    d.user()['water_goal_ml'] = ml.round();
    _NxStore.rev.bump();
    try {
      await _NxStore.saveUser({'water_goal_ml': ml.round()});
    } catch (_) {
      if (mounted) _nxFailed(context);
    }
  }

  Future<void> _unit(String u) async {
    d.user()['volume_unit_pref'] = u;
    _NxStore.rev.bump();
    try {
      await _NxStore.saveUser({'volume_unit_pref': u});
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _NxStore.rev,
            builder: (context, _) {
              final key = _ymd(_day);
              final meals = d.mealsOn(_day);
              final h = _Hydration.of(key, _NxStore.water, meals);
              final goal = d.waterGoalMl(_day);
              final logs = _NxStore.water
                  .where((l) => _logYmd(l) == key)
                  .toList()
                ..sort((a, b) => (b['logged_at'] as Timestamp)
                    .compareTo(a['logged_at'] as Timestamp));
              final drinks = meals.where((m) => _mealDrinkMl(m) > 0).toList();
              final quick = d.metric
                  ? const [250.0, 350.0, 500.0, 750.0]
                  : [
                      for (final oz in const [8, 12, 16, 24]) oz * _kMlPerOz
                    ];
              return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  children: [
                    _pageHead(context, 'Hydration'),
                    _nxDate(context, _day, (v) => setState(() => _day = v)),
                    const SizedBox(height: 18),
                    Text.rich(TextSpan(children: [
                      TextSpan(
                          text: _volLabel(h.total, d.metric),
                          style: _serif(44)),
                      if (goal != null)
                        TextSpan(
                            text: '  of ${_volLabel(goal, d.metric)}',
                            style:
                                const TextStyle(fontSize: 17, color: _kGray)),
                    ])),
                    if (goal != null) ...[
                      const SizedBox(height: 10),
                      _nxBar(h.total / goal, h: 8)
                    ],
                    if (h.drinks > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                            '${_volLabel(h.water, d.metric)} water and ${_volLabel(h.drinks, d.metric)} from other drinks',
                            style:
                                const TextStyle(fontSize: 14.5, color: _kGray)),
                      ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                          onPressed: _goal,
                          style: TextButton.styleFrom(
                              foregroundColor: _kOrange,
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(44, 44)),
                          child: Text(
                              goal == null
                                  ? 'Set a daily goal'
                                  : (d.coachWaterMl(_day) != null
                                      ? 'Goal set by your coach'
                                      : 'Change goal'),
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600))),
                    ),
                    const SizedBox(height: 14),
                    Text('Add water', style: _serif(24)),
                    const SizedBox(height: 10),
                    Row(children: [
                      for (final (i, q) in quick.indexed) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _busy ? null : () => _add(q),
                            style: OutlinedButton.styleFrom(
                                foregroundColor: _kInk,
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(44, 50),
                                side:
                                    const BorderSide(color: Color(0xFFD9D9DE)),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14))),
                            child: FittedBox(
                                child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4),
                                    child: Text(_volLabel(q, d.metric),
                                        style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600)))),
                          ),
                        ),
                      ],
                    ]),
                    const SizedBox(height: 4),
                    _SettingsRow(Icons.add, 'Other amount', '', _custom,
                        chevron: false),
                    const SizedBox(height: 20),
                    Text('Logged', style: _serif(24)),
                    if (logs.isEmpty && drinks.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Text(
                            _NxStore.failed
                                ? 'We couldn’t load your water. Check your connection.'
                                : 'Nothing logged for this day.',
                            style:
                                const TextStyle(fontSize: 15.5, color: _kGray)),
                      ),
                    for (final l in logs)
                      _SettingsRow(
                          Icons.water_drop_outlined,
                          _volLabel((l['amount_ml'] as num), d.metric),
                          'Water, ${_hmLabel((l['logged_at'] as Timestamp).toDate())}',
                          () => _editLog(l)),
                    for (final m in drinks)
                      _SettingsRow(
                          Icons.local_cafe_outlined,
                          _volLabel(_mealDrinkMl(m), d.metric),
                          '${m['description'] ?? 'Drink'}, from your meal log',
                          null,
                          chevron: false),
                    const SizedBox(height: 20),
                    Row(children: [
                      const Expanded(
                          child: Text('Units',
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: _kInk))),
                      _UnitToggle(
                          options: const ['oz', 'ml'],
                          value: d.metric ? 'ml' : 'oz',
                          onChanged: _unit),
                    ]),
                    const SizedBox(height: 14),
                    const Text(
                        'Milk, juice, soda and other drinks you log as food count here and in your calories. Alcohol doesn’t count toward hydration. How much you need depends on your body, activity and climate.',
                        style: TextStyle(
                            fontSize: 14, height: 1.45, color: _kGray)),
                  ]);
            },
          ),
        ),
      );
}

// ---------------- Nutrients ----------------
class _NutrientsPage extends StatefulWidget {
  const _NutrientsPage({required this.data, required this.day});
  final _NxData data;
  final DateTime day;
  @override
  State<_NutrientsPage> createState() => _NutrientsPageState();
}

class _NutrientsPageState extends State<_NutrientsPage> {
  late DateTime _day = _nxFuture(widget.day)
      ? DateUtils.dateOnly(DateTime.now())
      : DateUtils.dateOnly(widget.day);

  /// 'load' while the USDA details download, 'fail' when they couldn't, '' when they're here.
  String _detail = _Micro.ready && _FoodCat.ready ? '' : 'load';

  @override
  void initState() {
    super.initState();
    if (_detail.isNotEmpty) _load();
  }

  Future<void> _load() async {
    if (_detail != 'load') setState(() => _detail = 'load');
    try {
      await Future.wait([_Micro.load(), _FoodCat.load()]);
      if (mounted) setState(() => _detail = '');
    } catch (_) {
      if (mounted) setState(() => _detail = 'fail');
    }
  }

  Widget _row(String label, double value, String unit,
      {double? goal, bool limit = false, bool partial = false}) {
    final over = limit && goal != null && value > goal;
    String big(double v) => v >= 1000 ? _fmtThousands(v.round()) : _fmtN(v);
    return Semantics(
      label:
          '$label ${_fmtN(value)} $unit${goal == null ? '' : ', ${limit ? 'limit' : 'goal'} ${_fmtN(goal)} $unit'}${partial ? ', may be higher' : ''}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                    child: Text(partial ? '$label *' : label,
                        style: const TextStyle(fontSize: 16.5, color: _kInk))),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                          text: big(value),
                          style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w600,
                              color: _kInk)),
                      TextSpan(
                          text: goal == null
                              ? ' $unit'
                              : ' / ${limit ? 'under ' : ''}${big(goal)} $unit',
                          style:
                              const TextStyle(fontSize: 14.5, color: _kGray)),
                    ]),
                    textAlign: TextAlign.right,
                  ),
                ),
              ]),
          if (goal != null) ...[
            const SizedBox(height: 7),
            // A limit fills in gray; only going over it turns orange. Reaching a target is orange progress.
            _nxBar(value / goal,
                color: limit && !over ? const Color(0xFF9A9AA1) : _kOrange),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _NxStore.rev,
            builder: (context, _) {
              final meals = widget.data.mealsOn(_day);
              final supp = _NxStore.taken
                  .where((t) => _logYmd(t, 'taken_at') == _ymd(_day))
                  .toList();
              final sums = _dayNutrients(meals, supp);
              final g = widget.data.goal(_day);
              double tot(String k) => meals.fold(
                  0.0, (a, m) => a + (m[k] is num ? (m[k] as num) : 0));
              double? gl(String k) =>
                  g != null && g[k] is num && (g[k] as num) > 0
                      ? (g[k] as num).toDouble()
                      : null;
              final unknown = [
                for (final n in _kNutrients)
                  if (!sums[n.key]!.known) n.label.toLowerCase()
              ];
              // Foods making up more than a fifth of the day's calories don't report it.
              bool partial(String k) =>
                  sums[k]!.kcal > 0 && sums[k]!.coverage < 80;
              final estimated =
                  meals.where((m) => m['ai_estimated'] == true).length;
              return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  children: [
                    _pageHead(context, 'Nutrients'),
                    _nxDate(context, _day, (v) => setState(() => _day = v)),
                    if (meals.isEmpty && supp.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 36),
                        child: Text('Log a meal to see its nutrients here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, color: _kGray)),
                      )
                    else ...[
                      const SizedBox(height: 14),
                      Text('Macronutrients', style: _serif(24)),
                      _row('Calories', tot('calories'), 'kcal',
                          goal: gl('calories')),
                      _row('Protein', tot('protein'), 'g', goal: gl('protein')),
                      _row('Carbohydrates', tot('carbs'), 'g',
                          goal: gl('carbs')),
                      _row('Total fat', tot('fat'), 'g', goal: gl('fat')),
                      for (final group in _kNutrientGroups)
                        if (_kNutrients.any(
                            (n) => n.group == group && sums[n.key]!.known)) ...[
                          const SizedBox(height: 20),
                          Text(group, style: _serif(24)),
                          for (final n in _kNutrients.where(
                              (n) => n.group == group && sums[n.key]!.known))
                            _row(n.label, sums[n.key]!.value, n.unit,
                                goal: n.dv,
                                limit: n.kind == _NGoal.limit,
                                partial: partial(n.key)),
                        ],
                      const SizedBox(height: 18),
                      if (_kNutrients.any((n) => partial(n.key)))
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: Text(
                              '* Some of your foods don’t report this, so the real amount may be higher.',
                              style: TextStyle(
                                  fontSize: 14, height: 1.45, color: _kGray)),
                        ),
                      if (_detail == 'load')
                        const Text('Loading vitamins and minerals…',
                            style: TextStyle(
                                fontSize: 14, height: 1.45, color: _kGray))
                      else if (_detail == 'fail') ...[
                        const Text(
                            'Vitamins and minerals couldn’t load, so this list isn’t complete.',
                            style: TextStyle(
                                fontSize: 14, height: 1.45, color: _kInk)),
                        Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                                onPressed: _load,
                                style: TextButton.styleFrom(
                                    foregroundColor: _kOrange,
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(44, 44)),
                                child: const Text('Try again',
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600)))),
                      ] else if (unknown.isNotEmpty)
                        Text(
                            'Not reported by the foods you logged: ${unknown.join(', ')}. That doesn’t mean they’re zero.',
                            style: const TextStyle(
                                fontSize: 14, height: 1.45, color: _kGray)),
                      if (estimated > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                              '$estimated ${estimated == 1 ? 'meal was' : 'meals were'} estimated from a photo.',
                              style: const TextStyle(
                                  fontSize: 14, height: 1.45, color: _kGray)),
                        ),
                      const SizedBox(height: 8),
                      const Text(
                          'Vitamin, mineral, fiber, sugar and fat references are the FDA’s general Daily Values for adults, not personal targets.',
                          style: TextStyle(
                              fontSize: 14, height: 1.45, color: _kGray)),
                    ],
                  ]);
            },
          ),
        ),
      );
}

// ---------------- Supplements ----------------
class _SupplementsPage extends StatefulWidget {
  const _SupplementsPage({required this.day});
  final DateTime day;
  @override
  State<_SupplementsPage> createState() => _SupplementsPageState();
}

class _SupplementsPageState extends State<_SupplementsPage> {
  late DateTime _day = _nxFuture(widget.day)
      ? DateUtils.dateOnly(DateTime.now())
      : DateUtils.dateOnly(widget.day);
  final Set<String> _busy = {};

  Future<void> _set(Map<String, dynamic> s, String slot, bool on,
      {String? logId}) async {
    final id = logId ?? _supplementLogId('${s['__id']}', _day, slot);
    if (!_busy.add(id)) return;
    setState(() {});
    HapticFeedback.lightImpact();
    final food = 'food_logs/supp_$id';
    final n = s['nutrients'] is Map
        ? Map<String, dynamic>.from(s['nutrients'] as Map)
        : <String, dynamic>{};
    final at = _NxStore.stamp(_day, 'taken_at');
    num v(String k) => n[k] is num ? n[k] as num : 0;
    try {
      final unlink = !on && await _NxStore.hasLinkedFood(id);
      final ok = await _NxStore.save([
        (
          'supplement_logs/$id',
          on
              ? {
                  'supplement_id': s['__id'],
                  'name': s['name'],
                  'amount': s['amount'],
                  'unit': s['unit'],
                  'amount_label': s['amount_label'] ?? '',
                  'slot': slot,
                  'nutrients': n,
                  ...at
                }
              : null
        ),
        if (on && _supplementHasEnergy(s))
          (
            food,
            {
              'description': s['name'],
              'meal_type': 'snack',
              'calories': v('kcal').round(),
              'protein': v('protein').round(),
              'carbs': v('carbs').round(),
              'fat': v('fat').round(),
              'servings': 1,
              'source': 'supplement',
              'log_source': 'supplement',
              'ai_estimated': false,
              'image_key': 'protein-shake',
              'image_url': '',
              'image_path': '',
              'supplement_log': id,
              'logged_at': at['taken_at'],
              'local_date': at['local_date'],
              'tz_offset_min': at['tz_offset_min'],
              'ingredients': [
                {
                  'name': s['name'],
                  'calories': v('kcal'),
                  'protein': v('protein'),
                  'carbs': v('carbs'),
                  'fat': v('fat'),
                  'source': 'custom',
                  'amount': 1,
                  'unit': '${s['amount_label'] ?? '1 serving'}'
                }
              ],
            }
          )
        else if (unlink)
          (food, null),
      ]);
      if (mounted) _nxSaved(context, ok);
    } catch (_) {
      if (mounted) _nxFailed(context);
    }
    _busy.remove(id);
    if (mounted) setState(() {});
  }

  Future<void> _edit([Map<String, dynamic>? s]) =>
      Navigator.of(context).push(_nutRoute(_SupplementEditor(start: s)));

  Widget _dose(Map<String, dynamic> s, String slot) {
    final id = _supplementLogId('${s['__id']}', _day, slot);
    final log = _NxStore.taken.where((t) => t['__id'] == id).firstOrNull;
    final on = log != null;
    final when = on
        ? 'Taken ${_hmLabel((log['taken_at'] as Timestamp).toDate())}'
        : _slotLabel(slot);
    return Container(
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _kLine))),
      child: Row(children: [
        Semantics(
          checked: on,
          label: '${s['name']}, $when',
          child: IconButton(
            onPressed: _busy.contains(id) ? null : () => _set(s, slot, !on),
            tooltip: on ? 'Mark as not taken' : 'Mark as taken',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 64),
            padding: EdgeInsets.zero,
            alignment: Alignment.centerLeft,
            icon: Icon(on ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 30, color: on ? _kOrange : const Color(0xFFB8B8BF)),
          ),
        ),
        Expanded(
          child: InkWell(
            onTap: () => _edit(s),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${s['name']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: _kInk)),
                        Text(
                            ['${s['amount_label'] ?? ''}', when]
                                .where((x) => x.isNotEmpty)
                                .join(' · '),
                            style:
                                const TextStyle(fontSize: 14.5, color: _kGray)),
                      ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: _kInk, size: 24),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: _NxStore.rev,
            builder: (context, _) {
              final active = _NxStore.supplements
                  .where((s) => s['archived'] != true)
                  .toList();
              final doses = [
                for (final s in active)
                  for (final t in _supplementSlots(s, _day)) (s, t)
              ]..sort((a, b) => a.$2.compareTo(b.$2));
              final asNeeded =
                  active.where((s) => s['as_needed'] == true).toList();
              final planned = {
                for (final (s, t) in doses)
                  _supplementLogId('${s['__id']}', _day, t)
              };
              final extra = _NxStore.taken
                  .where((t) =>
                      _logYmd(t, 'taken_at') == _ymd(_day) &&
                      !planned.contains(t['__id']))
                  .toList();
              final resting = active
                  .where((s) =>
                      s['as_needed'] != true &&
                      _supplementSlots(s, _day).isEmpty)
                  .toList();
              final done = _NxStore.taken
                  .where((t) => planned.contains(t['__id']))
                  .length;
              return Column(children: [
                Expanded(
                  child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      children: [
                        _pageHead(context, 'Supplements'),
                        if (active.isEmpty && extra.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 60),
                            child: Column(children: [
                              const Icon(Icons.medication_outlined,
                                  size: 34, color: _kInk),
                              const SizedBox(height: 12),
                              Text('Build your routine', style: _serif(26)),
                              const SizedBox(height: 6),
                              Text(
                                  _NxStore.failed
                                      ? 'We couldn’t load your supplements. Check your connection.'
                                      : 'Add what you take and check it off each day.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 16, color: _kGray)),
                            ]),
                          )
                        else ...[
                          _nxDate(
                              context, _day, (v) => setState(() => _day = v)),
                          if (doses.isNotEmpty) ...[
                            Padding(
                                padding:
                                    const EdgeInsets.only(top: 10, bottom: 4),
                                child: Text('$done of ${doses.length} taken',
                                    style: const TextStyle(
                                        fontSize: 15, color: _kGray))),
                            for (final (s, t) in doses) _dose(s, t),
                          ] else
                            const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Text('Nothing planned for this day.',
                                    style: TextStyle(
                                        fontSize: 15.5, color: _kGray))),
                          if (asNeeded.isNotEmpty) ...[
                            const SizedBox(height: 22),
                            Text('As needed', style: _serif(24)),
                            for (final s in asNeeded)
                              Row(children: [
                                Expanded(
                                    child: _SettingsRow(
                                        null,
                                        '${s['name']}',
                                        '${s['amount_label'] ?? ''}',
                                        () => _edit(s),
                                        divider: false,
                                        chevron: false)),
                                TextButton(
                                    onPressed: () => _set(s, 'extra', true,
                                        logId:
                                            '${s['__id']}_${_ymd(_day)}_${_NxStore.newId()}'),
                                    style: TextButton.styleFrom(
                                        foregroundColor: _kOrange,
                                        minimumSize: const Size(64, 44)),
                                    child: const Text('Log',
                                        style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600))),
                              ]),
                          ],
                          if (extra.isNotEmpty) ...[
                            const SizedBox(height: 22),
                            Text('Also taken', style: _serif(24)),
                            for (final t in extra)
                              Row(children: [
                                Expanded(
                                    child: _SettingsRow(
                                        null,
                                        '${t['name']}',
                                        [
                                          '${t['amount_label'] ?? ''}',
                                          _hmLabel((t['taken_at'] as Timestamp)
                                              .toDate())
                                        ]
                                            .where((x) => x.isNotEmpty)
                                            .join(' · '),
                                        null,
                                        divider: false,
                                        chevron: false)),
                                IconButton(
                                    tooltip: 'Remove',
                                    onPressed: () => _set(
                                        {'__id': t['supplement_id']}, '', false,
                                        logId: '${t['__id']}'),
                                    icon: const Icon(Icons.close_rounded,
                                        color: _kGray)),
                              ]),
                          ],
                          if (resting.isNotEmpty) ...[
                            const SizedBox(height: 22),
                            Text('Other days', style: _serif(24)),
                            for (final s in resting)
                              _SettingsRow(null, '${s['name']}',
                                  '${s['amount_label'] ?? ''}', () => _edit(s),
                                  divider: s != resting.last),
                          ],
                        ],
                        const SizedBox(height: 22),
                        const Text(
                            'Envision tracks what you choose to take. It doesn’t recommend supplements or doses. Check with a doctor or pharmacist first.',
                            style: TextStyle(
                                fontSize: 14, height: 1.45, color: _kGray)),
                      ]),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      20, 8, 20, MediaQuery.of(context).padding.bottom + 12),
                  child: _Btn('Add supplement', () => _edit(),
                      kind: _BtnKind.orange, height: 56),
                ),
              ]);
            },
          ),
        ),
      );
}

class _SupplementEditor extends StatefulWidget {
  const _SupplementEditor({this.start});
  final Map<String, dynamic>? start;
  @override
  State<_SupplementEditor> createState() => _SupplementEditorState();
}

class _SupplementEditorState extends State<_SupplementEditor> {
  static const _units = [
    'g',
    'mg',
    'µg',
    'IU',
    'ml',
    'capsule',
    'tablet',
    'gummy',
    'softgel',
    'scoop',
    'drop',
    'serving'
  ];
  static const _suggest = [
    'Multivitamin',
    'Vitamin D',
    'Creatine',
    'Protein powder',
    'Magnesium',
    'Fish oil',
    'Electrolytes'
  ];
  Map<String, dynamic>? get s => widget.start;
  late final _name = TextEditingController(text: '${s?['name'] ?? ''}');
  late final _amount = TextEditingController(
      text:
          s?['amount'] is num ? _fmtAmt((s!['amount'] as num).toDouble()) : '');
  late final _notes = TextEditingController(text: '${s?['notes'] ?? ''}');
  late String _unit = '${s?['unit'] ?? 'g'}';
  late bool _asNeeded = s?['as_needed'] == true;
  late final Set<int> _days = {
    ...(s?['days'] as List? ?? const []).whereType<num>().map((e) => e.toInt())
  };
  late final List<String> _times = [
    ...(s?['times'] as List? ?? const []).whereType<String>()
  ]..sort();
  late final Map<String, TextEditingController> _n = {
    for (final k in const ['kcal', 'protein', 'carbs', 'fat'])
      k: TextEditingController(),
    for (final e
        in (s?['nutrients'] is Map ? s!['nutrients'] as Map : const {}).entries)
      if (e.value is num)
        '${e.key}':
            TextEditingController(text: _fmtAmt((e.value as num).toDouble())),
  };
  late bool _showFacts =
      s?['nutrients'] is Map && (s!['nutrients'] as Map).isNotEmpty;
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    for (final c in [_name, _amount, _notes, ..._n.values]) {
      c.dispose();
    }
    super.dispose();
  }

  String _label(double v) {
    const counted = {
      'capsule',
      'tablet',
      'gummy',
      'softgel',
      'scoop',
      'drop',
      'serving'
    };
    final u = counted.contains(_unit) && v != 1
        ? (_unit == 'gummy' ? 'gummies' : '${_unit}s')
        : _unit;
    return '${_fmtAmt(v)} $u';
  }

  Future<void> _save() async {
    final a = _parseNum(_amount);
    final n = <String, double>{};
    for (final e in _n.entries) {
      if (e.value.text.trim().isEmpty) continue;
      final v = _parseNum(e.value);
      if (v == null || v < 0 || v > 100000) {
        setState(() => _err = 'Check the numbers under nutrition facts.');
        return;
      }
      n[e.key] = v;
    }
    final err = _name.text.trim().isEmpty
        ? 'Give it a name.'
        : (a == null || a <= 0 || a > 100000
            ? 'Enter how much you take.'
            : null);
    if (err != null) {
      setState(() => _err = err);
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final ok = await _NxStore.save([
        (
          'supplements/${s?['__id'] ?? _NxStore.newId()}',
          {
            'name': _name.text.trim(),
            'amount': a,
            'unit': _unit,
            'amount_label': _label(a!),
            'as_needed': _asNeeded,
            'days': _asNeeded || _days.length == 7
                ? <int>[]
                : (_days.toList()..sort()),
            'times': _asNeeded ? <String>[] : _times,
            'notes': _notes.text.trim(),
            'nutrients': n,
            'archived': false,
          }
        )
      ]);
      if (!mounted) return;
      _nxSaved(context, ok);
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _err = 'It didn’t save. Try again.';
        });
      }
    }
  }

  Future<void> _remove() async {
    final ok = await _showEnvSheet<bool>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Remove ${s!['name']}?'),
            const Text(
                'It leaves your routine. The days you already took it stay in your history.',
                style: TextStyle(fontSize: 15.5, height: 1.4, color: _kGray)),
            const SizedBox(height: 18),
            _Btn('Keep it', () => Navigator.pop(c, false),
                kind: _BtnKind.orange, height: 54),
            TextButton(
                onPressed: () => Navigator.pop(c, true),
                style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFD32F2F),
                    minimumSize: const Size(44, 50)),
                child: const Text('Remove',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          ]),
      maxHeight: 0.6,
    );
    if (ok != true) return;
    try {
      await _NxStore.save([
        ('supplements/${s!['__id']}', {'archived': true})
      ]);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) _nxFailed(context);
    }
  }

  Future<void> _addTime() async {
    var t = DateTime(2026, 1, 1, 8);
    final ok = await _showEnvSheet<bool>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Add a time'),
            SizedBox(
                height: 190,
                child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.time,
                    initialDateTime: t,
                    onDateTimeChanged: (v) => t = v)),
            const SizedBox(height: 12),
            _Btn('Add', () => Navigator.pop(c, true),
                kind: _BtnKind.orange, height: 54),
          ]),
      maxHeight: 0.7,
    );
    if (ok != true || !mounted) return;
    final v =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    if (!_times.contains(v))
      setState(() => _times
        ..add(v)
        ..sort());
  }

  Future<void> _addNutrient() async {
    final left = _kNutrients.where((n) => !_n.containsKey(n.key)).toList();
    final k = await _showEnvSheet<String>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, 'Add a nutrient'),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final n in left)
                  _SettingsRow(null, n.label, 'Measured in ${n.unit}',
                      () => Navigator.pop(c, n.key),
                      chevron: false, divider: n != left.last),
              ]),
            ),
          ]),
    );
    if (k != null && mounted) setState(() => _n[k] = TextEditingController());
  }

  Widget _text(TextEditingController c, String hint, {int lines = 1}) =>
      TextField(
        controller: c,
        minLines: lines,
        maxLines: lines,
        maxLength: lines > 1 ? 300 : 60,
        textCapitalization: TextCapitalization.sentences,
        onChanged: (_) => setState(() => _err = null),
        style: const TextStyle(fontSize: 17, color: _kInk),
        decoration: InputDecoration(
          counterText: '',
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFFB8B8BF)),
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E2E6))),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _kOrange)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    const head =
        TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: _kInk);
    Widget day(int i) {
      final on = _days.isEmpty || _days.contains(i);
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: const [
            'Monday',
            'Tuesday',
            'Wednesday',
            'Thursday',
            'Friday',
            'Saturday',
            'Sunday'
          ][i - 1],
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() {
              if (_days.isEmpty) _days.addAll(const {1, 2, 3, 4, 5, 6, 7});
              if (!_days.remove(i)) _days.add(i);
            }),
            child: SizedBox(
              height: 48,
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i - 1],
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                            color: on ? _kInk : const Color(0xFFB0B0B7))),
                    const SizedBox(height: 5),
                    Container(
                        height: 3,
                        width: 18,
                        decoration: BoxDecoration(
                            color: on ? _kOrange : Colors.transparent,
                            borderRadius: BorderRadius.circular(2))),
                  ]),
            ),
          ),
        ),
      );
    }

    String nutrientLabel(String k) =>
        const {
          'kcal': 'Calories',
          'protein': 'Protein',
          'carbs': 'Carbs',
          'fat': 'Fat'
        }[k] ??
        _kNutrients
            .firstWhere((n) => n.key == k,
                orElse: () => _Nutrient(k, k, '', ''))
            .label;
    String nutrientUnit(String k) =>
        const {'kcal': 'kcal', 'protein': 'g', 'carbs': 'g', 'fat': 'g'}[k] ??
        _kNutrients
            .firstWhere((n) => n.key == k,
                orElse: () => _Nutrient(k, k, '', ''))
            .unit;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                _pageHead(
                    context, s == null ? 'Add supplement' : 'Edit supplement'),
                _text(_name, 'Name'),
                if (s == null && _name.text.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(spacing: 18, children: [
                      for (final x in _suggest)
                        TextButton(
                            onPressed: () => setState(() => _name.text = x),
                            style: TextButton.styleFrom(
                                foregroundColor: _kOrange,
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(44, 40)),
                            child: Text(x,
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600))),
                    ]),
                  ),
                const SizedBox(height: 10),
                _fieldRow(
                    null,
                    'Amount',
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox(
                          width: 92,
                          child: _numField(_amount, '', 'Amount',
                              () => setState(() => _err = null))),
                      PopupMenuButton<String>(
                        tooltip: 'Unit',
                        color: Colors.white,
                        onSelected: (u) => setState(() => _unit = u),
                        itemBuilder: (_) => [
                          for (final u in _units)
                            PopupMenuItem(value: u, child: Text(u))
                        ],
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Row(children: [
                            Text(_unit, style: head),
                            const Icon(Icons.keyboard_arrow_down, color: _kInk)
                          ]),
                        ),
                      ),
                    ])),
                _fieldRow(
                    null,
                    'Only when needed',
                    Switch.adaptive(
                        value: _asNeeded,
                        activeColor: _kOrange,
                        onChanged: (v) => setState(() => _asNeeded = v))),
                if (!_asNeeded) ...[
                  const SizedBox(height: 18),
                  const Text('Days', style: head),
                  Row(children: [for (var i = 1; i <= 7; i++) day(i)]),
                  const SizedBox(height: 14),
                  const Text('Times', style: head),
                  if (_times.isEmpty)
                    const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text('Any time of day',
                            style: TextStyle(fontSize: 15, color: _kGray))),
                  for (final t in _times)
                    Row(children: [
                      Expanded(
                          child: Text(_slotLabel(t),
                              style:
                                  const TextStyle(fontSize: 17, color: _kInk))),
                      IconButton(
                          tooltip: 'Remove ${_slotLabel(t)}',
                          onPressed: () => setState(() => _times.remove(t)),
                          icon: const Icon(Icons.close_rounded, color: _kGray)),
                    ]),
                  if (_times.length < 4)
                    _SettingsRow(Icons.add, 'Add a time', '', _addTime,
                        chevron: false, divider: false),
                ],
                const SizedBox(height: 12),
                const Divider(height: 1, color: _kLine),
                if (!_showFacts)
                  _SettingsRow(
                      Icons.add,
                      'Nutrition facts',
                      'Optional. Copy them from the label.',
                      () => setState(() => _showFacts = true),
                      chevron: false)
                else ...[
                  const SizedBox(height: 16),
                  const Text('Nutrition facts', style: head),
                  const SizedBox(height: 2),
                  const Text(
                      'For the amount above. Leave blank what the label doesn’t say.',
                      style: TextStyle(fontSize: 14.5, color: _kGray)),
                  for (final k in _n.keys)
                    _fieldRow(
                        null,
                        nutrientLabel(k),
                        _numField(_n[k]!, nutrientUnit(k), nutrientLabel(k),
                            () => setState(() => _err = null))),
                  if (_kNutrients.any((n) => !_n.containsKey(n.key)))
                    _SettingsRow(Icons.add, 'Add a vitamin or other nutrient',
                        '', _addNutrient,
                        chevron: false, divider: false),
                  if (['kcal', 'protein', 'carbs', 'fat']
                      .any((k) => (_parseNum(_n[k]!) ?? 0) > 0))
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                          'Checking this off adds it to your calories for the day. Don’t log it as a food too.',
                          style: TextStyle(
                              fontSize: 14.5, height: 1.4, color: _kInk)),
                    ),
                ],
                const SizedBox(height: 18),
                _text(_notes, 'Notes (optional)', lines: 2),
                if (s != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                        onPressed: _remove,
                        style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFD32F2F),
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(44, 52)),
                        child: const Text('Remove from my routine',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600))),
                  ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20,
                mq.viewInsets.bottom > 0 ? 10 : mq.padding.bottom + 12),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_err != null)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(_err!,
                            style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFD32F2F)))),
                  _Btn(_busy ? 'Saving…' : 'Save', _busy ? null : _save,
                      kind: _BtnKind.orange, height: 56),
                ]),
          ),
        ]),
      ),
    );
  }
}

// ---------------- Calorie estimate ----------------
_EGoal? _eGoalOf(String g) => switch (g) {
      'lose_fat' || 'lose_weight' || 'lose' => _EGoal.lose,
      'build_muscle' || 'get_stronger' || 'muscle' => _EGoal.muscle,
      'improve_endurance' || 'improve_fitness' || 'perform' => _EGoal.perform,
      'gain' => _EGoal.gain,
      'maintain' => _EGoal.maintain,
      _ => null
    };

class _EstimatePage extends StatefulWidget {
  const _EstimatePage({required this.data});
  final _NxData data;
  @override
  State<_EstimatePage> createState() => _EstimatePageState();
}

class _EstimatePageState extends State<_EstimatePage> {
  final _age = TextEditingController(),
      _ft = TextEditingController(),
      _in = TextEditingController(),
      _cm = TextEditingController(),
      _w = TextEditingController();
  late final bool _metric =
      '${widget.data.user()['weight_unit_pref'] ?? ''}'.startsWith('k');
  late bool _cmH =
      '${widget.data.user()['length_unit_pref'] ?? (_metric ? 'cm' : 'in')}' ==
          'cm';
  String _sex = '';
  int _act = -1;
  _EGoal? _goal;
  bool? _guidance;
  Map<String, dynamic> _row = {};
  DateTime? _born;
  _Estimate? _res;
  bool _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    final kg = widget.data.weightKg?.call();
    if (kg != null) _w.text = _fmtN(_metric ? kg : kg * 2.20462);
    final was = widget.data.goal(DateTime.now())?['estimate'];
    if (was is Map) {
      _sex = '${was['sex'] ?? ''}';
      _act = _kActivity.indexWhere((a) => a.$1 == was['activity']);
      _goal = _eGoalOf('${was['wanted'] ?? ''}');
    }
    widget.data.estimateDefaults?.call().then((d) {
      if (!mounted) return;
      setState(() {
        final b = d['birthday'];
        if (b is Timestamp) _born = b.toDate();
        if (b is Timestamp && _age.text.isEmpty)
          _age.text = '${_ageOn(b.toDate(), DateTime.now())}';
        final cm = d['height_cm'];
        if (cm is num && cm > 0 && _cm.text.isEmpty && _ft.text.isEmpty) {
          _cm.text = _fmtN(cm.toDouble(), dp: 0);
          final inches = (cm / 2.54).round();
          _ft.text = '${inches ~/ 12}';
          _in.text = '${inches % 12}';
        }
        _goal ??= switch ('${d['primary_goal'] ?? ''}') {
          'lose_fat' || 'lose_weight' => _EGoal.lose,
          'build_muscle' || 'get_stronger' => _EGoal.muscle,
          'improve_endurance' || 'improve_fitness' => _EGoal.perform,
          _ => null,
        };
      });
    }).catchError((_) {});
  }

  @override
  void dispose() {
    for (final c in [_age, _ft, _in, _cm, _w]) {
      c.dispose();
    }
    super.dispose();
  }

  void _calculate() {
    final age = int.tryParse(_age.text.trim());
    final cm = _cmH
        ? _parseNum(_cm)
        : ((_parseNum(_ft) ?? 0) * 12 + (_parseNum(_in) ?? 0)) * 2.54;
    final w = _parseNum(_w);
    final kg = w == null ? null : (_metric ? w : w / 2.20462);
    final err = age == null || age < 10 || age > 110
        ? 'Check your age.'
        : cm == null || cm < 90 || cm > 260
            ? 'Check your height.'
            : kg == null || kg < 25 || kg > 400
                ? 'Check your weight.'
                : _sex.isEmpty
                    ? 'Choose an option for the formula.'
                    : _act < 0
                        ? 'Choose how active you are.'
                        : _goal == null
                            ? 'Choose your goal.'
                            : _guidance == null
                                ? 'Answer the health question.'
                                : null;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _err = err;
      _res = err != null
          ? null
          : _Estimate.of(
              age: age!,
              cm: cm!,
              kg: kg!,
              sex: _sex,
              activity: _kActivity[_act].$1,
              goal: _goal!,
              needsGuidance: _guidance!);
      if (err == null) {
        final now = DateTime.now();
        final known = _born;
        _row = EnvisionDashboard.calorieGoal(
                born: known != null && _ageOn(known, now) == age
                    ? known
                    : DateTime(now.year - age!, now.month, now.day),
                cm: cm!,
                kg: kg!,
                loggedKg: widget.data.weightKg?.call(),
                sex: _sex,
                activity: _kActivity[_act].$1,
                goal: _goal!.name)
            .row;
      }
    });
  }

  Future<void> _save() async {
    final r = _res!;
    setState(() => _busy = true);
    final now = DateTime.now();
    final uid = _NutStore._me ?? 'me';
    final me = FirebaseFirestore.instance.collection('users').doc(uid);
    // One goal per day: a goal already set today is updated, the same way the goal sheet does it. Two for the same day
    // would let the older one win after the next change.
    final cur = widget.data.goal(now);
    final t = cur?['effective_date'], ref = cur?['__ref'];
    final path = t is Timestamp &&
            DateUtils.isSameDay(t.toDate(), now) &&
            ref is DocumentReference
        ? ref.path
        : 'nutrition_goals/self_${uid}_${_ymd(now)}';
    try {
      final ok = await _NxStore.save([
        (
          path,
          {
            'created_by': me,
            'updated_by': me,
            'effective_date':
                Timestamp.fromDate(DateTime(now.year, now.month, now.day)),
            'calories': r.target,
            'protein': r.protein,
            'carbs': r.carbs,
            'fat': r.fat,
            'mode': 'custom',
            'source': 'estimate',
            'estimate': {
              'formula': 'mifflin_st_jeor',
              'resting': r.bmr,
              'maintenance': r.maintenance,
              'goal': r.goal.name,
              'activity': _kActivity[_act].$1,
              ...?(_row['estimate'] as Map<String, dynamic>?)
            },
          }
        )
      ]);
      if (!mounted) return;
      _nxSaved(context, ok);
      Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        _nxFailed(context);
      }
    }
  }

  Widget _pick(String title, bool on, VoidCallback tap, {String sub = ''}) =>
      Semantics(
        button: true,
        selected: on,
        label: sub.isEmpty ? title : '$title. $sub',
        excludeSemantics: true,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              tap();
              _err = null;
            });
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: _kLine))),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight:
                                  on ? FontWeight.w700 : FontWeight.w500,
                              color: _kInk)),
                      if (sub.isNotEmpty)
                        Text(sub,
                            style:
                                const TextStyle(fontSize: 14.5, color: _kGray)),
                    ]),
              ),
              if (on)
                const Icon(Icons.check_rounded, color: _kOrange, size: 26),
            ]),
          ),
        ),
      );

  Widget _head(String t, [String sub = '']) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 2),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: _serif(24)),
          if (sub.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(sub,
                    style: const TextStyle(
                        fontSize: 14.5, height: 1.4, color: _kGray))),
        ]),
      );

  Widget _form() {
    void clear() => setState(() => _err = null);
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          _pageHead(context, 'Estimate calories'),
          const Text(
              'A starting point from your body, activity and goal. You and your coach can change it any time.',
              style: TextStyle(fontSize: 16, height: 1.4, color: _kGray)),
          const SizedBox(height: 8),
          _fieldRow(null, 'Age', _numField(_age, 'years', 'Age', clear)),
          _fieldRow(
              null,
              'Height',
              _cmH
                  ? _numField(_cm, 'cm', 'Height in centimeters', clear)
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox(
                          width: 84,
                          child: _numField(_ft, 'ft', 'Feet', clear)),
                      const SizedBox(width: 8),
                      SizedBox(
                          width: 84,
                          child: _numField(_in, 'in', 'Inches', clear)),
                    ])),
          _fieldRow(null, 'Weight',
              _numField(_w, _metric ? 'kg' : 'lbs', 'Weight', clear)),
          _head('For the formula',
              'The formula has a male and a female version, based on average body composition. We save your choice only to keep your target up to date.'),
          _pick('Female', _sex == 'female', () => _sex = 'female'),
          _pick('Male', _sex == 'male', () => _sex = 'male'),
          _pick('Prefer not to say', _sex == 'none', () => _sex = 'none',
              sub: 'Uses the midpoint'),
          _head('Activity'),
          for (final (i, a) in _kActivity.indexed)
            _pick(a.$2, _act == i, () => _act = i, sub: a.$3),
          _head('Goal'),
          for (final g in _EGoal.values)
            _pick(_kEGoalLabel[g]!, _goal == g, () => _goal = g),
          _head('Do any of these apply to you?',
              'Pregnant or breastfeeding, a current or past eating disorder, or a condition that affects how you should eat. We don’t save your answer.'),
          _pick('No', _guidance == false, () => _guidance = false),
          _pick('Yes', _guidance == true, () => _guidance = true),
        ]);
  }

  Widget _result(_Estimate r) {
    if (r.blocked.isNotEmpty) {
      return ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          children: [
            _pageHead(context, 'Your target'),
            const SizedBox(height: 10),
            Text(r.blocked,
                style:
                    const TextStyle(fontSize: 18, height: 1.45, color: _kInk)),
          ]);
    }
    final diff = r.target - r.maintenance;
    final per = (_metric ? r.weeklyKg : r.weeklyKg * 2.20462).abs();
    final direction = diff.abs() < 30
        ? 'This should keep your weight about steady.'
        : 'At first, expect to ${diff < 0 ? 'lose' : 'gain'} roughly ${_fmtN(per)} ${_metric ? 'kg' : (_fmtN(per) == '1' ? 'lb' : 'lbs')} a week. It varies from person to person and changes over time.';
    Widget line(String l, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          Expanded(
              child: Text(l,
                  style: const TextStyle(fontSize: 16.5, color: _kInk))),
          Text(v,
              style: const TextStyle(
                  fontSize: 16.5, fontWeight: FontWeight.w600, color: _kInk)),
        ]));
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          _pageHead(context, 'Your target'),
          const SizedBox(height: 6),
          const Text('Daily calories',
              style: TextStyle(fontSize: 15, color: _kGray)),
          Text.rich(TextSpan(children: [
            TextSpan(text: _fmtThousands(r.target), style: _serif(52)),
            const TextSpan(
                text: ' kcal', style: TextStyle(fontSize: 18, color: _kInk)),
          ])),
          const SizedBox(height: 6),
          Text(r.note.isNotEmpty ? r.note : direction,
              style: const TextStyle(fontSize: 16, height: 1.4, color: _kGray)),
          const SizedBox(height: 18),
          Row(children: [
            for (final (l, v) in [
              ('Protein', r.protein),
              ('Carbs', r.carbs),
              ('Fat', r.fat)
            ])
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(l,
                        style: const TextStyle(fontSize: 14.5, color: _kGray)),
                    Text('$v g', style: _serif(28)),
                  ])),
          ]),
          const SizedBox(height: 16),
          const Divider(height: 1, color: _kLine),
          line('Resting energy', '${_fmtThousands(r.bmr)} kcal'),
          const Divider(height: 1, color: _kLine),
          line('To keep your weight', '${_fmtThousands(r.maintenance)} kcal'),
          const Divider(height: 1, color: _kLine),
          line(
              'Change for your goal',
              diff == 0
                  ? 'None'
                  : '${diff < 0 ? '−' : '+'}${_fmtThousands(diff.abs())} kcal'),
          const SizedBox(height: 14),
          const Text(
              'We update this as your logged weight changes, unless you or your coach set your own. Estimates can be off by 10% or more. Give it 2 to 3 weeks, then adjust to what you see. This isn’t medical advice.',
              style: TextStyle(fontSize: 14.5, height: 1.45, color: _kGray)),
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final r = _res;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Expanded(child: r == null ? _form() : _result(r)),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20,
                mq.viewInsets.bottom > 0 ? 10 : mq.padding.bottom + 12),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_err != null)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(_err!,
                            style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFD32F2F)))),
                  if (r == null)
                    _Btn('See my estimate', _calculate,
                        kind: _BtnKind.orange, height: 56)
                  else ...[
                    if (r.blocked.isEmpty)
                      _Btn(_busy ? 'Saving…' : 'Use this target',
                          _busy ? null : _save,
                          kind: _BtnKind.orange, height: 56),
                    TextButton(
                        onPressed: () => setState(() => _res = null),
                        style: TextButton.styleFrom(
                            foregroundColor: _kInk,
                            minimumSize: const Size(44, 50)),
                        child: const Text('Change my answers',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600))),
                  ],
                ]),
          ),
        ]),
      ),
    );
  }
}
