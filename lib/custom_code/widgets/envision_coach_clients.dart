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

import '/auth/firebase_auth/auth_util.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

// ================= Coach app: shared base =================
// The phone calls the same Cloud Functions as the coach web dashboard. Every call re-checks on the server that the
// signed-in person is a coach and that the client is on their team, so nothing here decides who may see what.

typedef _CaCall = Future<Map<String, dynamic>> Function(
    String fn, Map<String, dynamic> data);

/// Test hook: replaced by the test files.
_CaCall _caCall = _caCallReal;

Future<Map<String, dynamic>> _caCallReal(
    String fn, Map<String, dynamic> data) async {
  final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
      .httpsCallable(fn,
          options: HttpsCallableOptions(timeout: const Duration(seconds: 60)))
      .call(data);
  // Callables return Map<Object?, Object?>; a JSON round trip gives plain typed maps and lists.
  final d = jsonDecode(jsonEncode(r.data ?? {}));
  return d is Map<String, dynamic> ? d : <String, dynamic>{};
}

Future<Map<String, dynamic>> _dash(String action,
        [Map<String, dynamic> p = const {}]) =>
    _caCall('dashboardApi', {
      'action': action,
      'tzOffsetMin': -DateTime.now().timeZoneOffset.inMinutes,
      ...p
    });
Future<Map<String, dynamic>> _progs(String action,
        [Map<String, dynamic> p = const {}]) =>
    _caCall('programsApi', {'action': action, ...p});

String _caCode(Object e) => e is FirebaseException
    ? e.code
    : (e is TimeoutException ? 'deadline-exceeded' : 'unknown');

bool _caOffline(Object e) {
  if (const {'unavailable', 'deadline-exceeded', 'network-request-failed'}
      .contains(_caCode(e))) return true;
  final t = '$e'.toLowerCase();
  return t.contains('offline') ||
      t.contains('network') ||
      t.contains('socketexception') ||
      t.contains('connection');
}

/// What to tell the coach. The server writes its messages for people, so those are used as they are.
String _caErr(Object e,
    [String fallback = 'Something went wrong. Please try again.']) {
  if (_caOffline(e))
    return 'You’re offline or the connection is weak. Try again in a moment.';
  if (e is FirebaseFunctionsException &&
      !const {'internal', 'unknown', 'not-found'}.contains(e.code) &&
      (e.message ?? '').trim().isNotEmpty) {
    return e.message!.trim();
  }
  return fallback;
}

// ----- small readers for JSON from the server -----
List<Map<String, dynamic>> _ml(dynamic v) => v is List
    ? v.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
    : <Map<String, dynamic>>[];
Map<String, dynamic> _mm(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
String _st(dynamic v) => v is String ? v : (v == null ? '' : '$v');
double? _nn(dynamic v) => v is num && v.isFinite ? v.toDouble() : null;
int _ni(dynamic v) => v is num && v.isFinite ? v.round() : 0;
DateTime? _ts(dynamic v) => v is String
    ? DateTime.tryParse(v)?.toLocal()
    : (v is Timestamp ? v.toDate() : null);

// ----- dates -----
DateTime _d0([DateTime? t]) {
  final n = t ?? DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

DateTime _plus(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);
String _ymd(DateTime d) =>
    '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
DateTime _unYmd(String s) =>
    DateTime.tryParse(s.length > 10 ? s.substring(0, 10) : s) ?? _d0();
const _kMonths = [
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
const _kDays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday'
];
String _shortDate(DateTime d) =>
    '${_kMonths[d.month - 1].substring(0, 3)} ${d.day}${d.year == DateTime.now().year ? '' : ', ${d.year}'}';

/// "Tomorrow", "Today", "Yesterday" or "Wed, Dec 16".
String _dayName(DateTime d) =>
    _d0(d) == _plus(_d0(), 1) ? 'Tomorrow' : _dayLabel(d);

String _ago(DateTime? t) {
  if (t == null) return '';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  if (d.inDays == 1) return 'yesterday';
  if (d.inDays < 7) return '${d.inDays} days ago';
  return _shortDate(t);
}

String _plural(int n, String one, [String? many]) =>
    '$n ${n == 1 ? one : many ?? '${one}s'}';
String _firstName(String n) => n.trim().split(RegExp(r'\s+')).first;

// ----- workout states (same words as the web dashboard) -----
const Map<String, String> _kStateLabel = {
  'none': 'Nothing planned',
  'rest': 'Rest day',
  'upcoming': 'Upcoming',
  'not_started': 'Not started',
  'in_progress': 'In progress',
  'paused': 'Paused',
  'partial': 'Partly done',
  'completed': 'Completed',
  'missed': 'Missed',
};
const _kRed = Color(0xFFC62828);
Color _stateColor(String s) => switch (s) {
      'completed' => _kGreen,
      'missed' => _kRed,
      'in_progress' || 'paused' || 'partial' => _kOrange,
      _ => _kGray
    };

// ----- what coaches specialise in (same list and legacy names as the web's specializations.ts) -----
const List<String> _kSpecs = [
  'Strength',
  'Bodybuilding',
  'Sports',
  'Rehab',
  'Nutrition'
];
const Map<String, String> _kLegacySpecs = {
  'strength & conditioning': 'Strength',
  'powerlifting': 'Strength',
  'bodybuilding & hypertrophy': 'Bodybuilding',
  'sports performance': 'Sports',
  'endurance': 'Sports',
  'mobility & rehab': 'Rehab',
  'nutrition coaching': 'Nutrition',
};
List<String> _parseSpecs(dynamic v) {
  final parts = (v is List ? v.map((e) => '$e') : _st(v).split(','))
      .map((e) => e.trim().toLowerCase());
  final found = {
    for (final p in parts)
      _kSpecs.firstWhere((s) => s.toLowerCase() == p,
          orElse: () => _kLegacySpecs[p] ?? ''),
  };
  return _kSpecs.where(found.contains).toList();
}

String _specsText(dynamic v) {
  final l = _parseSpecs(v);
  return l.isEmpty ? _st(v) : l.join(', ');
}

// ----- session -----

/// The signed-in coach. Cleared on sign-out so nothing of one coach's is ever shown to another.
class _CaMe extends ChangeNotifier {
  String uid = '';

  /// From the sign-in itself (Google or Apple), to prefill setup.
  String email = '', authName = '', authPhoto = '';
  Map<String, dynamic> user = {};
  bool ready = false;
  int unread = 0;
  bool newActivity = false;

  String get name => _st(user['display_name']).trim();
  String get photo => _st(user['photo_url']).trim();
  String get business => _st(user['gymName']).trim();

  /// Same rule as the web: onboarding is finished when the server says the last step is done.
  bool get onboarded => user['coachOnboardingStep'] == 'complete';

  void set(
      {String? uid,
      Map<String, dynamic>? user,
      int? unread,
      bool? newActivity}) {
    if (uid != null && uid != this.uid) clear(uid);
    if (user != null) {
      this.user = user;
      ready = true;
    }
    if (unread != null) this.unread = unread;
    if (newActivity != null) this.newActivity = newActivity;
    notifyListeners();
  }

  void clear([String next = '']) {
    uid = next;
    user = {};
    email = authName = authPhoto = '';
    ready = false;
    unread = 0;
    newActivity = false;
    _CaLoadState.memory.clear();
    _kChatDrafts.clear();
  }
}

final _CaMe _me = _CaMe();

// ----- loading, empty, error and offline states -----

/// Loads one server answer and shows it: grey placeholders while loading, a retry when it fails, and what was last
/// loaded (clearly marked) when the phone is offline. Answers are kept in memory, so going back is instant.
class _CaLoad extends StatefulWidget {
  const _CaLoad(
      {super.key,
      required this.id,
      required this.load,
      required this.builder,
      this.rows = 5,
      this.what = 'this'});
  final String id, what;
  final int rows;
  final Future<Map<String, dynamic>> Function() load;
  final Widget Function(BuildContext context, Map<String, dynamic> data)
      builder;
  @override
  State<_CaLoad> createState() => _CaLoadState();
}

class _CaLoadState extends State<_CaLoad> {
  static final Map<String, Map<String, dynamic>> memory = {};
  static final Set<_CaLoadState> live = {};
  Object? _err;
  int _run = 0;

  Map<String, dynamic>? get _data => memory[widget.id];

  @override
  void initState() {
    super.initState();
    live.add(this);
    reload();
  }

  @override
  void didUpdateWidget(covariant _CaLoad old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) {
      _err = null;
      reload();
    }
  }

  @override
  void dispose() {
    live.remove(this);
    super.dispose();
  }

  Future<void> reload() async {
    final run = ++_run, id = widget.id, uid = _me.uid;
    try {
      final d = await widget.load();
      if (uid != _me.uid) return; // signed out meanwhile
      memory[id] = d;
      if (mounted && run == _run) setState(() => _err = null);
    } catch (e) {
      debugPrint('coach load $id: ${_caCode(e)}');
      if (mounted && run == _run) setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) {
      return _err == null
          ? _CaSkeleton(rows: widget.rows)
          : _CaError(
              offline: _caOffline(_err!),
              message: _caErr(_err!, 'We couldn’t load ${widget.what}.'),
              onRetry: () {
                setState(() => _err = null);
                reload();
              });
    }
    return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_err != null)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Row(children: [
                  const Icon(Icons.cloud_off_outlined, size: 18, color: _kGray),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(
                          _caOffline(_err!)
                              ? 'You’re offline. Showing what was last loaded.'
                              : 'Couldn’t update. Showing what was last loaded.',
                          style: const TextStyle(fontSize: 14, color: _kGray))),
                  TextButton(
                      onPressed: reload,
                      style: TextButton.styleFrom(
                          foregroundColor: _kOrange,
                          minimumSize: const Size(44, 40)),
                      child: const Text('Retry',
                          style: TextStyle(fontWeight: FontWeight.w600))),
                ]),
              ),
            ),
          widget.builder(context, d),
        ]);
  }
}

/// Reloads everything on screen whose id starts with one of [ids] (after a change, or pull to refresh) and forgets the
/// rest, so it loads fresh next time.
Future<void> _caRefresh(List<String> ids) async {
  bool hit(String k) => ids.any(k.startsWith);
  final shown = _CaLoadState.live.where((s) => hit(s.widget.id)).toList();
  final keep = shown.map((s) => s.widget.id).toSet();
  _CaLoadState.memory.removeWhere((k, _) => hit(k) && !keep.contains(k));
  await Future.wait(shown.map((s) => s.reload()));
}

class _CaSkeleton extends StatelessWidget {
  const _CaSkeleton({this.rows = 5});
  final int rows;
  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
            color: const Color(0xFFF0F0F2),
            borderRadius: BorderRadius.circular(h / 2)));
    return Semantics(
      label: 'Loading',
      child: _Pulse(
        child: Column(children: [
          for (var i = 0; i < rows; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(children: [
                Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                        color: Color(0xFFF0F0F2), shape: BoxShape.circle)),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      bar(i.isEven ? 150 : 120, 13),
                      const SizedBox(height: 9),
                      bar(i.isEven ? 210 : 180, 11),
                    ])),
              ]),
            ),
        ]),
      ),
    );
  }
}

class _CaError extends StatelessWidget {
  const _CaError(
      {required this.message, required this.onRetry, this.offline = false});
  final String message;
  final bool offline;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => _CaEmpty(
      icon: offline ? Icons.cloud_off_outlined : Icons.error_outline_rounded,
      title: offline ? 'You’re offline' : 'That didn’t load',
      body: offline ? 'Check your connection, then try again.' : message,
      action: 'Try again',
      onAction: onRetry);
}

class _CaEmpty extends StatelessWidget {
  const _CaEmpty(
      {required this.icon,
      required this.title,
      required this.body,
      this.action,
      this.onAction});
  final IconData icon;
  final String title, body;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 34, color: _kInk),
          const SizedBox(height: 14),
          Text(title, style: _serif(23), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(body,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, height: 1.4, color: _kGray)),
          if (action != null) ...[
            const SizedBox(height: 18),
            SizedBox(
                width: 220,
                child: _Btn(action!, onAction,
                    kind: _BtnKind.orange, height: 50, radius: 25)),
          ],
        ]),
      );
}

/// One quiet line for a section with nothing in it.
Widget _caNone(String t) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Text(t,
        style: const TextStyle(fontSize: 16, height: 1.4, color: _kGray)));

// ----- page frames -----

Route<T> _caRoute<T>(Widget w) => _nutRoute<T>(w);
Future<T?> _push<T>(BuildContext c, Widget w) =>
    Navigator.of(c, rootNavigator: true).push<T>(_caRoute<T>(w));

/// A nested screen: back arrow, optional actions, serif title, then the content on the background.
class _CaPage extends StatelessWidget {
  const _CaPage(
      {this.title,
      this.sub,
      required this.children,
      this.refresh = const [],
      this.trailing,
      this.bottom,
      this.fab,
      this.onBack,
      this.controller});
  final String? title, sub;
  final List<Widget> children;
  final List<String> refresh;
  final Widget? trailing, bottom, fab;
  final VoidCallback? onBack;
  final ScrollController? controller;
  @override
  Widget build(BuildContext context) {
    final list = ListView(
      controller: controller,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          28 +
              (bottom == null ? MediaQuery.of(context).padding.bottom : 0) +
              (fab == null ? 0 : 70)),
      children: [
        if (title != null)
          Semantics(header: true, child: Text(title!, style: _serif(32))),
        if (sub != null)
          Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(sub!,
                  style: const TextStyle(
                      fontSize: 16, height: 1.4, color: _kGray))),
        ...children,
      ],
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        floatingActionButton: fab,
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            _wkBackRow(context, onBack: onBack, trailing: trailing),
            Expanded(
                child: refresh.isEmpty
                    ? list
                    : RefreshIndicator(
                        color: _kOrange,
                        backgroundColor: Colors.white,
                        onRefresh: () => _caRefresh(refresh),
                        child: list)),
            if (bottom != null) bottom!,
          ]),
        ),
      ),
    );
  }
}

/// A tappable row on the background with a thin divider.
class _CaRow extends StatelessWidget {
  const _CaRow(
      {super.key,
      this.leading,
      required this.title,
      this.sub = '',
      this.value = '',
      this.valueColor = _kGray,
      this.onTap,
      this.chevron = true,
      this.bold = false,
      this.subLines = 2,
      this.trailing,
      this.divider = true});
  final Widget? leading, trailing;
  final String title, sub, value;
  final Color valueColor;
  final VoidCallback? onTap;
  final bool chevron, bold, divider;
  final int subLines;
  @override
  Widget build(BuildContext context) {
    final row = Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
          border:
              divider ? const Border(bottom: BorderSide(color: _kLine)) : null),
      child: Row(children: [
        if (leading != null) ...[leading!, const SizedBox(width: 14)],
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                        color: _kInk)),
                if (sub.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(sub,
                        maxLines: subLines,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 15,
                            height: 1.3,
                            color: bold ? _kInk : _kGray)),
                  ),
              ]),
        ),
        if (value.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Text(value,
                  style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: valueColor))),
        if (trailing != null) trailing!,
        if (chevron && onTap != null)
          const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(Icons.chevron_right_rounded, size: 24, color: _kInk)),
      ]),
    );
    if (onTap == null) return MergeSemantics(child: row);
    if (trailing != null)
      return GestureDetector(
          behavior: HitTestBehavior.opaque, onTap: onTap, child: row);
    return Semantics(
      button: true,
      label: [title, sub, value].where((t) => t.isNotEmpty).join('. '),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
          behavior: HitTestBehavior.opaque, onTap: onTap, child: row),
    );
  }
}

Widget _caSearch(
        TextEditingController c, String hint, VoidCallback onChanged) =>
    Container(
      height: 50,
      padding: const EdgeInsets.only(left: 14, right: 4),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: const Color(0xFFE2E2E6))),
      child: Row(children: [
        const Icon(Icons.search, color: _kInk, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: c,
            onChanged: (_) => onChanged(),
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: 16.5, color: _kInk),
            decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: const TextStyle(color: _kGray)),
          ),
        ),
        if (c.text.isNotEmpty)
          IconButton(
              onPressed: () {
                c.clear();
                onChanged();
              },
              tooltip: 'Clear',
              icon: const Icon(Icons.close, size: 20, color: _kGray)),
      ]),
    );

/// A labelled text field with a thin outline.
class _CaField extends StatelessWidget {
  const _CaField(this.label, this.c,
      {this.hint = '',
      this.lines = 1,
      this.max,
      this.onChanged,
      this.keyboard,
      this.caps = TextCapitalization.sentences,
      this.error,
      this.enabled = true});
  final String label, hint;
  final String? error;
  final TextEditingController c;
  final int lines;
  final int? max;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboard;
  final TextCapitalization caps;
  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c));
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(
                fontSize: 15.5, fontWeight: FontWeight.w600, color: _kInk)),
        const SizedBox(height: 8),
        Semantics(
          label: label,
          child: TextField(
            controller: c,
            enabled: enabled,
            minLines: lines,
            maxLines: lines == 1 ? 1 : lines + 5,
            onChanged: onChanged,
            keyboardType:
                keyboard ?? (lines > 1 ? TextInputType.multiline : null),
            textCapitalization: caps,
            inputFormatters: [
              if (max != null) LengthLimitingTextInputFormatter(max)
            ],
            style: const TextStyle(fontSize: 17, height: 1.35, color: _kInk),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Color(0xFFA9A9B0)),
              errorText: error,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
              enabledBorder: b(const Color(0xFFE2E2E6)),
              disabledBorder: b(const Color(0xFFEEEEF0)),
              focusedBorder: b(_kOrange),
              errorBorder: b(_kRed),
              focusedErrorBorder: b(_kRed),
            ),
          ),
        ),
      ]),
    );
  }
}

Widget _caCheck(bool on) => AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
          color: on ? _kOrange : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
              color: on ? _kOrange : const Color(0xFFC9C9CF), width: 1.6)),
      child: on
          ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
          : null,
    );

/// A choice row with a check at the end.
Widget _caChoice(String label, bool on, VoidCallback onTap,
        {Widget? leading, String sub = ''}) =>
    Semantics(
      button: true,
      selected: on,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: _CaRow(
            leading: leading, title: label, sub: sub, trailing: _caCheck(on)),
      ),
    );

Widget _caIconBtn(IconData i, String tip, VoidCallback? f) => IconButton(
    onPressed: f,
    tooltip: tip,
    icon: Icon(i, size: 26, color: _kInk),
    constraints: const BoxConstraints(minWidth: 44, minHeight: 44));

Widget _caLink(String t, VoidCallback? f, {Color color = _kOrange}) =>
    TextButton(
        onPressed: f,
        style: TextButton.styleFrom(
            foregroundColor: color,
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 4)),
        child: Text(t,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)));

/// Asks before something that can't be undone or that the client will see.
Future<bool> _caConfirm(
        BuildContext context, String title, String body, String yes,
        {bool danger = false}) async =>
    await _showEnvSheet<bool>(
      context,
      (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(c, title),
            const SizedBox(height: 8),
            Text(body,
                style: const TextStyle(
                    fontSize: 16.5, height: 1.45, color: _kInk)),
            const SizedBox(height: 22),
            _Btn(yes, () => Navigator.pop(c, true),
                kind: danger ? _BtnKind.black : _BtnKind.orange,
                height: 54,
                radius: 27),
            const SizedBox(height: 4),
            Center(
                child: _caLink('Cancel', () => Navigator.pop(c, false),
                    color: _kInk)),
          ]),
    ) ??
    false;

/// A list of actions in a sheet: black outline icons on the background. Returns the chosen key.
Future<String?> _caMenu(BuildContext context, String title,
        List<(String, IconData, String)> items,
        {String? sub}) =>
    _showEnvSheet<String>(
      context,
      (c) => SingleChildScrollView(
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHead(c, title, sub),
              const SizedBox(height: 6),
              for (final (key, icon, label) in items)
                _SettingsRow(icon, label, '', () => Navigator.pop(c, key),
                    divider: key != items.last.$1),
            ]),
      ),
    );

/// Date picker that also allows future days (schedules).
Future<DateTime?> _caPickDay(BuildContext context, DateTime current,
    {DateTime? min, DateTime? max, String title = 'Date'}) {
  final lo = min ?? _plus(_d0(), -730), hi = max ?? _plus(_d0(), 365);
  final start =
      current.isBefore(lo) ? lo : (current.isAfter(hi) ? hi : current);
  var picked = start;
  return _showEnvSheet<DateTime>(
    context,
    (c) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sheetHead(c, title),
          SizedBox(
            height: 200,
            child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime: start,
                minimumDate: lo,
                maximumDate: hi,
                onDateTimeChanged: (d) => picked = d),
          ),
          const SizedBox(height: 10),
          Row(children: [
            if (!_d0().isBefore(lo) && !_d0().isAfter(hi)) ...[
              Expanded(
                  child: _Btn('Today', () => Navigator.pop(c, _d0()),
                      kind: _BtnKind.outline, height: 54, radius: 27)),
              const SizedBox(width: 12),
            ],
            Expanded(
                child: _Btn('Done', () => Navigator.pop(c, _d0(picked)),
                    kind: _BtnKind.orange, height: 54, radius: 27)),
          ]),
        ]),
    maxHeight: 0.6,
  );
}

/// Runs a change, tells the coach how it went, and stops double taps. Returns null when it failed.
Future<Map<String, dynamic>?> _caDo(
    BuildContext context, Future<Map<String, dynamic>> Function() f,
    {String ok = '', String fail = 'That didn’t save'}) async {
  try {
    final r = await f();
    if (ok.isNotEmpty && context.mounted) _envBanner(context, 'success', ok);
    return r;
  } catch (e) {
    if (context.mounted) _envBanner(context, 'error', fail, message: _caErr(e));
    return null;
  }
}

/// A photo from the camera or library, resized on the phone.
Future<Uint8List?> _caPhoto(BuildContext context, {bool camera = false}) async {
  try {
    final x = await ImagePicker().pickImage(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85);
    return x == null ? null : await x.readAsBytes();
  } catch (_) {
    if (context.mounted) {
      _envBanner(context, 'error', 'Couldn’t open your photos',
          message: 'Check Envision’s permissions in Settings.');
    }
    return null;
  }
}

/// Used by the shared chat screen for "Take a photo".
Future<Uint8List?> _cameraBytes(BuildContext context) =>
    _caPhoto(context, camera: true);

// ================= Coach app: frame, Today, Clients =================

/// Everything a coach sees on the phone. Same widget name and page as before (EnvisionCoachPro).
class EnvisionCoachClients extends StatefulWidget {
  const EnvisionCoachClients({super.key, this.width, this.height});
  final double? width;
  final double? height;
  @override
  State<EnvisionCoachClients> createState() => _EnvisionCoachClientsState();
}

class _EnvisionCoachClientsState extends State<EnvisionCoachClients>
    with WidgetsBindingObserver {
  final List<StreamSubscription> _subs = [];
  Timer? _deb;
  int _tab = 0;
  String _clientFilter = 'all';
  DateTime _day = _d0();
  bool _left = false;
  bool _setup = false; // stays on until the coach taps "Go to dashboard"
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _me.addListener(_changed);
    _listen();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _me.removeListener(_changed);
    _deb?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Back from the background: today may be a new day, and clients may have logged things.
    if (s == AppLifecycleState.resumed && _me.onboarded)
      _caRefresh(const ['overview', 'inbox']);
  }

  void _listen() {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    _me.set(uid: u.uid);
    _me.email = u.email ?? '';
    _me.authName = u.displayName ?? '';
    _me.authPhoto = u.photoURL ?? '';
    final db = FirebaseFirestore.instance;
    final ref = db.collection('users').doc(u.uid);
    _subs.add(ref.snapshots().listen((s) {
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != u.uid) return;
      final d = s.data() ?? <String, dynamic>{};
      if (s.exists && d['role'] == 'client') {
        if (!_left) {
          _left = true;
          context.goNamed('EnvisionDashboard');
        }
        return;
      }
      if (!s.exists && s.metadata.isFromCache) return;
      _me.set(user: d);
      if (!_me.onboarded) _setup = true;
      if (_failed) setState(() => _failed = false);
    }, onError: (_) {
      if (mounted && !_me.ready) setState(() => _failed = true);
    }));
    // New or read messages: unread badge now, inbox shortly after.
    _subs.add(db
        .collection('messages')
        .where('coachRef', isEqualTo: ref)
        .where('read', isEqualTo: false)
        .snapshots()
        .listen((s) {
      if (!mounted || _me.uid != u.uid) return;
      final n = s.docs
          .where(
              (d) => (d.data()['senderRef'] as DocumentReference?)?.id != u.uid)
          .length;
      _me.set(unread: n);
      _deb?.cancel();
      _deb = Timer(
          const Duration(milliseconds: 600), () => _caRefresh(const ['inbox']));
    }, onError: (_) {}));
  }

  void _go(int tab, {String filter = 'all'}) => setState(() {
        _tab = tab;
        _clientFilter = filter;
      });

  @override
  Widget build(BuildContext context) {
    final top = MediaQueryData.fromView(View.of(context)).padding.top;
    Widget body;
    if (!_me.ready) {
      body = Center(
          child: _failed
              ? _CaError(
                  offline: true,
                  message:
                      'We couldn’t load your account. Check your connection.',
                  onRetry: () {
                    for (final s in _subs) {
                      s.cancel();
                    }
                    _subs.clear();
                    setState(() => _failed = false);
                    _listen();
                  })
              : const CircularProgressIndicator(
                  color: _kOrange, strokeWidth: 2.5));
    } else if (_setup) {
      body = _CoachSetupFlow(onDone: () => setState(() => _setup = false));
    } else {
      body = _shell(context);
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: 'Geist', color: _kInk),
        child: Stack(clipBehavior: Clip.none, children: [
          // The page behind has a dark background; this keeps the status bar area white like the rest.
          Positioned(
              top: -top,
              left: 0,
              right: 0,
              height: top + 1,
              child: const ColoredBox(color: Colors.white)),
          Positioned.fill(child: Material(color: Colors.white, child: body)),
        ]),
      ),
    );
  }

  Widget _shell(BuildContext context) {
    final page = switch (_tab) {
      0 => _TodayTab(
          day: _day,
          onDay: (d) => setState(() => _day = d),
          onAll: () => _go(1),
          onAttention: () => _go(1, filter: 'attention')),
      1 => _ClientsTab(key: ValueKey(_clientFilter), filter: _clientFilter),
      2 => const _InboxTab(),
      _ => const _ProfileTab(),
    };
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 14, 0),
        child: _HomeHeader(
          greeting: '',
          name: _me.name,
          avatarUrl: _me.photo,
          avatarName: _me.name,
          unread: _me.newActivity,
          onCalendar: () async {
            final d = await _caPickDay(context, _day, title: 'Choose a day');
            if (d != null && mounted) {
              setState(() {
                _day = d;
                _tab = 0;
              });
            }
          },
          onNotifications: () => _push(context, const _ActivityPage()),
          onProfile: () => _go(3),
        ),
      ),
      Expanded(child: page),
      if (MediaQuery.of(context).viewInsets.bottom == 0)
        _CoachNav(
            tab: _tab,
            unread: _me.unread,
            onTab: _go,
            onPlus: () => _plusSheet(context)),
    ]);
  }
}

class _CoachNav extends StatelessWidget {
  const _CoachNav(
      {required this.tab,
      required this.unread,
      required this.onTab,
      required this.onPlus});
  final int tab, unread;
  final ValueChanged<int> onTab;
  final VoidCallback onPlus;

  Widget _item(int i, IconData off, IconData on, String label) {
    final active = i == tab;
    final badge = i == 2 && unread > 0;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: badge ? '$label, $unread unread' : label,
        excludeSemantics: true,
        onTap: () => onTab(i),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTab(i),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Stack(clipBehavior: Clip.none, children: [
              Icon(active ? on : off, size: 26, color: active ? _kInk : _kGray),
              if (badge)
                Positioned(
                  right: -9,
                  top: -5,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    height: 18,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                        color: _kOrange,
                        borderRadius: BorderRadius.circular(9)),
                    child: Text(unread > 99 ? '99+' : '$unread',
                        style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ),
                ),
            ]),
            const SizedBox(height: 3),
            Text(label,
                maxLines: 1,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    color: active ? _kInk : _kGray)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFEDEDEF)))),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 6),
          child: SizedBox(
            height: 60,
            child: Row(children: [
              _item(0, Icons.today_outlined, Icons.today_rounded, 'Today'),
              _item(1, Icons.people_outline_rounded, Icons.people_rounded,
                  'Clients'),
              Expanded(
                child: Center(
                  child: Semantics(
                    button: true,
                    label: 'Quick actions',
                    excludeSemantics: true,
                    onTap: onPlus,
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        onPlus();
                      },
                      child: Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                              color: _kOrange, shape: BoxShape.circle),
                          child: const Icon(Icons.add_rounded,
                              color: Colors.white, size: 30)),
                    ),
                  ),
                ),
              ),
              _item(2, Icons.chat_bubble_outline_rounded,
                  Icons.chat_bubble_rounded, 'Messages'),
              _item(3, Icons.person_outline_rounded, Icons.person_rounded,
                  'Profile'),
            ]),
          ),
        ),
      );
}

// ---------------- Today ----------------

Future<Map<String, dynamic>> _loadOverview(DateTime day) async {
  final o = await _dash('overview', {'date': _ymd(day)});
  if (_d0(day) == _d0()) _checkNewActivity(_ml(o['activity']));
  return o;
}

/// The bell's dot: something happened since the coach last opened Activity on this phone.
Future<void> _checkNewActivity(List<Map<String, dynamic>> feed) async {
  if (feed.isEmpty) return;
  final p = await SharedPreferences.getInstance();
  final seen = p.getString('coach_activity_seen_${_me.uid}') ?? '';
  _me.set(newActivity: _st(feed.first['at']).compareTo(seen) > 0);
}

/// "Isaac missed a scheduled workout" → "Missed a scheduled workout" (the name is already on the row).
String _withoutName(String text, String name) {
  final t = name.isNotEmpty && text.startsWith('$name ')
      ? text.substring(name.length + 1)
      : text;
  return _cap(t);
}

void _openAttention(BuildContext context, Map<String, dynamic> a) {
  final id = _st(a['clientId']);
  switch (_st(a['kind'])) {
    case 'video_review':
      _push(context, _ReviewPage(id: _st(a['ref'])));
    case 'missed_workout':
      _push(context, _ClientPage(id: id, name: _st(a['name']), tab: 2));
    case 'missing_meals':
      _push(context, _ClientPage(id: id, name: _st(a['name']), tab: 1));
    default:
      _push(context, _ClientPage(id: id, name: _st(a['name'])));
  }
}

void _openActivity(BuildContext context, Map<String, dynamic> e) {
  final kind = _st(e['kind']),
      ref = _st(e['id']).contains(':') ? _st(e['id']).split(':').last : '';
  if (kind == 'video_submitted') {
    _push(context, _ReviewPage(id: ref));
  } else if (kind.startsWith('workout')) {
    _push(context, _SessionPage(id: ref));
  } else {
    _push(
        context,
        _ClientPage(
            id: _st(e['clientId']),
            name: _st(e['name']),
            photo: _st(e['photoUrl']),
            tab: kind == 'meal_logged' ? 1 : 3));
  }
}

Widget _activityRow(BuildContext context, Map<String, dynamic> e) => _CaRow(
      leading: _ProfileAvatar(
          url: _st(e['photoUrl']), name: _st(e['name']), size: 42),
      title: _st(e['title']),
      sub: _st(e['detail']),
      value: _ago(_ts(e['at'])),
      chevron: false,
      onTap: () => _openActivity(context, e),
    );

class _TodayTab extends StatelessWidget {
  const _TodayTab(
      {required this.day,
      required this.onDay,
      required this.onAll,
      required this.onAttention});
  final DateTime day;
  final ValueChanged<DateTime> onDay;
  final VoidCallback onAll, onAttention;

  Widget _metric(
          BuildContext context, int n, String label, VoidCallback onTap) =>
      Expanded(
        child: Semantics(
          button: true,
          label: '$n $label',
          excludeSemantics: true,
          onTap: onTap,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$n',
                  style: const TextStyle(
                      fontSize: 40,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                      color: _kInk)),
              const SizedBox(height: 2),
              Text(label,
                  style: const TextStyle(
                      fontSize: 14.5, height: 1.25, color: _kGray)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final h = DateTime.now().hour;
    final hello =
        h < 12 ? 'Good morning' : (h < 18 ? 'Good afternoon' : 'Good evening');
    final today = day == _d0();
    return RefreshIndicator(
      color: _kOrange,
      backgroundColor: Colors.white,
      onRefresh: () => _caRefresh(const ['overview', 'inbox']),
      child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Text(
                '${_kDays[day.weekday - 1]}, ${_kMonths[day.month - 1]} ${day.day}',
                style: const TextStyle(fontSize: 16, color: _kGray)),
            const SizedBox(height: 2),
            Semantics(
                header: true,
                child: Text(
                    today
                        ? (_me.name.isEmpty
                            ? hello
                            : '$hello, ${_firstName(_me.name)}')
                        : _dayName(day),
                    style: _serif(32))),
            if (!today)
              Align(
                  alignment: Alignment.centerLeft,
                  child: _caLink('Back to today', () => onDay(_d0()))),
            _CaLoad(
              id: 'overview:${_ymd(day)}',
              what: 'your day',
              load: () => _loadOverview(day),
              builder: (c, o) => _content(c, o, today),
            ),
          ]),
    );
  }

  Widget _content(BuildContext context, Map<String, dynamic> o, bool today) {
    final k = _mm(o['kpis']);
    final clients = _ml(o['clients']);
    if (clients.isEmpty) {
      return _CaEmpty(
          icon: Icons.person_add_alt_outlined,
          title: 'Invite your first client',
          body:
              'Their workouts, meals and progress will show up here once they join.',
          action: 'Invite a client',
          onAction: () => _inviteSheet(context));
    }
    final att = _ml(o['attention']);
    final videos = att.where((a) => a['kind'] == 'video_review').length;
    final photos = {
      for (final c in clients) _st(c['clientId']): _st(c['photoUrl'])
    };
    final due = clients
        .where((c) => !const ['none', 'rest'].contains(_st(c['state'])))
        .toList()
      ..sort((a, b) =>
          _st(a['name']).toLowerCase().compareTo(_st(b['name']).toLowerCase()));
    final sched = _ni(k['workoutsScheduled']),
        done = _ni(k['workoutsCompleted']);
    final summary = sched == 0
        ? (today
            ? 'No workouts are scheduled today.'
            : 'No workouts scheduled this day.')
        : '$done of ${_plural(sched, 'scheduled workout')} done.';
    final feed = _ml(o['activity']);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 4),
      Text(summary,
          style: const TextStyle(fontSize: 16.5, height: 1.4, color: _kInk)),
      const SizedBox(height: 22),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _metric(context, _ni(k['activeClients']), 'Active clients', onAll),
        const SizedBox(width: 12),
        _metric(context, videos, 'Form videos\nto review',
            () => _push(context, const _ReviewsPage())),
        const SizedBox(width: 12),
        _metric(context, _ni(k['needsAttention']), 'Needing\nattention',
            onAttention),
      ]),
      const SizedBox(height: 6),
      _sectionHead('Needs attention',
          action: att.length > 5 ? 'See all' : null, onAction: onAttention),
      if (att.isEmpty) _caNone('Nothing needs you right now.'),
      for (final a in att.take(5))
        _CaRow(
            leading: _ProfileAvatar(
                url: photos[_st(a['clientId'])] ?? '',
                name: _st(a['name']),
                size: 46),
            title: _st(a['name']),
            sub: _withoutName(_st(a['text']), _st(a['name'])),
            onTap: () => _openAttention(context, a)),
      _sectionHead(today ? 'Today’s schedule' : 'Schedule'),
      if (due.isEmpty)
        _caNone(
            'No client has a workout planned ${today ? 'today' : 'this day'}.'),
      for (final c in due)
        _CaRow(
            leading: _ProfileAvatar(
                url: _st(c['photoUrl']), name: _st(c['name']), size: 46),
            title: _st(c['name']),
            sub: _st(c['workoutName']),
            value: _kStateLabel[_st(c['state'])] ?? '',
            valueColor: _stateColor(_st(c['state'])),
            chevron: false,
            onTap: () => _push(
                context,
                _ClientPage(
                    id: _st(c['clientId']),
                    name: _st(c['name']),
                    photo: _st(c['photoUrl']),
                    tab: 2))),
      if (feed.isNotEmpty) ...[
        _sectionHead('Recent activity',
            action: feed.length > 4 ? 'See all' : null,
            onAction: () => _push(context, const _ActivityPage())),
        for (final e in feed.take(4)) _activityRow(context, e),
      ],
    ]);
  }
}

class _ActivityPage extends StatefulWidget {
  const _ActivityPage();
  @override
  State<_ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<_ActivityPage> {
  Future<void> _seen(Map<String, dynamic> o) async {
    final feed = _ml(o['activity']);
    if (feed.isEmpty) return;
    final p = await SharedPreferences.getInstance();
    await p.setString('coach_activity_seen_${_me.uid}', _st(feed.first['at']));
    _me.set(newActivity: false);
  }

  @override
  Widget build(BuildContext context) => _CaPage(
        title: 'Activity',
        sub: 'What your clients have done lately.',
        refresh: const ['overview'],
        children: [
          const SizedBox(height: 8),
          _CaLoad(
            id: 'overview:${_ymd(_d0())}',
            what: 'recent activity',
            rows: 8,
            load: () async {
              final o = await _loadOverview(_d0());
              await _seen(o);
              return o;
            },
            builder: (c, o) {
              final feed = _ml(o['activity']);
              if (feed.isEmpty) {
                return const _CaEmpty(
                    icon: Icons.notifications_none_rounded,
                    title: 'Nothing yet',
                    body:
                        'Workouts, meals, weigh-ins and form videos appear here as clients log them.');
              }
              final out = <Widget>[];
              String? last;
              for (final e in feed) {
                final d = _dayLabel(_ts(e['at']) ?? DateTime.now());
                if (d != last) out.add(_sectionHead(d));
                last = d;
                out.add(_activityRow(c, e));
              }
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: out);
            },
          ),
        ],
      );
}

// ---------------- Clients ----------------

class _ClientsTab extends StatefulWidget {
  const _ClientsTab({super.key, this.filter = 'all'});
  final String filter;
  @override
  State<_ClientsTab> createState() => _ClientsTabState();
}

class _ClientsTabState extends State<_ClientsTab> {
  final _q = TextEditingController();
  late int _f = widget.filter == 'attention' ? 1 : 0;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: _kOrange,
        backgroundColor: Colors.white,
        onRefresh: () => _caRefresh(const ['overview']),
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Row(children: [
              Expanded(
                  child: Semantics(
                      header: true, child: Text('Clients', style: _serif(34)))),
              _caIconBtn(Icons.person_add_alt_outlined, 'Invite a client',
                  () => _inviteSheet(context)),
            ]),
            const SizedBox(height: 12),
            _caSearch(_q, 'Search clients', () => setState(() {})),
            const SizedBox(height: 6),
            _CaLoad(
              id: 'overview:${_ymd(_d0())}',
              what: 'your clients',
              rows: 7,
              load: () => _loadOverview(_d0()),
              builder: (c, o) {
                final all = _ml(o['clients'])
                  ..sort((a, b) => _st(a['name'])
                      .toLowerCase()
                      .compareTo(_st(b['name']).toLowerCase()));
                final need = {
                  for (final a in _ml(o['attention']).reversed)
                    _st(a['clientId']): a
                };
                if (all.isEmpty) {
                  return _CaEmpty(
                      icon: Icons.people_outline_rounded,
                      title: 'No clients yet',
                      body:
                          'Send an invitation. Clients appear here when they join with your code.',
                      action: 'Invite a client',
                      onAction: () => _inviteSheet(context));
                }
                final q = _q.text.trim().toLowerCase();
                final rows = all
                    .where((x) =>
                        (q.isEmpty ||
                            _st(x['name']).toLowerCase().contains(q)) &&
                        (_f == 0 || need.containsKey(_st(x['clientId']))))
                    .toList();
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _nutTabs([
                        'All',
                        'Needs attention${need.isEmpty ? '' : ' (${need.length})'}'
                      ], _f, (i) => setState(() => _f = i)),
                      if (rows.isEmpty)
                        _CaEmpty(
                            icon: q.isEmpty
                                ? Icons.check_circle_outline_rounded
                                : Icons.search_rounded,
                            title: q.isEmpty
                                ? 'Everyone’s on track'
                                : 'No matches',
                            body: q.isEmpty
                                ? 'No client needs you right now.'
                                : 'No client matches “${_q.text.trim()}”.'),
                      for (final x in rows)
                        _row(c, x, need[_st(x['clientId'])]),
                    ]);
              },
            ),
          ],
        ),
      );

  Widget _row(
      BuildContext context, Map<String, dynamic> x, Map<String, dynamic>? a) {
    final last = _ts(x['lastActiveAt']);
    final st = _st(x['state']);
    return _CaRow(
      key: ValueKey(x['clientId']),
      leading: _ProfileAvatar(
          url: _st(x['photoUrl']), name: _st(x['name']), size: 50),
      title: _st(x['name']),
      sub: _f == 1 && a != null
          ? _withoutName(_st(a['text']), _st(x['name']))
          : (last == null
              ? 'No activity recorded yet'
              : 'Active ${_ago(last)}'),
      value: st == 'none' || st == 'rest' ? '' : _kStateLabel[st] ?? '',
      valueColor: _stateColor(st),
      onTap: () => _push(
          context,
          _ClientPage(
              id: _st(x['clientId']),
              name: _st(x['name']),
              photo: _st(x['photoUrl']))),
    );
  }
}

/// Pick one or more clients. Returns their ids, names and photos.
Future<List<Map<String, dynamic>>?> _pickClients(BuildContext context,
        {String title = 'Choose a client',
        bool many = false,
        Set<String> start = const {}}) =>
    _push<List<Map<String, dynamic>>>(
        context, _PickClientsPage(title: title, many: many, start: start));

class _PickClientsPage extends StatefulWidget {
  const _PickClientsPage(
      {required this.title, this.many = false, this.start = const {}});
  final String title;
  final bool many;
  final Set<String> start;
  @override
  State<_PickClientsPage> createState() => _PickClientsPageState();
}

class _PickClientsPageState extends State<_PickClientsPage> {
  final _q = TextEditingController();
  late final Set<String> _on = {...widget.start};
  List<Map<String, dynamic>> _all = [];

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _CaPage(
        title: widget.title,
        bottom: widget.many
            ? _wkBottomBar(context, [
                _Btn(
                    _on.isEmpty
                        ? 'Choose clients'
                        : 'Continue with ${_plural(_on.length, 'client')}',
                    _on.isEmpty
                        ? null
                        : () => Navigator.pop(
                            context,
                            _all
                                .where((c) => _on.contains(c['clientId']))
                                .toList()),
                    kind: _BtnKind.orange,
                    height: 54,
                    radius: 27)
              ])
            : null,
        children: [
          const SizedBox(height: 14),
          _caSearch(_q, 'Search clients', () => setState(() {})),
          _CaLoad(
            id: 'overview:${_ymd(_d0())}',
            what: 'your clients',
            load: () => _loadOverview(_d0()),
            builder: (c, o) {
              _all = _ml(o['clients'])
                ..sort((a, b) => _st(a['name'])
                    .toLowerCase()
                    .compareTo(_st(b['name']).toLowerCase()));
              if (_all.isEmpty) {
                return _CaEmpty(
                    icon: Icons.people_outline_rounded,
                    title: 'No clients yet',
                    body: 'Invite a client first.',
                    action: 'Invite a client',
                    onAction: () => _inviteSheet(context));
              }
              final q = _q.text.trim().toLowerCase();
              final rows = _all
                  .where((x) => _st(x['name']).toLowerCase().contains(q))
                  .toList();
              return Column(children: [
                if (rows.isEmpty)
                  _caNone('No client matches “${_q.text.trim()}”.'),
                for (final x in rows)
                  if (widget.many)
                    _caChoice(
                        _st(x['name']),
                        _on.contains(x['clientId']),
                        () => setState(() => _on.contains(x['clientId'])
                            ? _on.remove(x['clientId'])
                            : _on.add(_st(x['clientId']))),
                        leading: _ProfileAvatar(
                            url: _st(x['photoUrl']),
                            name: _st(x['name']),
                            size: 46))
                  else
                    _CaRow(
                        leading: _ProfileAvatar(
                            url: _st(x['photoUrl']),
                            name: _st(x['name']),
                            size: 46),
                        title: _st(x['name']),
                        onTap: () => Navigator.pop(context, [x])),
              ]);
            },
          ),
        ],
      );
}

// ---------------- Plus button ----------------

/// Quick actions. Opened from a client, they apply to that client; otherwise the coach picks one first.
/// Only things that work end to end are listed.
Future<void> _plusSheet(BuildContext context,
    {Map<String, dynamic>? client}) async {
  final k = await _caMenu(context,
      client == null ? 'Quick actions' : _firstName(_st(client['name'])), [
    if (client == null)
      ('invite', Icons.person_add_alt_outlined, 'Invite a client'),
    ('workout', Icons.fitness_center_outlined, 'Assign a workout'),
    ('program', Icons.event_note_outlined, 'Assign a program'),
    ('goals', Icons.track_changes_outlined, 'Set nutrition goals'),
    ('meal', Icons.restaurant_outlined, 'Assign a nutrition plan'),
    ('message', Icons.chat_bubble_outline_rounded, 'Send a message'),
    ('note', Icons.edit_note_outlined, 'Write a note'),
    if (client == null)
      ('template', Icons.note_add_outlined, 'Create a template'),
  ]);
  if (k == null || !context.mounted) return;
  if (k == 'invite') return _inviteSheet(context);
  if (k == 'template') return _newProgram(context);
  if (k == 'program' || k == 'meal') {
    await _push(
        context,
        _ProgramsPage(
            kind: k == 'meal' ? 1 : 0,
            assignTo: client == null ? const {} : {_st(client['clientId'])},
            picking: true));
    return;
  }
  var who = client;
  if (who == null) {
    final l = await _pickClients(context);
    if (l == null || l.isEmpty || !context.mounted) return;
    who = l.first;
  }
  final id = _st(who['clientId']), name = _st(who['name']);
  switch (k) {
    case 'workout':
      await _push(context,
          _WorkoutEditorPage(clientId: id, clientName: name, date: _d0()));
    case 'goals':
      await _goalsSheet(context, id, name);
    case 'message':
      await _openChat(context, id, name, _st(who['photoUrl']));
    case 'note':
      await _noteSheet(context, id, name);
  }
}

// ================= Coach app: setup, invitations, profile =================

/// Uploads a photo to the same place the web uses, and returns its address.
Future<String> _caUploadPhoto(Uint8List bytes, String slot) async {
  final ref = FirebaseStorage.instance.ref('users/${_me.uid}/$slot');
  await ref
      .putData(bytes, SettableMetadata(contentType: 'image/jpeg'))
      .timeout(const Duration(seconds: 60));
  // The file name never changes, so a version keeps phones from showing the old picture.
  return '${await ref.getDownloadURL()}&v=${DateTime.now().millisecondsSinceEpoch}';
}

/// Photo with "Add / Change photo". Uploads right away and reports the address.
class _PhotoPicker extends StatefulWidget {
  const _PhotoPicker(
      {required this.url,
      required this.name,
      required this.slot,
      required this.onChanged,
      this.square = false,
      this.label = 'photo'});
  final String url, name, slot, label;
  final bool square;
  final ValueChanged<String> onChanged;
  @override
  State<_PhotoPicker> createState() => _PhotoPickerState();
}

class _PhotoPickerState extends State<_PhotoPicker> {
  bool _busy = false;
  Uint8List? _local;

  Future<void> _pick() async {
    final how = await _caMenu(
        context,
        widget.url.isEmpty ? 'Add a ${widget.label}' : 'Change ${widget.label}',
        [
          ('camera', Icons.photo_camera_outlined, 'Take a photo'),
          ('library', Icons.photo_outlined, 'Choose from library')
        ]);
    if (how == null || !mounted) return;
    final b = await _caPhoto(context, camera: how == 'camera');
    if (b == null || !mounted) return;
    setState(() {
      _busy = true;
      _local = b;
    });
    try {
      final url = await _caUploadPhoto(b, widget.slot);
      widget.onChanged(url);
    } catch (e) {
      if (mounted) {
        _local = null;
        _envBanner(context, 'error', 'That photo didn’t upload',
            message: _caErr(e));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    const s = 88.0;
    final img = _local != null
        ? Image.memory(_local!, width: s, height: s, fit: BoxFit.cover)
        : widget.square
            ? Image.network(widget.url,
                width: s,
                height: s,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                    Icons.storefront_outlined,
                    size: 34,
                    color: _kInk))
            : null;
    final pic = widget.square
        ? Container(
            width: s,
            height: s,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E2E6))),
            child: widget.url.isEmpty && _local == null
                ? const Icon(Icons.storefront_outlined, size: 34, color: _kInk)
                : img)
        : (_local != null
            ? ClipOval(child: img)
            : _ProfileAvatar(url: widget.url, name: widget.name, size: s));
    return Row(children: [
      Stack(alignment: Alignment.center, children: [
        Opacity(opacity: _busy ? 0.4 : 1, child: pic),
        if (_busy)
          const SizedBox(
              width: 26,
              height: 26,
              child:
                  CircularProgressIndicator(color: _kOrange, strokeWidth: 2.5)),
      ]),
      const SizedBox(width: 18),
      Flexible(
          child: _caLink(
              _busy
                  ? 'Uploading…'
                  : (widget.url.isEmpty && _local == null
                      ? 'Add ${widget.label}'
                      : 'Change ${widget.label}'),
              _busy ? null : _pick)),
    ]);
  }
}

Widget _specChoices(List<String> on, ValueChanged<List<String>> set) =>
    Column(children: [
      for (final s in _kSpecs)
        _caChoice(
            s,
            on.contains(s),
            () => set([
                  for (final x in _kSpecs)
                    if (x == s ? !on.contains(x) : on.contains(x)) x
                ])),
    ]);

/// Coach setup on the phone: the same profile, steps and server calls as the web. What was already answered is filled
/// in and finished steps are skipped, so a coach can start on one and finish on the other. Typing is kept on this
/// phone until it's sent.
class _CoachSetupFlow extends StatefulWidget {
  const _CoachSetupFlow({required this.onDone});
  final VoidCallback onDone;
  @override
  State<_CoachSetupFlow> createState() => _CoachSetupFlowState();
}

class _CoachSetupFlowState extends State<_CoachSetupFlow> {
  final _name = TextEditingController(),
      _biz = TextEditingController(),
      _bio = TextEditingController(),
      _desc = TextEditingController();
  String _photo = '', _logo = '';
  List<String> _specs = [];
  int _step = 0; // profile, specialties, business, invite, done
  bool _ready = false, _busy = false, _invited = false;
  String? _err;
  Timer? _deb;
  String get _key => 'coach_setup_${_me.uid}';

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final u = _me.user;
    Map<String, dynamic> d = {};
    try {
      d = _mm(jsonDecode(
          (await SharedPreferences.getInstance()).getString(_key) ?? '{}'));
    } catch (_) {}
    String pick(String k, dynamic saved, [String other = '']) {
      final a = _st(d[k]), b = _st(saved).trim();
      return a.isNotEmpty ? a : (b.isNotEmpty ? b : other);
    }

    if (!mounted) return;
    setState(() {
      _name.text = pick('name', u['display_name'], _me.authName);
      _biz.text = pick('biz', u['gymName']);
      _bio.text = pick('bio', u['coachBio']);
      _desc.text = pick('desc', u['gymDescription']);
      _photo = pick('photo', u['photo_url'], _me.authPhoto);
      _logo = pick('logo', u['gymImage']);
      _specs = d['specs'] is List
          ? _parseSpecs(d['specs'])
          : _parseSpecs(u['whatYouCoach']);
      final server = _st(u['coachOnboardingStep']);
      _step = server == 'workspace'
          ? 2
          : (server == 'complete'
              ? 3
              : (_ni(d['step']) == 1 && _name.text.trim().length > 1 ? 1 : 0));
      _ready = true;
    });
  }

  void _changed([String? _]) {
    if (_err != null) setState(() => _err = null);
    _deb?.cancel();
    _deb = Timer(const Duration(milliseconds: 400), _keep);
  }

  Future<void> _keep() async {
    try {
      await (await SharedPreferences.getInstance()).setString(
          _key,
          jsonEncode({
            'name': _name.text,
            'biz': _biz.text,
            'bio': _bio.text,
            'desc': _desc.text,
            'photo': _photo,
            'logo': _logo,
            'specs': _specs,
            'step': _step
          }));
    } catch (_) {}
  }

  @override
  void dispose() {
    if (_deb?.isActive ?? false) {
      _deb!.cancel();
      _keep();
    }
    for (final c in [_name, _biz, _bio, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  void _to(int s) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = s;
      _err = null;
    });
    _keep();
  }

  /// Someone who tapped "coach" by mistake can still choose again, until a coach profile has been saved.
  Future<void> _backToRole() async {
    setState(() => _busy = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(_me.uid).update(
          {'onboardingStep': 'role'}).timeout(const Duration(seconds: 10));
      if (mounted) context.goNamed('CEnvisionRolePro');
    } catch (e) {
      if (mounted)
        setState(() => _err = _caErr(e, 'That didn’t work. Try again.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _stored(String u) =>
      u.startsWith('https://firebasestorage.googleapis.com/') ||
      u.startsWith('http://127.0.0.1:9199/') ||
      u.startsWith('http://localhost:9199/');

  Future<void> _next() async {
    if (_busy) return;
    if (_step == 0) {
      if (_name.text.trim().length < 2)
        return setState(() => _err = 'Enter your name.');
      if (_biz.text.trim().length == 1)
        return setState(() =>
            _err = 'Enter your full business name, or leave it empty for now.');
      return _to(1);
    }
    if (_step == 1 && _specs.isEmpty)
      return setState(() => _err = 'Choose at least one.');
    if (_step == 2 && _biz.text.trim().length < 2)
      return setState(() => _err = 'Enter your business or team name.');
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      if (_step == 1) {
        // Makes sure this is a coach account. Never turns a client account into a coach account.
        await _caCall(
            'provisionCoachAccount', {'displayName': _name.text.trim()});
        await _caCall('saveCoachProfile', {
          'displayName': _name.text.trim(),
          if (_biz.text.trim().isNotEmpty) 'businessName': _biz.text.trim(),
          'specializations': _specs,
          'bio': _bio.text.trim(),
          if (_stored(_photo)) 'photoUrl': _photo,
        });
      } else {
        await _caCall('provisionWorkspace', {
          'name': _biz.text.trim(),
          'description': _desc.text.trim(),
          if (_stored(_logo)) 'logoUrl': _logo,
        });
        try {
          await (await SharedPreferences.getInstance()).remove(_key);
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _step += 1;
        });
        if (_step == 2) _keep();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _err = _caErr(e, 'We couldn’t save that. Try again.');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready)
      return const Center(
          child: CircularProgressIndicator(color: _kOrange, strokeWidth: 2.5));
    const titles = [
      'Your coaching profile',
      'What do you coach?',
      'Your business',
      'Invite your first client',
      ''
    ];
    const subs = [
      'This is how clients will see you in Envision.',
      'Choose all that apply.',
      'Clients see this when they accept your invitation.',
      'Create a code and send it to a client. You can also do this later.',
      ''
    ];
    final last = _step == 4;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 12, 0),
        child: SizedBox(
          height: 48,
          child: Row(children: [
            if (_step == 1 || _step == 2)
              _caIconBtn(
                  Icons.arrow_back, 'Back', _busy ? null : () => _to(_step - 1))
            else if (_step == 0 && _st(_me.user['coachOnboardingStep']).isEmpty)
              _caIconBtn(Icons.arrow_back, 'Back to choosing coach or client',
                  _busy ? null : _backToRole)
            else
              const SizedBox(width: 48),
            Expanded(
              child: Semantics(
                label: last ? 'Setup finished' : 'Step ${_step + 1} of 4',
                child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: _nxBar((_step + 1) / 5 + (last ? .2 : 0), h: 5)),
              ),
            ),
            if (_step < 3)
              _caLink('Sign out', _busy ? null : () => _caLogout(context),
                  color: _kInk)
            else
              const SizedBox(width: 48),
          ]),
        ),
      ),
      Expanded(
        child: ListView(
          key: ValueKey(_step),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          children: [
            if (!last) ...[
              Semantics(
                  header: true, child: Text(titles[_step], style: _serif(32))),
              const SizedBox(height: 6),
              Text(subs[_step],
                  style: const TextStyle(
                      fontSize: 16.5, height: 1.4, color: _kGray)),
              const SizedBox(height: 22),
            ],
            if (_step == 0) ...[
              _PhotoPicker(
                  url: _photo,
                  name: _name.text,
                  slot: 'coach/avatar',
                  onChanged: (u) {
                    setState(() => _photo = u);
                    _changed();
                  }),
              _CaField('Your name', _name,
                  max: 80, caps: TextCapitalization.words, onChanged: _changed),
              _CaField('Business name', _biz,
                  max: 80,
                  hint: 'Optional for now',
                  caps: TextCapitalization.words,
                  onChanged: _changed),
              _CaField('About you (optional)', _bio,
                  lines: 3,
                  max: 500,
                  hint: 'Your coaching style, certifications, experience…',
                  onChanged: _changed),
            ],
            if (_step == 1) ...[
              _specChoices(_specs, (l) {
                setState(() => _specs = l);
                _changed();
              }),
              if (_specs.isEmpty &&
                  _st(_me.user['whatYouCoach']).isNotEmpty &&
                  _parseSpecs(_me.user['whatYouCoach']).isEmpty)
                Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(
                        'You had “${_st(_me.user['whatYouCoach'])}”. Pick what fits best now.',
                        style: const TextStyle(fontSize: 15.5, color: _kGray))),
            ],
            if (_step == 2) ...[
              _PhotoPicker(
                  url: _logo,
                  name: _biz.text,
                  slot: 'business/logo',
                  square: true,
                  label: 'business photo',
                  onChanged: (u) {
                    setState(() => _logo = u);
                    _changed();
                  }),
              _CaField('Business or team name', _biz,
                  max: 80, caps: TextCapitalization.words, onChanged: _changed),
              _CaField('Description (optional)', _desc,
                  lines: 3,
                  max: 500,
                  hint: 'What clients can expect from training with you',
                  onChanged: _changed),
            ],
            if (_step == 3)
              _InviteMaker(onMade: () => setState(() => _invited = true)),
            if (last) ...[
              const SizedBox(height: 60),
              const Icon(Icons.check_circle_rounded, size: 60, color: _kOrange),
              const SizedBox(height: 20),
              Text(
                  'You’re ready to coach${_name.text.trim().isEmpty ? '' : ', ${_firstName(_name.text)}'}.',
                  textAlign: TextAlign.center,
                  style: _serif(32)),
              const SizedBox(height: 10),
              const Text('Your profile works here and on the Envision website.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16.5, height: 1.4, color: _kGray)),
            ],
            if (_err != null)
              Semantics(
                  liveRegion: true,
                  child: Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Text(_err!,
                          style:
                              const TextStyle(fontSize: 15.5, color: _kRed)))),
          ],
        ),
      ),
      _wkBottomBar(context, [
        _Btn(
            _busy
                ? 'Saving…'
                : (last
                    ? 'Go to dashboard'
                    : (_step == 3
                        ? (_invited ? 'Continue' : 'Skip for now')
                        : 'Continue')),
            _busy
                ? null
                : last
                    ? widget.onDone
                    : (_step == 3 ? () => _to(4) : _next),
            kind: _step == 3 && !_invited ? _BtnKind.outline : _BtnKind.orange,
            height: 54,
            radius: 27),
      ]),
    ]);
  }
}

// ---------------- Invitations ----------------

String _inviteUrl(String code) =>
    '$_kWebBase/client-join?code=${Uri.encodeQueryComponent(code)}';
String _inviteText(String code) {
  final who = _me.business.isNotEmpty
      ? _me.business
      : (_me.name.isNotEmpty ? _me.name : 'your coach');
  return 'You’re invited to train with $who on Envision. Tap to join: ${_inviteUrl(code)}\n\nOr enter code $code in the Envision app.';
}

/// Creates one invitation code and offers ways to send it.
class _InviteMaker extends StatefulWidget {
  const _InviteMaker({this.onMade, this.code = ''});
  final VoidCallback? onMade;
  final String code;
  @override
  State<_InviteMaker> createState() => _InviteMakerState();
}

class _InviteMakerState extends State<_InviteMaker> {
  late String _code = widget.code;
  DateTime? _until;
  bool _busy = false;
  String? _err;

  Future<void> _make() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final r = await _caCall('createInvitation', {});
      if (!mounted) return;
      setState(() {
        _code = _st(r['code']);
        _until = _ts(r['expiresAt']);
      });
      widget.onMade?.call();
      _caRefresh(const ['invites']);
    } catch (e) {
      if (mounted)
        setState(
            () => _err = _caErr(e, 'We couldn’t create a code. Try again.'));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _copy(String t, String what) async {
    await Clipboard.setData(ClipboardData(text: t));
    HapticFeedback.selectionClick();
    if (mounted) _envBanner(context, 'success', '$what copied');
  }

  Future<void> _open(String scheme) async {
    final body = Uri.encodeComponent(_inviteText(_code));
    final uri = Uri.parse(scheme == 'sms'
        ? 'sms:${defaultTargetPlatform == TargetPlatform.iOS ? '&' : '?'}body=$body'
        : 'mailto:?subject=${Uri.encodeComponent('Join me on Envision')}&body=$body');
    var ok = false;
    try {
      ok = await launchUrl(uri);
    } catch (_) {}
    if (!ok)
      await _copy(_inviteText(_code), 'Couldn’t open that app. Invitation');
  }

  @override
  Widget build(BuildContext context) {
    if (_code.isEmpty) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Btn(_busy ? 'Creating…' : 'Create invitation code',
            _busy ? null : _make,
            kind: _BtnKind.orange, height: 54, radius: 27),
        Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
                _err ?? 'Each code works for one client and lasts 7 days.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 15, color: _err == null ? _kGray : _kRed))),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
        label: 'Invitation code ${_code.split('').join(' ')}',
        excludeSemantics: true,
        child: Center(
            child: FittedBox(
                child: Text(_code,
                    style: const TextStyle(
                        fontSize: 40,
                        letterSpacing: 6,
                        fontWeight: FontWeight.w700,
                        color: _kInk)))),
      ),
      const SizedBox(height: 4),
      Text(
          _until == null
              ? 'Works for one client'
              : 'Works for one client until ${_shortDate(_until!)}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, color: _kGray)),
      const SizedBox(height: 14),
      _SettingsRow(
          Icons.copy_rounded, 'Copy code', '', () => _copy(_code, 'Code')),
      _SettingsRow(Icons.link_rounded, 'Copy invitation link', '',
          () => _copy(_inviteUrl(_code), 'Link')),
      _SettingsRow(
          Icons.sms_outlined, 'Send by text message', '', () => _open('sms')),
      _SettingsRow(
          Icons.mail_outline_rounded, 'Send by email', '', () => _open('mail'),
          divider: false),
    ]);
  }
}

Future<void> _inviteSheet(BuildContext context, {String code = ''}) =>
    _showEnvSheet<void>(
      context,
      (c) => SingleChildScrollView(
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHead(
                  c,
                  'Invite a client',
                  code.isEmpty
                      ? 'They join your team when they use your code.'
                      : null),
              const SizedBox(height: 20),
              _InviteMaker(code: code),
            ]),
      ),
    );

class _InvitesPage extends StatelessWidget {
  const _InvitesPage();

  static String status(Map<String, dynamic> i) {
    if (i['status'] != 'active') return 'Cancelled';
    final max = _nn(i['maxUses']);
    if (max != null && _ni(i['useCount']) >= max) return 'Used';
    final e = _ts(i['expiresAt']);
    return e != null && e.isBefore(DateTime.now()) ? 'Expired' : 'Active';
  }

  @override
  Widget build(BuildContext context) => _CaPage(
        title: 'Invitation codes',
        refresh: const ['invites'],
        bottom: _wkBottomBar(context, [
          _Btn('Invite a client', () => _inviteSheet(context),
              kind: _BtnKind.orange, height: 54, radius: 27)
        ]),
        children: [
          const SizedBox(height: 8),
          _CaLoad(
            id: 'invites',
            what: 'your invitations',
            load: () => _caCall('listInvitations', {}),
            builder: (c, d) {
              final l = _ml(d['invitations']);
              if (l.isEmpty) {
                return const _CaEmpty(
                    icon: Icons.confirmation_number_outlined,
                    title: 'No codes yet',
                    body:
                        'Codes you create here or on the website are listed here.');
              }
              return Column(children: [
                for (final i in l)
                  () {
                    final s = status(i), e = _ts(i['expiresAt']);
                    return _CaRow(
                        title: _st(i['code']),
                        sub: s == 'Active' && e != null
                            ? 'Expires ${_shortDate(e)}'
                            : 'Created ${_shortDate(_ts(i['createdAt']) ?? DateTime.now())}',
                        value: s,
                        valueColor: s == 'Active' ? _kGreen : _kGray,
                        chevron: s == 'Active',
                        onTap: s != 'Active'
                            ? null
                            : () async {
                                final k = await _caMenu(c, _st(i['code']), [
                                  ('send', Icons.send_outlined, 'Send or copy'),
                                  (
                                    'cancel',
                                    Icons.block_outlined,
                                    'Cancel this code'
                                  )
                                ]);
                                if (!c.mounted) return;
                                if (k == 'send')
                                  await _inviteSheet(c, code: _st(i['code']));
                                if (k == 'cancel' &&
                                    await _caConfirm(
                                        c,
                                        'Cancel this code?',
                                        'Nobody will be able to join with ${_st(i['code'])} anymore.',
                                        'Cancel code',
                                        danger: true) &&
                                    c.mounted) {
                                  await _caDo(
                                      c,
                                      () => _caCall('revokeInvitation',
                                          {'code': _st(i['code'])}),
                                      ok: 'Code cancelled');
                                  await _caRefresh(const ['invites']);
                                }
                              });
                  }(),
              ]);
            },
          ),
        ],
      );
}

// ---------------- Profile ----------------

Future<void> _caLogout(BuildContext context) async {
  if (!await _caConfirm(
          context, 'Log out?', 'You can log back in any time.', 'Log out') ||
      !context.mounted) return;
  final router = GoRouter.of(context);
  try {
    router.prepareAuthEvent();
    await FirebaseAuth.instance.signOut();
    _me.clear();
    router.clearRedirectLocation();
    router.goNamed('BEnvisionWelcomePro');
  } catch (_) {
    if (context.mounted)
      _envBanner(context, 'error', 'Couldn’t log out', message: 'Try again.');
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context) {
    final specs = _specsText(_me.user['whatYouCoach']),
        bio = _st(_me.user['coachBio']).trim();
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Row(children: [
            _ProfileAvatar(url: _me.photo, name: _me.name, size: 84),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                        header: true,
                        child: Text(
                            _me.name.isEmpty ? 'Your profile' : _me.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: _serif(28))),
                    if (_me.business.isNotEmpty)
                      Text(_me.business,
                          style: const TextStyle(fontSize: 16, color: _kInk)),
                    if (specs.isNotEmpty)
                      Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(specs,
                              style: const TextStyle(
                                  fontSize: 15, height: 1.3, color: _kGray))),
                  ]),
            ),
          ]),
          if (bio.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(bio,
                    style: const TextStyle(fontSize: 16, height: 1.45))),
          const SizedBox(height: 16),
          _Btn('Edit profile', () => _push(context, const _EditCoachPage()),
              kind: _BtnKind.outline, height: 48, radius: 24),
          _sectionHead('Coaching'),
          _SettingsRow(Icons.confirmation_number_outlined, 'Invitation codes',
              '', () => _push(context, const _InvitesPage())),
          _SettingsRow(Icons.fitness_center_outlined, 'Workout templates', '',
              () => _push(context, const _ProgramsPage(kind: 0))),
          _SettingsRow(Icons.restaurant_outlined, 'Nutrition templates', '',
              () => _push(context, const _ProgramsPage(kind: 1))),
          _SettingsRow(Icons.videocam_outlined, 'Form videos', '',
              () => _push(context, const _ReviewsPage())),
          _sectionHead('Account'),
          _SettingsRow(Icons.mail_outline_rounded, 'Email',
              _me.email.isEmpty ? _st(_me.user['email']) : _me.email, null,
              chevron: false),
          _SettingsRow(
              Icons.language_rounded,
              'Open on the web',
              'The same account, with a larger screen',
              () => launchUrl(Uri.parse(_kWebBase),
                  mode: LaunchMode.externalApplication)),
          _SettingsRow(
              Icons.logout_rounded, 'Log out', '', () => _caLogout(context),
              divider: false, chevron: false),
        ]);
  }
}

class _EditCoachPage extends StatefulWidget {
  const _EditCoachPage();
  @override
  State<_EditCoachPage> createState() => _EditCoachPageState();
}

class _EditCoachPageState extends State<_EditCoachPage> {
  late final _name = TextEditingController(text: _me.name);
  late final _bio = TextEditingController(text: _st(_me.user['coachBio']));
  late final _biz = TextEditingController(text: _me.business);
  late final _desc =
      TextEditingController(text: _st(_me.user['gymDescription']));
  late String _photo = _me.photo, _logo = _st(_me.user['gymImage']);
  late List<String> _specs = _parseSpecs(_me.user['whatYouCoach']);
  bool _busy = false, _dirty = false;

  @override
  void dispose() {
    for (final c in [_name, _bio, _biz, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  void _touch([String? _]) => setState(() => _dirty = true);

  Future<void> _save() async {
    setState(() => _busy = true);
    final r = await _caDo(context, () async {
      await _caCall('saveCoachProfile', {
        'displayName': _name.text.trim(),
        'businessName': _biz.text.trim(),
        'specializations': _specs,
        'bio': _bio.text.trim(),
        if (_photo != _me.photo) 'photoUrl': _photo,
      });
      return _caCall('provisionWorkspace', {
        'name': _biz.text.trim(),
        'description': _desc.text.trim(),
        if (_logo != _st(_me.user['gymImage'])) 'logoUrl': _logo,
      });
    }, ok: 'Profile saved');
    if (!mounted) return;
    setState(() => _busy = false);
    if (r != null) {
      _dirty = false;
      Navigator.pop(context);
    }
  }

  Future<void> _back() async {
    if (!_dirty ||
        await _caConfirm(context, 'Leave without saving?',
            'Your changes will be lost.', 'Leave',
            danger: true)) {
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ok = _dirty &&
        !_busy &&
        _name.text.trim().length > 1 &&
        _biz.text.trim().length > 1 &&
        _specs.isNotEmpty;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (did, _) {
        if (!did) _back();
      },
      child: _CaPage(
        title: 'Edit profile',
        sub: 'Clients see this. It’s the same profile as on the website.',
        onBack: _back,
        bottom: _wkBottomBar(context, [
          _Btn(_busy ? 'Saving…' : 'Save', ok ? _save : null,
              kind: _BtnKind.orange, height: 54, radius: 27)
        ]),
        children: [
          const SizedBox(height: 20),
          _PhotoPicker(
              url: _photo,
              name: _name.text,
              slot: 'coach/avatar',
              onChanged: (u) {
                _photo = u;
                _touch();
              }),
          _CaField('Your name', _name,
              max: 80, caps: TextCapitalization.words, onChanged: _touch),
          _CaField('About you', _bio, lines: 3, max: 500, onChanged: _touch),
          _sectionHead('What do you coach?'),
          _specChoices(_specs, (l) {
            _specs = l;
            _touch();
          }),
          _sectionHead('Your business'),
          const SizedBox(height: 12),
          _PhotoPicker(
              url: _logo,
              name: _biz.text,
              slot: 'business/logo',
              square: true,
              label: 'business photo',
              onChanged: (u) {
                _logo = u;
                _touch();
              }),
          _CaField('Business or team name', _biz,
              max: 80, caps: TextCapitalization.words, onChanged: _touch),
          _CaField('Description', _desc, lines: 3, max: 500, onChanged: _touch),
        ],
      ),
    );
  }
}

// ================= Coach app: one client =================

String _vol(num ml, String unit) => unit == 'ml'
    ? (ml >= 1000 ? '${_num1(ml / 1000)} L' : '${ml.round()} ml')
    : '${(ml / 29.5735).round()} oz';
String _commas(num? v) => v == null
    ? '—'
    : v
        .round()
        .toString()
        .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
String _num1(double v) =>
    v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
double _wOut(double kg, String unit) => unit == 'kg' ? kg : kg * 2.2046226;
String _dur(int sec) => sec >= 3600
    ? '${sec ~/ 3600} h ${(sec % 3600) ~/ 60} min'
    : (sec >= 60 ? '${sec ~/ 60} min' : '$sec sec');

/// Rests and timed sets, where the seconds matter: "45 sec", "1:30 min".
String _durS(int sec) => sec < 60
    ? '$sec sec'
    : (sec % 60 == 0
        ? '${sec ~/ 60} min'
        : '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')} min');

class _ClientPage extends StatefulWidget {
  const _ClientPage(
      {required this.id, required this.name, this.photo = '', this.tab = 0});
  final String id, name, photo;
  final int tab;
  @override
  State<_ClientPage> createState() => _ClientPageState();
}

class _ClientPageState extends State<_ClientPage> {
  late int _tab = widget.tab;
  Map<String, dynamic>? _rel;
  late String _name = widget.name, _photo = widget.photo;

  @override
  void initState() {
    super.initState();
    _loadRel();
  }

  /// When they joined and whether they're still on the team. The rules only let this coach read their own link.
  Future<void> _loadRel() async {
    try {
      final d = await FirebaseFirestore.instance
          .collection('coach_clients')
          .doc('${_me.uid}_${widget.id}')
          .get();
      if (mounted) setState(() => _rel = d.data());
    } catch (_) {}
  }

  void _who(Map<String, dynamic> w) {
    final n = _st(w['name']), p = _st(w['photoUrl']);
    if (n == _name && p == _photo) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _name = n;
          _photo = p;
        });
      }
    });
  }

  Map<String, dynamic> get _client =>
      {'clientId': widget.id, 'name': _name, 'photoUrl': _photo};

  String get _since {
    final t = _ts(_rel?['joined_at']) ?? _ts(_rel?['created_at']);
    if (_rel != null && _rel!['status'] != 'active')
      return 'No longer on your team';
    return t == null
        ? ''
        : 'Your client since ${_kMonths[t.month - 1]} ${t.year}';
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.id;
    return _CaPage(
      refresh: ['client:$id'],
      fab: Semantics(
        button: true,
        label: 'Quick actions for $_name',
        excludeSemantics: true,
        child: FloatingActionButton(
            onPressed: () => _plusSheet(context, client: _client),
            elevation: 2,
            backgroundColor: _kOrange,
            foregroundColor: Colors.white,
            shape: const CircleBorder(),
            child: const Icon(Icons.add_rounded, size: 30)),
      ),
      children: [
        Row(children: [
          _ProfileAvatar(url: _photo, name: _name, size: 76),
          const SizedBox(width: 16),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(
                  header: true,
                  child: Text(_name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _serif(28))),
              if (_since.isNotEmpty)
                Text(_since,
                    style: const TextStyle(fontSize: 15, color: _kGray)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
              child: _Btn(
                  'Message', () => _openChat(context, id, _name, _photo),
                  kind: _BtnKind.orange,
                  icon: Icons.chat_bubble_outline_rounded,
                  height: 48,
                  radius: 24)),
          const SizedBox(width: 12),
          Expanded(
              child: _Btn(
                  'Assign workout',
                  () => _push(
                      context,
                      _WorkoutEditorPage(
                          clientId: id, clientName: _name, date: _d0())),
                  kind: _BtnKind.outline,
                  height: 48,
                  radius: 24)),
        ]),
        const SizedBox(height: 12),
        Container(
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: _kLine))),
          child: _WkTabs(
              names: const ['Overview', 'Nutrition', 'Training', 'Progress'],
              index: _tab,
              onTap: (i) => setState(() => _tab = i)),
        ),
        switch (_tab) {
          0 => _ClientOverview(
              id: id,
              name: _name,
              onWho: _who,
              onTab: (i) => setState(() => _tab = i)),
          1 => _ClientNutrition(id: id, name: _name),
          2 => _ClientTraining(id: id, name: _name),
          _ => _ClientProgress(id: id, name: _name),
        },
      ],
    );
  }
}

/// Seven days with a mark per workout: done, partly done, missed, planned.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.days, required this.today, this.onDay});
  final List<Map<String, dynamic>> days;
  final String today;
  final ValueChanged<Map<String, dynamic>>? onDay;
  @override
  Widget build(BuildContext context) => Row(children: [
        for (final d in days)
          Expanded(
            child: Semantics(
              button: onDay != null,
              label:
                  '${_kDays[_unYmd(_st(d['ymd'])).weekday - 1]}: ${_kStateLabel[_st(d['state'])] ?? ''}',
              excludeSemantics: true,
              onTap: onDay == null ? null : () => onDay!(d),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onDay == null ? null : () => onDay!(d),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(children: [
                    Text(
                        _kDays[_unYmd(_st(d['ymd'])).weekday - 1]
                            .substring(0, 1),
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: d['ymd'] == today
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: d['ymd'] == today ? _kInk : _kGray)),
                    const SizedBox(height: 8),
                    SizedBox(
                        height: 26,
                        child: Center(child: _mark(_st(d['state'])))),
                  ]),
                ),
              ),
            ),
          ),
      ]);

  Widget _mark(String s) => switch (s) {
        'completed' =>
          const Icon(Icons.check_circle_rounded, size: 25, color: _kGreen),
        'partial' =>
          const Icon(Icons.timelapse_rounded, size: 25, color: _kOrange),
        'in_progress' || 'paused' => const Icon(
            Icons.play_circle_outline_rounded,
            size: 25,
            color: _kOrange),
        'missed' => const Icon(Icons.cancel_outlined, size: 25, color: _kRed),
        'upcoming' || 'not_started' => const Icon(
            Icons.radio_button_unchecked_rounded,
            size: 24,
            color: _kInk),
        _ => Container(width: 8, height: 2, color: const Color(0xFFCFCFD4)),
      };
}

Widget _figure(String v, String label) => Expanded(
      child: MergeSemantics(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(v,
                  style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: _kInk))),
          const SizedBox(height: 2),
          Text(label,
              style:
                  const TextStyle(fontSize: 14, height: 1.25, color: _kGray)),
        ]),
      ),
    );

// ---------------- Overview ----------------

class _ClientOverview extends StatelessWidget {
  const _ClientOverview(
      {required this.id,
      required this.name,
      required this.onWho,
      required this.onTab});
  final String id, name;
  final ValueChanged<Map<String, dynamic>> onWho;
  final ValueChanged<int> onTab;

  Future<Map<String, dynamic>> _load() async {
    final t = _d0();
    final r = await Future.wait([
      _dash('clientWeek', {'clientId': id, 'date': _ymd(t)}),
      _dash('clientWeek', {'clientId': id, 'date': _ymd(_plus(t, 7))}),
      _dash('nutritionHistory', {
        'clientId': id,
        'from': _ymd(_plus(t, -6)),
        'to': _ymd(t),
        'timeZone': _tzName()
      }),
      _dash('clientDay', {'clientId': id, 'date': _ymd(t), 'range': '4w'}),
    ]);
    return {'week': r[0], 'next': r[1], 'food': r[2], 'day': r[3]};
  }

  @override
  Widget build(BuildContext context) => _CaLoad(
      id: 'client:$id:overview',
      what: 'this client',
      load: _load,
      builder: (c, d) {
        final week = _mm(d['week']),
            days = _ml(week['days']),
            today = _st(week['today']);
        onWho(week);
        final food = _mm(_mm(d['food'])['summary']),
            weight = _mm(_mm(d['day'])['weight']);
        final due = days
            .where((x) =>
                const ['completed', 'partial', 'missed'].contains(x['state']))
            .length;
        final done = days
            .where((x) => const ['completed', 'partial'].contains(x['state']))
            .length;
        final target = _ni(food['targetDays']),
            on = _ni(food['onTargetDays']),
            logged = _ni(food['daysLogged']);
        final change = _nn(weight['change']), unit = _st(weight['unit']);
        final up = [...days, ..._ml(_mm(d['next'])['days'])]
            .where((x) =>
                const ['upcoming', 'not_started'].contains(x['state']) &&
                _st(x['ymd']).compareTo(today) >= 0)
            .take(4)
            .toList();
        final streak = _ni(week['streak']);
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sectionHead('This week'),
              _WeekStrip(
                  days: days,
                  today: today,
                  onDay: (x) => _openDay(c, id, name, x)),
              const SizedBox(height: 14),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _figure(due == 0 ? '—' : '$done/$due',
                    due == 0 ? 'No workouts due yet' : 'Workouts done'),
                const SizedBox(width: 12),
                // Days without a log are unknown, so they are never counted against the client.
                target > 0
                    ? _figure('$on/$target', 'Logged days on\ncalorie target')
                    : _figure('$logged/7', 'Days with meals\nlogged'),
                const SizedBox(width: 12),
                _figure(
                    change == null
                        ? '—'
                        : '${change > 0 ? '+' : (change < 0 ? '−' : '')}${_num1(change.abs())} $unit',
                    change == null
                        ? 'Not enough weigh-ins'
                        : 'Weight, last\n4 weeks'),
              ]),
              if (streak > 1)
                Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text('$streak workouts in a row.',
                        style: const TextStyle(fontSize: 16))),
              _sectionHead('Upcoming workouts',
                  action: 'Training', onAction: () => onTab(2)),
              if (up.isEmpty)
                _caNone('Nothing is scheduled for the next two weeks.'),
              for (final x in up)
                _CaRow(
                    title: _st(x['workoutName']).isEmpty
                        ? 'Workout'
                        : _st(x['workoutName']),
                    sub: _dayName(_unYmd(_st(x['ymd']))),
                    onTap: () => _openDay(c, id, name, x)),
              _ClientNotes(id: id, name: name),
            ]);
      });
}

/// UTC offset the server understands; used only for records that didn't store their own day.
String _tzName() {
  final m = DateTime.now().timeZoneOffset.inMinutes;
  return '${m < 0 ? '-' : '+'}${'${m.abs() ~/ 60}'.padLeft(2, '0')}:${'${m.abs() % 60}'.padLeft(2, '0')}';
}

/// Opens what a day holds: the logged session when there is one, otherwise the plan (or a new workout).
Future<void> _openDay(BuildContext context, String id, String name,
    Map<String, dynamic> d) async {
  final plan = _st(d['planId']), state = _st(d['state']);
  if (plan.isNotEmpty &&
      const ['completed', 'partial', 'in_progress', 'paused'].contains(state)) {
    final r = await _caDo(
        context,
        () => _caCall('trainingApi',
            {'action': 'listSessions', 'clientId': id, 'limit': 100}),
        fail: 'That didn’t open');
    final s = _ml(r?['sessions']).where((s) => s['workoutId'] == plan).toList();
    if (s.isNotEmpty && context.mounted) {
      await _push(context, _SessionPage(id: _st(s.first['id'])));
      return;
    }
    if (r == null) return;
  }
  if (!context.mounted) return;
  await _push(
      context,
      _WorkoutEditorPage(
          clientId: id,
          clientName: name,
          date: _unYmd(_st(d['ymd'])),
          planId: plan.isEmpty ? null : plan));
}

// ----- notes -----

class _ClientNotes extends StatefulWidget {
  const _ClientNotes({required this.id, required this.name});
  final String id, name;
  @override
  State<_ClientNotes> createState() => _ClientNotesState();
}

class _ClientNotesState extends State<_ClientNotes> {
  int _t = 0;
  bool _all = false;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _sectionHead('Notes',
            action: 'Add',
            onAction: () =>
                _noteSheet(context, widget.id, widget.name, shared: _t == 1)),
        _nutTabs(const ['Only you', 'Shared with client'], _t,
            (i) => setState(() => _t = i)),
        _CaLoad(
          id: 'client:${widget.id}:notes',
          rows: 2,
          what: 'notes',
          load: () => _dash('listNotes', {'clientId': widget.id}),
          builder: (c, d) {
            final l = _ml(d[_t == 0 ? 'private' : 'shared']);
            if (l.isEmpty)
              return _caNone(_t == 0
                  ? 'Notes here are only for you. ${_firstName(widget.name)} can’t see them.'
                  : 'Nothing shared yet. ${_firstName(widget.name)} sees these in the app.');
            return Column(children: [
              for (final n in _all ? l : l.take(3))
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: _kLine))),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_st(n['content']),
                                    style: const TextStyle(
                                        fontSize: 16, height: 1.4)),
                                const SizedBox(height: 4),
                                Text(_ago(_ts(n['at'])),
                                    style: const TextStyle(
                                        fontSize: 14, color: _kGray)),
                              ]),
                        ),
                        if (_t == 0)
                          IconButton(
                              tooltip: 'Delete note',
                              icon: const Icon(Icons.delete_outline_rounded,
                                  size: 22, color: _kInk),
                              onPressed: () async {
                                if (!await _caConfirm(c, 'Delete this note?',
                                        'This can’t be undone.', 'Delete',
                                        danger: true) ||
                                    !c.mounted) return;
                                await _caDo(
                                    c,
                                    () => _dash('deleteNote', {
                                          'clientId': widget.id,
                                          'noteId': n['id']
                                        }),
                                    ok: 'Note deleted',
                                    fail: 'That didn’t delete');
                                await _caRefresh(['client:${widget.id}:notes']);
                              }),
                      ]),
                ),
              if (l.length > 3)
                _caLink(_all ? 'Show fewer' : 'Show all ${l.length}',
                    () => setState(() => _all = !_all)),
            ]);
          },
        ),
      ]);
}

Future<void> _noteSheet(BuildContext context, String id, String name,
    {bool shared = false}) async {
  final saved = await _showEnvSheet<bool>(
      context, (c) => _NoteForm(id: id, name: name, shared: shared));
  if (saved == true) await _caRefresh(['client:$id:notes']);
}

class _NoteForm extends StatefulWidget {
  const _NoteForm({required this.id, required this.name, required this.shared});
  final String id, name;
  final bool shared;
  @override
  State<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<_NoteForm> {
  final _c = TextEditingController();
  late bool _shared = widget.shared;
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await (_shared
          ? _dash('addFeedback', {
              'clientId': widget.id,
              'kind': 'day',
              'date': _ymd(_d0()),
              'content': _c.text.trim()
            })
          : _dash(
              'addNote', {'clientId': widget.id, 'content': _c.text.trim()}));
      if (mounted) {
        _envBanner(context, 'success', _shared ? 'Note shared' : 'Note saved');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _err = _caErr(e, 'Your note wasn’t saved. Try again.');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final first = _firstName(widget.name);
    return SingleChildScrollView(
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(context, 'Note about $first'),
            _CaField('Note', _c,
                lines: 4,
                max: _shared ? 2000 : 5000,
                error: _err,
                onChanged: (_) => setState(() {})),
            const SizedBox(height: 8),
            _caChoice(
                'Only you', !_shared, () => setState(() => _shared = false),
                sub: '$first can’t see it.'),
            _caChoice('Share with $first', _shared,
                () => setState(() => _shared = true),
                sub: 'It appears in their app and they get a notification.'),
            const SizedBox(height: 18),
            _Btn(_busy ? 'Saving…' : (_shared ? 'Share note' : 'Save note'),
                _busy || _c.text.trim().isEmpty ? null : _save,
                kind: _BtnKind.orange, height: 54, radius: 27),
          ]),
    );
  }
}

// ---------------- Nutrition ----------------

class _ClientNutrition extends StatefulWidget {
  const _ClientNutrition({required this.id, required this.name});
  final String id, name;
  @override
  State<_ClientNutrition> createState() => _ClientNutritionState();
}

class _ClientNutritionState extends State<_ClientNutrition> {
  int _r = 1;
  DateTime _from = _plus(_d0(), -6), _to = _d0();
  List<Map<String, dynamic>> _more = [];
  String? _oldest;
  bool _hasMore = false, _busy = false, _failedMore = false;

  Future<Map<String, dynamic>> _load() async {
    final d = await _dash('nutritionHistory', {
      'clientId': widget.id,
      'from': _ymd(_from),
      'to': _ymd(_to),
      'timeZone': _tzName()
    });
    if (mounted) {
      setState(() {
        _more = [];
        _oldest = _st(d['oldest']);
        _hasMore = d['hasMore'] == true;
      });
    }
    return d;
  }

  Future<void> _loadMore() async {
    setState(() {
      _busy = true;
      _failedMore = false;
    });
    final from = _from, to = _to;
    try {
      final d = await _dash('nutritionHistory', {
        'clientId': widget.id,
        'from': _ymd(from),
        'to': _ymd(to),
        'before': _oldest,
        'timeZone': _tzName()
      });
      if (mounted && from == _from && to == _to) {
        setState(() {
          _more = [..._more, ..._ml(d['meals'])];
          _oldest = _st(d['oldest']);
          _hasMore = d['hasMore'] == true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failedMore = true);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _range(int i) async {
    final t = _d0();
    if (i < 3) {
      return setState(() {
        _r = i;
        _from = _plus(t, i == 0 ? 0 : (i == 1 ? -6 : -29));
        _to = t;
        _oldest = null;
        _hasMore = false;
        _more = [];
      });
    }
    final a = await _caPickDay(context, _from, max: t, title: 'From');
    if (a == null || !mounted) return;
    final hi = _plus(a, 89).isAfter(t) ? t : _plus(a, 89);
    final b = await _caPickDay(context, _to.isBefore(a) ? hi : _to,
        min: a, max: hi, title: 'To');
    if (b == null || !mounted) return;
    setState(() {
      _r = 3;
      _from = a;
      _to = b;
      _oldest = null;
      _hasMore = false;
      _more = [];
    });
  }

  Widget _macro(String label, double? v, double? goal, {String unit = 'g'}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: MergeSemantics(
          child: Column(children: [
            Row(children: [
              Expanded(
                  child: Text(label,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w500))),
              Text(
                  v == null
                      ? '—'
                      : '${_commas(v)}${goal == null || goal <= 0 ? '' : ' / ${_commas(goal)}'} $unit',
                  style: const TextStyle(fontSize: 16, color: _kInk)),
            ]),
            if (goal != null && goal > 0) ...[
              const SizedBox(height: 7),
              _nxBar((v ?? 0) / goal)
            ],
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 10),
        _nutTabs(const ['Today', '7 days', '30 days', 'Custom'], _r, _range),
        _CaLoad(
          id: 'client:${widget.id}:food:${_ymd(_from)}:${_ymd(_to)}',
          what: 'nutrition',
          load: _load,
          builder: _content,
        ),
      ]);

  Widget _content(BuildContext context, Map<String, dynamic> d) {
    final s = _mm(d['summary']),
        days = _ml(d['days']),
        unit = _st(d['volumeUnit']);
    final one = _r == 0;
    final day = one && days.isNotEmpty ? days.first : <String, dynamic>{};
    final goalDay = days.firstWhere((x) => x['goal'] is Map, orElse: () => {});
    final goal = _mm(goalDay['goal']);
    final src = one ? day : s;
    final meals = [..._ml(d['meals']), ..._more];
    final logged = _ni(s['daysLogged']), inRange = _ni(s['daysInRange']);
    final hy = one ? _mm(day['hydration']) : _mm(s['hydration']);
    final water = one
        ? (hy.isEmpty ? null : _ni(hy['waterMl']) + _ni(hy['drinksMl']))
        : _nn(hy['averageMl']);
    final waterGoal = one ? _nn(hy['goalMl']) : null;
    final supp = [
      for (final x in days)
        for (final y in _ml(x['supplements'])) {...y, 'ymd': x['ymd']}
    ];
    final nut = _mm(src['nutrients']);
    const nn = {
      'fiber': ('Fiber', 'g'),
      'sugar': ('Sugar', 'g'),
      'sodium': ('Sodium', 'mg')
    };

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_r == 3)
        Align(
            alignment: Alignment.centerLeft,
            child: _caLink(
                '${_shortDate(_from)} to ${_shortDate(_to)}', () => _range(3))),
      _sectionHead(one ? 'Eaten today' : 'Daily average',
          action: goal.isEmpty ? 'Set goals' : 'Edit goals',
          onAction: () => _goalsSheet(context, widget.id, widget.name)),
      if (logged == 0)
        _caNone(one
            ? 'No meals logged yet today.'
            : 'No meals were logged in this range, so there is nothing to average.')
      else ...[
        Text(
            one
                ? '${_plural(_ni(day['meals']), 'meal')} logged'
                : 'From ${_plural(_ni(s['daysAveraged']), 'logged day')} of ${_plural(inRange, 'day')}${s['todayExcluded'] == true ? '. Today isn’t over, so it’s left out' : ''}.',
            style: const TextStyle(fontSize: 15, height: 1.35, color: _kGray)),
        const SizedBox(height: 6),
        _macro('Calories', _nn(src['calories']), _nn(goal['calories']),
            unit: 'kcal'),
        _macro('Protein', _nn(src['protein']), _nn(goal['protein'])),
        _macro('Carbs', _nn(src['carbs']), _nn(goal['carbs'])),
        _macro('Fat', _nn(src['fat']), _nn(goal['fat'])),
        if (!one && _ni(s['targetDays']) > 0)
          Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                  'Close to the calorie goal on ${_ni(s['onTargetDays'])} of ${_plural(_ni(s['targetDays']), 'logged day')}.',
                  style: const TextStyle(fontSize: 15.5, height: 1.4))),
      ],
      if (goal.isEmpty)
        _caNone('No nutrition goal is set for ${_firstName(widget.name)}.'),
      _sectionHead('Hydration'),
      if (water == null)
        _caNone(one
            ? 'Nothing logged yet today.'
            : 'No water or drinks were logged.')
      else ...[
        _CaRow(
            title: one ? 'Drunk today' : 'Average on logged days',
            value:
                '${_vol(water, unit)}${waterGoal == null ? '' : ' / ${_vol(waterGoal, unit)}'}',
            valueColor: _kInk,
            divider: false),
        if (!one && _ni(hy['goalDays']) > 0)
          Text(
              'Reached the water goal on ${_ni(hy['metDays'])} of ${_plural(_ni(hy['goalDays']), 'logged day')}.',
              style: const TextStyle(fontSize: 15.5)),
      ],
      if (logged > 0) ...[
        _sectionHead('Other nutrients'),
        for (final e in nn.entries)
          () {
            final v = _mm(nut[e.key]),
                x = _nn(v['value']),
                cov = _ni(v['coverage']);
            return _CaRow(
                title: e.value.$1,
                sub: x == null
                    ? 'The logged foods don’t report this'
                    : (cov < 95 ? 'Known for $cov% of the calories' : ''),
                value: x == null ? 'Unknown' : '${_num1(x)} ${e.value.$2}',
                valueColor: x == null ? _kGray : _kInk);
          }(),
      ],
      if (supp.isNotEmpty) ...[
        _sectionHead('Supplements'),
        for (final x in supp.take(12))
          _CaRow(
              title: _st(x['name']),
              sub: _st(x['amount']),
              value: one ? '' : _dayLabel(_unYmd(_st(x['ymd'])))),
      ],
      _sectionHead('Meals'),
      ..._mealRows(context, meals, days),
      if (_failedMore) _caNone('Couldn’t load more meals.'),
      if (_hasMore || _busy)
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: _busy
              ? const Center(
                  child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          color: _kOrange, strokeWidth: 2.5)))
              : _Btn('Show earlier meals', _loadMore,
                  kind: _BtnKind.outline, height: 48, radius: 24),
        ),
    ]);
  }

  /// Meals grouped by day. A day without any is named as not logged, which is different from having eaten nothing.
  List<Widget> _mealRows(BuildContext context, List<Map<String, dynamic>> meals,
      List<Map<String, dynamic>> days) {
    final by = <String, List<Map<String, dynamic>>>{};
    for (final m in meals) {
      by.putIfAbsent(_st(m['ymd']), () => []).add(m);
    }
    final out = <Widget>[];
    for (final d in days) {
      final y = _st(d['ymd']);
      if (_oldest != null && _hasMore && y.compareTo(_oldest!) < 0) break;
      out.add(Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 2),
        child: Row(children: [
          Expanded(
              child: Text(_dayLabel(_unYmd(y)),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700))),
          Text(
              _nn(d['calories']) == null
                  ? 'Not logged'
                  : '${_commas(_nn(d['calories']))} kcal',
              style: const TextStyle(fontSize: 15, color: _kGray)),
        ]),
      ));
      for (final m in by[y] ?? const <Map<String, dynamic>>[]) {
        final n = _ml(m['comments']).length;
        out.add(_CaRow(
          leading: _CaMealPhoto(m, 58),
          title: _st(m['description']).isEmpty
              ? _mealTypeLabel(_st(m['type']))
              : _st(m['description']),
          sub: [
            if (_st(m['type']).isNotEmpty) _cap(_st(m['type'])),
            _nn(m['calories']) == null
                ? 'Calories unknown'
                : '${_ni(m['calories'])} kcal',
            if (n > 0) _plural(n, 'comment')
          ].join(' · '),
          onTap: () async {
            final changed = await _push<bool>(context,
                _MealPage(clientId: widget.id, name: widget.name, meal: m));
            if (changed == true) _caRefresh(['client:${widget.id}:food']);
          },
        ));
      }
    }
    return out;
  }
}

/// The client's own photo when there is one; otherwise a neutral icon. Library pictures are marked as examples on the meal.
class _CaMealPhoto extends StatelessWidget {
  const _CaMealPhoto(this.m, this.size, {this.r = 12});
  final Map<String, dynamic> m;
  final double size, r;
  @override
  Widget build(BuildContext context) {
    final src =
        _mealImg({'image_path': m['imagePath'], 'image_url': m['imageUrl']});
    Widget img(String u) => Image.network(u,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * 3).clamp(100, 1400).round(),
        errorBuilder: (_, __, ___) =>
            const Icon(Icons.restaurant_outlined, color: _kGray, size: 22));
    return ClipRRect(
      borderRadius: BorderRadius.circular(r),
      child: Container(
        width: size,
        height: size,
        color: _kSubtle,
        child: src.isEmpty
            ? (_st(m['imageKey']).isEmpty
                ? const Icon(Icons.restaurant_outlined, color: _kGray, size: 22)
                : _foodPic(_st(m['imageKey']), size, r: r))
            : src.startsWith('http')
                ? img(src)
                : FutureBuilder<String>(
                    future: _mealPhotoUrl(src),
                    builder: (_, s) => (s.data ?? '').isEmpty
                        ? const SizedBox()
                        : img(s.data!)),
      ),
    );
  }
}

class _MealPage extends StatefulWidget {
  const _MealPage(
      {required this.clientId, required this.name, required this.meal});
  final String clientId, name;
  final Map<String, dynamic> meal;
  @override
  State<_MealPage> createState() => _MealPageState();
}

class _MealPageState extends State<_MealPage> {
  final _c = TextEditingController();
  late final List<Map<String, dynamic>> _comments =
      _ml(widget.meal['comments']);
  bool _busy = false, _changed = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final t = _c.text.trim();
    setState(() => _busy = true);
    final r = await _caDo(
        context,
        () => _dash('addFeedback', {
              'clientId': widget.clientId,
              'kind': 'meal',
              'mealId': widget.meal['id'],
              'content': t
            }),
        ok: 'Feedback sent',
        fail: 'Your feedback wasn’t sent');
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (r != null) {
        _changed = true;
        _c.clear();
        _comments.add({
          'content': t,
          'mine': true,
          'at': DateTime.now().toUtc().toIso8601String()
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.meal, at = _ts(m['at']);
    final w = math.min(MediaQuery.of(context).size.width - 40, 420.0);
    final own =
        _mealImg({'image_path': m['imagePath'], 'image_url': m['imageUrl']})
            .isNotEmpty;
    String g(String k) => _nn(m[k]) == null ? '—' : '${_num1(_nn(m[k])!)} g';
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) Navigator.pop(context, _changed);
      },
      child: _CaPage(
        title: _st(m['description']).isEmpty
            ? _mealTypeLabel(_st(m['type']))
            : _st(m['description']),
        sub: [
          if (_st(m['type']).isNotEmpty) _cap(_st(m['type'])),
          if (at != null)
            '${_dayLabel(at)}, ${TimeOfDay.fromDateTime(at).format(context)}'
        ].join(' · '),
        onBack: () => Navigator.pop(context, _changed),
        bottom: _wkBottomBar(context, [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: TextField(
                controller: _c,
                minLines: 1,
                maxLines: 4,
                onChanged: (_) => setState(() {}),
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(fontSize: 16.5, color: _kInk),
                decoration: InputDecoration(
                    hintText: 'Feedback for ${_firstName(widget.name)}…',
                    hintStyle: const TextStyle(color: _kGray),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 13),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: Color(0xFFE2E2E6))),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: _kOrange))),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
                width: 84,
                child: _Btn(
                    'Send', _busy || _c.text.trim().isEmpty ? null : _send,
                    kind: _BtnKind.orange, height: 48, radius: 24)),
          ]),
        ]),
        children: [
          const SizedBox(height: 16),
          if (own || _st(m['imageKey']).isNotEmpty)
            Center(child: _CaMealPhoto(m, own ? w : 140, r: 20)),
          if (!own && _st(m['imageKey']).isNotEmpty)
            const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Example picture, not the client’s photo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: _kGray))),
          const SizedBox(height: 18),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _figure(_nn(m['calories']) == null ? '—' : '${_ni(m['calories'])}',
                'Calories'),
            _figure(g('protein'), 'Protein'),
            _figure(g('carbs'), 'Carbs'),
            _figure(g('fat'), 'Fat'),
          ]),
          if (m['aiEstimated'] == true) _caNone('Estimated from a photo.'),
          if (m['incomplete'] == true)
            _caNone(
                'Some foods in this meal have no nutrition values, so the totals are low.'),
          if (_ml(m['ingredients']).isNotEmpty) _sectionHead('Ingredients'),
          for (final i in _ml(m['ingredients']))
            _CaRow(
                title: _st(i['name']),
                sub: _st(i['amount']),
                value: _nn(i['calories']) == null
                    ? ''
                    : '${_ni(i['calories'])} kcal'),
          _sectionHead('Feedback'),
          if (_comments.isEmpty) _caNone('No feedback on this meal yet.'),
          for (final x in _comments)
            _CaRow(
                title: x['mine'] == true ? 'You' : _firstName(widget.name),
                sub: _st(x['content']),
                subLines: 20,
                value: _ago(_ts(x['at']))),
        ],
      ),
    );
  }
}

Future<void> _goalsSheet(BuildContext context, String id, String name) async {
  Map<String, dynamic>? d;
  try {
    final t = _ymd(_d0());
    d = await _dash('nutritionHistory',
        {'clientId': id, 'from': t, 'to': t, 'timeZone': _tzName()});
  } catch (e) {
    if (context.mounted)
      _envBanner(context, 'error', 'Couldn’t load the current goals',
          message: _caErr(e));
    return;
  }
  if (!context.mounted) return;
  final days = _ml(d['days']);
  final ok = await _showEnvSheet<bool>(
      context,
      (c) => _GoalsForm(
          id: id,
          name: name,
          goal: days.isEmpty ? const {} : _mm(days.first['goal']),
          unit: _st(d!['volumeUnit'])));
  if (ok == true) await _caRefresh(['client:$id']);
}

class _GoalsForm extends StatefulWidget {
  const _GoalsForm(
      {required this.id,
      required this.name,
      required this.goal,
      required this.unit});
  final String id, name, unit;
  final Map<String, dynamic> goal;
  @override
  State<_GoalsForm> createState() => _GoalsFormState();
}

class _GoalsFormState extends State<_GoalsForm> {
  late final _c = {
    for (final k in const ['calories', 'protein', 'carbs', 'fat'])
      k: TextEditingController(
          text: _ni(widget.goal[k]) > 0 ? '${_ni(widget.goal[k])}' : '')
  };
  late final int _wasMl = _ni(widget.goal['waterMl']);
  late final String _wasWater = _wasMl == 0
      ? ''
      : (widget.unit == 'ml' ? '$_wasMl' : '${(_wasMl / 29.5735).round()}');
  late final _w = TextEditingController(text: _wasWater);
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    for (final c in [..._c.values, _w]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _cal => (_parseNum(_c['calories']!) ?? 0).round();
  int _g(String k) => (_parseNum(_c[k]!) ?? 0).round();

  Future<void> _save() async {
    if (_cal < 500 || _cal > 10000)
      return setState(
          () => _err = 'Enter daily calories between 500 and 10,000.');
    setState(() {
      _busy = true;
      _err = null;
    });
    // An untouched water goal keeps its exact value; only a new number is converted.
    final water = _w.text.trim() == _wasWater
        ? _wasMl
        : ((_parseNum(_w) ?? 0) * (widget.unit == 'ml' ? 1 : 29.5735)).round();
    try {
      await _dash('setNutritionGoal', {
        'clientId': widget.id,
        'calories': _cal,
        'protein': _g('protein'),
        'carbs': _g('carbs'),
        'fat': _g('fat'),
        'waterMl': water
      });
      if (mounted) {
        _envBanner(context, 'success', 'Goals saved',
            message: '${_firstName(widget.name)} will see them today.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _err = _caErr(e, 'The goals weren’t saved. Try again.');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    void ch() => setState(() => _err = null);
    final implied = _g('protein') * 4 + _g('carbs') * 4 + _g('fat') * 9;
    final off = _cal > 0 && implied > 0 && (implied - _cal).abs() / _cal > 0.1;
    return SingleChildScrollView(
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(
                context, 'Daily goals', 'For ${widget.name}, starting today.'),
            const SizedBox(height: 8),
            _fieldRow(null, 'Calories',
                _numField(_c['calories']!, 'kcal', 'Calories', ch)),
            _fieldRow(
                null, 'Protein', _numField(_c['protein']!, 'g', 'Protein', ch)),
            _fieldRow(null, 'Carbs', _numField(_c['carbs']!, 'g', 'Carbs', ch)),
            _fieldRow(null, 'Fat', _numField(_c['fat']!, 'g', 'Fat', ch)),
            _fieldRow(null, 'Water',
                _numField(_w, widget.unit == 'ml' ? 'ml' : 'oz', 'Water', ch)),
            if (off)
              _caNone(
                  'The macros add up to about ${_commas(implied.toDouble())} kcal.'),
            if (_err != null)
              Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_err!,
                      style: const TextStyle(fontSize: 15.5, color: _kRed))),
            const SizedBox(height: 18),
            _Btn(_busy ? 'Saving…' : 'Save goals', _busy ? null : _save,
                kind: _BtnKind.orange, height: 54, radius: 27),
          ]),
    );
  }
}

// ---------------- Training ----------------

class _ClientTraining extends StatefulWidget {
  const _ClientTraining({required this.id, required this.name});
  final String id, name;
  @override
  State<_ClientTraining> createState() => _ClientTrainingState();
}

class _ClientTrainingState extends State<_ClientTraining> {
  DateTime _week = _d0();

  Future<Map<String, dynamic>> _load() async {
    final r = await Future.wait([
      _progs('listAssignments', {'clientId': widget.id}),
      _caCall('trainingApi',
          {'action': 'listSessions', 'clientId': widget.id, 'limit': 15}),
      _caCall('videoReviewsApi', {'action': 'list', 'clientId': widget.id}),
    ]);
    return {...r[0], ...r[1], ...r[2]};
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.id, name = widget.name;
    final monday = _plus(_week, 1 - _week.weekday),
        thisWeek = _d0().difference(monday).inDays.clamp(-1, 7);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 8),
      Row(children: [
        _caIconBtn(Icons.chevron_left_rounded, 'Previous week',
            () => setState(() => _week = _plus(_week, -7))),
        Expanded(
            child: Text(
                thisWeek >= 0 && thisWeek < 7
                    ? 'This week'
                    : 'Week of ${_shortDate(monday)}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600))),
        _caIconBtn(Icons.chevron_right_rounded, 'Next week',
            () => setState(() => _week = _plus(_week, 7))),
      ]),
      _CaLoad(
        id: 'client:$id:week:${_ymd(monday)}',
        what: 'this week',
        load: () => _dash('clientWeek', {'clientId': id, 'date': _ymd(_week)}),
        builder: (c, w) {
          final days = _ml(w['days']);
          return Column(children: [
            for (final d in days)
              () {
                final s = _st(d['state']), day = _unYmd(_st(d['ymd']));
                final empty = _st(d['planId']).isEmpty;
                final past = _st(d['ymd']).compareTo(_st(w['today'])) < 0;
                return _CaRow(
                  title: empty
                      ? (s == 'rest' ? 'Rest day' : 'Nothing planned')
                      : _st(d['workoutName']),
                  sub: '${_kDays[day.weekday - 1]}, ${_shortDate(day)}',
                  value: empty ? (past ? '' : 'Add') : _kStateLabel[s] ?? '',
                  valueColor: empty ? _kOrange : _stateColor(s),
                  chevron: !empty,
                  onTap: empty && past ? null : () => _openDay(c, id, name, d),
                );
              }(),
          ]);
        },
      ),
      _CaLoad(
        id: 'client:$id:training',
        what: 'training',
        load: _load,
        builder: (c, d) {
          final asg = _ml(d['assignments'])
              .where((a) => a['status'] == 'active')
              .toList();
          final ses = _ml(d['sessions']), vids = _ml(d['submissions']);
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _sectionHead('Programs',
                    action: 'Assign',
                    onAction: () => _push(context,
                        _ProgramsPage(kind: 0, assignTo: {id}, picking: true))),
                if (asg.isEmpty) _caNone('No program is assigned.'),
                for (final a in asg)
                  _CaRow(
                      title: _st(a['programName']),
                      sub:
                          'Started ${_shortDate(_unYmd(_st(a['startDate'])))} · Version ${_ni(a['programVersion'])}',
                      onTap: () async {
                        final k = await _caMenu(c, _st(a['programName']), [
                          ('open', Icons.open_in_new_rounded, 'Open program'),
                          (
                            'end',
                            Icons.stop_circle_outlined,
                            'End for ${_firstName(name)}'
                          )
                        ]);
                        if (!c.mounted) return;
                        if (k == 'open')
                          await _push(c, _ProgramPage(id: _st(a['programId'])));
                        if (k == 'end' &&
                            await _caConfirm(
                                c,
                                'End this program?',
                                'Upcoming workouts that ${_firstName(name)} hasn’t started are removed. Finished workouts stay.',
                                'End program',
                                danger: true) &&
                            c.mounted) {
                          await _caDo(
                              c,
                              () => _progs('cancelAssignment',
                                  {'assignmentId': a['id']}),
                              ok: 'Program ended');
                          await _caRefresh(['client:$id', 'overview']);
                        }
                      }),
                _sectionHead('Logged workouts'),
                if (ses.isEmpty)
                  _caNone('${_firstName(name)} hasn’t logged a workout yet.'),
                for (final s in ses) _sessionRow(c, s),
                if (vids.isNotEmpty) _sectionHead('Form videos'),
                for (final v in vids.take(10)) _videoRow(c, v, person: false),
              ]);
        },
      ),
    ]);
  }
}

Widget _sessionRow(BuildContext c, Map<String, dynamic> s) {
  final t = _ts(s['startedAt']);
  final st = _st(s['status']);
  return _CaRow(
    title: _st(s['workoutName']).isEmpty ? 'Workout' : _st(s['workoutName']),
    sub: [
      if (t != null) _dayLabel(t),
      '${_ni(s['exercisesCompleted'])} of ${_plural(_ni(s['exercisesTotal']), 'exercise')}',
      if (_ni(s['painReports']) > 0)
        _plural(_ni(s['painReports']), 'pain report'),
    ].join(' · '),
    value: switch (st) {
      'completed' => 'Completed',
      'partial' => 'Partly done',
      'abandoned' => 'Stopped',
      'saved' => 'Saved for later',
      _ => 'In progress'
    },
    valueColor:
        st == 'completed' ? _kGreen : (st == 'partial' ? _kOrange : _kGray),
    onTap: () => _push(c, _SessionPage(id: _st(s['id']))),
  );
}

/// What the client did in one workout: every set against the plan, notes, pain reports and videos.
class _SessionPage extends StatelessWidget {
  const _SessionPage({required this.id});
  final String id;

  static String _set(Map<String, dynamic> s) {
    final u = _st(s['unit']);
    final sec = _nn(s['actualDurationSec']),
        reps = _nn(s['actualReps']),
        w = _nn(s['actualWeight']);
    if (s['completed'] != true && reps == null && sec == null)
      return 'Not done';
    if (sec != null) return _durS(sec.round());
    final r = reps == null ? '—' : '${reps.round()} reps';
    return w == null || w == 0 || u == 'bodyweight' ? r : '$r × ${_num1(w)} $u';
  }

  static String _plan(Map<String, dynamic> s) {
    final sec = _nn(s['prescribedDurationSec']),
        reps = _nn(s['prescribedReps']),
        w = _nn(s['prescribedWeight']);
    if (s['extra'] == true) return 'extra set';
    if (sec != null) return 'plan ${_durS(sec.round())}';
    if (reps == null) return '';
    return 'plan ${reps.round()}${w == null || w == 0 ? '' : ' × ${_num1(w)}'}';
  }

  @override
  Widget build(BuildContext context) => _CaPage(refresh: [
        'session:$id'
      ], children: [
        _CaLoad(
          id: 'session:$id',
          what: 'this workout',
          load: () =>
              _caCall('trainingApi', {'action': 'getSession', 'sessionId': id}),
          builder: (c, d) {
            final s = _mm(d['session']),
                ex = _ml(d['exercises']),
                pain = _ml(d['painReports']),
                vids = _ml(d['videos']);
            final t = _ts(s['startedAt']), active = _nn(s['activeSec']);
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                      header: true,
                      child: Text(
                          _st(s['workoutName']).isEmpty
                              ? 'Workout'
                              : _st(s['workoutName']),
                          style: _serif(32))),
                  if (t != null)
                    Text(
                        '${_dayLabel(t)}, ${TimeOfDay.fromDateTime(t).format(c)}',
                        style: const TextStyle(fontSize: 16, color: _kGray)),
                  const SizedBox(height: 18),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _figure(active == null ? '—' : _dur(active.round()),
                        active == null ? 'Time not measured' : 'Active time'),
                    const SizedBox(width: 10),
                    _figure(
                        '${_ni(s['setsCompleted'])}/${_ni(s['setsAssigned'])}',
                        'Sets'),
                    const SizedBox(width: 10),
                    _figure(
                        _ni(s['volume']) == 0
                            ? '—'
                            : '${_commas(_nn(s['volume']))} ${_st(s['weightUnit'])}',
                        'Volume'),
                  ]),
                  if (_ni(s['prCount']) > 0)
                    _caNone(
                        '${_plural(_ni(s['prCount']), 'personal record')} in this workout.'),
                  if (_st(s['note']).isNotEmpty) ...[
                    _sectionHead('Client’s note'),
                    Text(_st(s['note']),
                        style: const TextStyle(fontSize: 16, height: 1.45))
                  ],
                  if (pain.isNotEmpty) _sectionHead('Pain reports'),
                  for (final p in pain)
                    _CaRow(
                        leading: const Icon(Icons.healing_outlined,
                            size: 26, color: _kRed),
                        title: [
                          _st(p['exerciseName']),
                          if (_st(p['bodyArea']).isNotEmpty)
                            _st(p['bodyArea']).toLowerCase()
                        ].join(', '),
                        sub: [
                          'Severity ${_ni(p['severity'])} of 10',
                          switch (_st(p['outcome'])) {
                            'stopped' => 'stopped the exercise',
                            'modified' => 'changed the exercise',
                            _ => 'kept going'
                          },
                          if (_st(p['description']).isNotEmpty)
                            _st(p['description'])
                        ].join(' · '),
                        subLines: 6),
                  _sectionHead('Exercises'),
                  if (ex.isEmpty) _caNone('No sets were logged.'),
                  for (final e in ex)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: _kLine))),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                                _st(e['performedName']).isNotEmpty
                                    ? _st(e['performedName'])
                                    : _st(e['exerciseName']),
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w600)),
                            if (_st(e['replacedWith']).isNotEmpty)
                              Text(
                                  'Instead of ${_st(e['exerciseName'])}${_st(e['modifiedReason']).isEmpty ? '' : ': ${_st(e['modifiedReason'])}'}',
                                  style: const TextStyle(
                                      fontSize: 14.5, color: _kGray)),
                            if (_st(e['skippedReason']).isNotEmpty)
                              Text('Skipped: ${_st(e['skippedReason'])}',
                                  style: const TextStyle(
                                      fontSize: 15, color: _kGray)),
                            for (final (i, x) in _ml(e['sets']).indexed)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Row(children: [
                                  SizedBox(
                                      width: 54,
                                      child: Text('Set ${i + 1}',
                                          style: const TextStyle(
                                              fontSize: 15, color: _kGray))),
                                  Expanded(
                                      child: Text(_set(x),
                                          style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w500))),
                                  Text(
                                      [
                                        _plan(x),
                                        if (_nn(x['rpe']) != null)
                                          'RPE ${_num1(_nn(x['rpe'])!)}'
                                      ].where((v) => v.isNotEmpty).join(' · '),
                                      style: const TextStyle(
                                          fontSize: 14, color: _kGray)),
                                ]),
                              ),
                            if (_st(e['note']).isNotEmpty)
                              Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text('“${_st(e['note'])}”',
                                      style: const TextStyle(
                                          fontSize: 15.5, height: 1.4))),
                          ]),
                    ),
                  if (vids.isNotEmpty) _sectionHead('Form videos'),
                  for (final v in vids)
                    _CaRow(
                        title: _st(v['exerciseName']),
                        sub: _reviewLabel(_st(v['reviewStatus'])),
                        onTap: () => _push(c, _ReviewPage(id: _st(v['id'])))),
                ]);
          },
        ),
      ]);
}

// ---------------- Progress ----------------

class _ClientProgress extends StatefulWidget {
  const _ClientProgress({required this.id, required this.name});
  final String id, name;
  @override
  State<_ClientProgress> createState() => _ClientProgressState();
}

class _ClientProgressState extends State<_ClientProgress> {
  int _r = 1;
  static const _days = [30, 90, 365, 0];

  Future<Map<String, dynamic>> _load() async {
    final r = await Future.wait([
      _dash('clientProgress', {'clientId': widget.id}),
      _caCall('trainingApi',
          {'action': 'listSessions', 'clientId': widget.id, 'limit': 100}),
    ]);
    return {...r[0], 'sessions': r[1]['sessions']};
  }

  @override
  Widget build(BuildContext context) => _CaLoad(
      id: 'client:${widget.id}:progress',
      what: 'progress',
      load: _load,
      builder: _content);

  Widget _content(BuildContext context, Map<String, dynamic> d) {
    final unit = _st(d['unit']) == 'kg' ? 'kg' : 'lb';
    final rows = _ml(d['rows']);
    final w = rows
        .where((r) => _nn(r['weightKg']) != null && _ts(r['at']) != null)
        .toList();
    final now = DateTime.now();
    final from = _days[_r] == 0
        ? (w.isEmpty ? now : _ts(w.first['at'])!)
        : _plus(_d0(), -_days[_r]);
    final shown = w.where((r) => !_ts(r['at'])!.isBefore(from)).toList();
    double out(Map<String, dynamic> r) => _wOut(_nn(r['weightKg'])!, unit);
    final first = w.isEmpty ? null : out(w.first),
        last = w.isEmpty ? null : out(w.last);
    final target =
        _nn(d['targetKg']) == null ? null : _wOut(_nn(d['targetKg'])!, unit);
    final first_ = _firstName(widget.name);

    Widget latest(
        String label, double? Function(Map<String, dynamic>) get, String u,
        {double k = 1}) {
      final l = rows.where((r) => get(r) != null).toList();
      if (l.isEmpty) return const SizedBox();
      final a = get(l.first)! * k, b = get(l.last)! * k, ch = b - a;
      return _CaRow(
          title: label,
          sub:
              'Measured ${_dayLabel(_ts(l.last['at']) ?? now)}${l.length > 1 ? ' · ${ch.abs() < .05 ? 'no change' : '${ch > 0 ? '+' : '−'}${_num1((ch.abs() * 10).round() / 10)}${u == '%' ? ' points' : ' $u'}'} since ${_shortDate(_ts(l.first['at']) ?? now)}' : ''}',
          value: '${_num1((b * 10).round() / 10)}${u == '%' ? '' : ' '}$u',
          valueColor: _kInk);
    }

    final len = unit == 'kg' ? ('cm', 1.0) : ('in', 1 / 2.54);
    const sites = {
      'waist': 'Waist',
      'chest': 'Chest',
      'hips': 'Hips',
      'upper_arm': 'Upper arm',
      'thigh': 'Thigh'
    };
    final tape = [
      for (final e in sites.entries)
        if (rows.any((r) => _nn(_mm(r['sites'])[e.key]) != null))
          latest(e.value, (r) => _nn(_mm(r['sites'])[e.key]), len.$1, k: len.$2)
    ];
    final comp = [
      if (rows.any((r) => _nn(r['bodyFatPct']) != null))
        latest('Body fat', (r) => _nn(r['bodyFatPct']), '%'),
      if (rows.any((r) => _nn(r['muscleKg']) != null))
        latest('Muscle mass', (r) => _nn(r['muscleKg']), unit,
            k: unit == 'kg' ? 1 : 2.2046226),
    ];
    final ses = _ml(d['sessions']);
    final done = ses
        .where((s) => const ['completed', 'partial'].contains(s['status']))
        .length;
    final prs = ses.fold<int>(0, (a, s) => a + _ni(s['prCount']));
    final photos = _ml(d['photos']);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _sectionHead('Weight'),
      if (w.isEmpty)
        _caNone('$first_ hasn’t recorded a weight yet.')
      else ...[
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _figure('${_num1((last! * 10).round() / 10)} $unit',
              'Latest, ${_dayLabel(_ts(w.last['at'])!)}'),
          if (shown.length > 1)
            () {
              final c = out(shown.last) - out(shown.first);
              return _figure(
                  '${c > .04 ? '+' : (c < -.04 ? '−' : '')}${_num1((c.abs() * 10).round() / 10)} $unit',
                  'Change in this range');
            }(),
        ]),
        const SizedBox(height: 8),
        _nutTabs(const ['1 month', '3 months', '1 year', 'All'], _r,
            (i) => setState(() => _r = i)),
        const SizedBox(height: 14),
        if (shown.isEmpty)
          _caNone('No weigh-ins in this range.')
        else
          _WeightChart(
              key: ValueKey(_r),
              times: [for (final r in shown) _ts(r['at'])!],
              values: [for (final r in shown) out(r)],
              unit: unit,
              from: from,
              to: now),
      ],
      _sectionHead('Goal'),
      if (target == null)
        _caNone('$first_ hasn’t set a goal weight.')
      else if (first == null || last == null)
        _caNone('Goal weight: ${_num1((target * 10).round() / 10)} $unit.')
      else ...[
        Row(children: [
          Expanded(
              child: Text(
                  'Goal weight ${_num1((target * 10).round() / 10)} $unit',
                  style: const TextStyle(
                      fontSize: 16.5, fontWeight: FontWeight.w500))),
          Text(
              (last - target).abs() < .25
                  ? 'Reached'
                  : '${_num1(((last - target).abs() * 10).round() / 10)} $unit to go',
              style: const TextStyle(fontSize: 15.5, color: _kGray)),
        ]),
        if ((first - target).abs() > .25) ...[
          const SizedBox(height: 10),
          _nxBar((first - last) / (first - target), h: 5)
        ],
      ],
      _sectionHead('Milestones'),
      if (done == 0 && prs == 0)
        _caNone('Milestones appear once $first_ logs workouts.'),
      if (done > 0)
        _CaRow(
            title: 'Workouts done',
            value: ses.length >= 100 ? '$done of the last 100' : '$done',
            valueColor: _kInk),
      if (prs > 0)
        _CaRow(title: 'Personal records', value: '$prs', valueColor: _kInk),
      if (comp.isNotEmpty) ...[_sectionHead('Body composition'), ...comp],
      if (tape.isNotEmpty) ...[_sectionHead('Measurements'), ...tape],
      _sectionHead('Progress photos'),
      if (d['photosShared'] != true)
        _caNone(
            '$first_ keeps their progress photos private. They can share them with you from their settings.')
      else if (photos.isEmpty)
        _caNone('$first_ hasn’t added progress photos yet.')
      else
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 10),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: .72,
          children: [
            for (final p in photos)
              Semantics(
                button: true,
                label:
                    '${_cap(_st(p['angle']))} photo, ${_dayLabel(_ts(p['at']) ?? now)}',
                child: GestureDetector(
                  onTap: () => showDialog<void>(
                      context: context,
                      barrierColor: Colors.black,
                      builder: (x) => GestureDetector(
                          onTap: () => Navigator.pop(x),
                          child: InteractiveViewer(
                              child: Center(
                                  child:
                                      _ProgressImage(path: _st(p['path'])))))),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                            child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: _ProgressImage(path: _st(p['path'])))),
                        const SizedBox(height: 4),
                        Text(_shortDate(_ts(p['at']) ?? now),
                            style:
                                const TextStyle(fontSize: 13, color: _kGray)),
                      ]),
                ),
              ),
          ],
        ),
    ]);
  }
}

// ================= Coach app: messages and form videos =================

Future<void> _openChat(
    BuildContext context, String id, String name, String photo) async {
  await _push(
      context,
      _PeerChatPage(
          peerRef: FirebaseFirestore.instance.collection('users').doc(id),
          peerName: name,
          peerPhoto: photo,
          onPeerProfile: null));
  await _caRefresh(const ['inbox']);
}

class _InboxTab extends StatefulWidget {
  const _InboxTab();
  @override
  State<_InboxTab> createState() => _InboxTabState();
}

class _InboxTabState extends State<_InboxTab> {
  final _q = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: _kOrange,
        backgroundColor: Colors.white,
        onRefresh: () => _caRefresh(const ['inbox']),
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Semantics(header: true, child: Text('Messages', style: _serif(34))),
            const SizedBox(height: 12),
            _caSearch(_q, 'Search by client', () => setState(() {})),
            const SizedBox(height: 4),
            _CaLoad(
              id: 'inbox',
              what: 'your messages',
              rows: 7,
              load: () =>
                  _caCall('messagesApi', {'action': 'listConversations'}),
              builder: (c, d) {
                final all = _ml(d['conversations']);
                if (all.isEmpty) {
                  return _CaEmpty(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'No conversations yet',
                      body:
                          'You can message a client as soon as they join your team.',
                      action: 'Invite a client',
                      onAction: () => _inviteSheet(context));
                }
                final q = _q.text.trim().toLowerCase();
                final rows = all
                    .where(
                        (x) => _st(x['clientName']).toLowerCase().contains(q))
                    .toList();
                return Column(children: [
                  if (rows.isEmpty)
                    _caNone('No client matches “${_q.text.trim()}”.'),
                  for (final x in rows) _row(c, x),
                ]);
              },
            ),
          ],
        ),
      );

  Widget _row(BuildContext context, Map<String, dynamic> x) {
    final m = x['lastMessage'] is Map ? _mm(x['lastMessage']) : null,
        n = _ni(x['unread']),
        t = _ts(m?['createdAt']);
    final text = m == null
        ? 'Say hello'
        : '${m['fromCoach'] == true ? 'You: ' : ''}${_st(m['text']).replaceAll('\n', ' ')}';
    return _CaRow(
      key: ValueKey(x['clientId']),
      leading: _ProfileAvatar(
          url: _st(x['clientPhotoUrl']), name: _st(x['clientName']), size: 52),
      title: _st(x['clientName']),
      sub: x['active'] == true ? text : '$text · No longer on your team',
      bold: n > 0,
      onTap: () => _openChat(context, _st(x['clientId']), _st(x['clientName']),
          _st(x['clientPhotoUrl'])),
      chevron: false,
      trailing: Semantics(
        label: n > 0 ? '$n unread' : null,
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(t == null ? '' : _notifTime(t, DateTime.now()),
                  style: const TextStyle(fontSize: 13.5, color: _kGray)),
              if (n > 0)
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  constraints: const BoxConstraints(minWidth: 22),
                  height: 22,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                      color: _kOrange, borderRadius: BorderRadius.circular(11)),
                  child: Text('$n',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ),
            ]),
      ),
    );
  }
}

// ---------------- Form videos ----------------

String _reviewLabel(String s) => switch (s) {
      'reviewed' || 'completed' => 'Feedback sent',
      'rerecord' => 'New video requested',
      'in_review' => 'Draft feedback',
      _ => 'To review'
    };

Widget _videoRow(BuildContext c, Map<String, dynamic> v,
        {bool person = true}) =>
    _CaRow(
      leading: person
          ? _ProfileAvatar(
              url: _st(v['clientPhotoUrl']),
              name: _st(v['clientName']),
              size: 46)
          : const Icon(Icons.videocam_outlined, size: 26, color: _kInk),
      title: person ? _st(v['clientName']) : _st(v['exerciseName']),
      sub: [if (person) _st(v['exerciseName']), _ago(_ts(v['uploadedAt']))]
          .where((t) => t.isNotEmpty)
          .join(' · '),
      value: _reviewLabel(_st(v['reviewStatus'])),
      valueColor: v['bucket'] == 'completed' ? _kGray : _kOrange,
      onTap: () => _push(c, _ReviewPage(id: _st(v['id']))),
    );

class _ReviewsPage extends StatefulWidget {
  const _ReviewsPage();
  @override
  State<_ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<_ReviewsPage> {
  int _t = 0;
  @override
  Widget build(BuildContext context) =>
      _CaPage(title: 'Form videos', refresh: const [
        'videos'
      ], children: [
        const SizedBox(height: 6),
        _nutTabs(
            const ['To review', 'Done'], _t, (i) => setState(() => _t = i)),
        _CaLoad(
          id: 'videos',
          what: 'form videos',
          load: () => _caCall('videoReviewsApi', {'action': 'list'}),
          builder: (c, d) {
            final l = _ml(d['submissions'])
                .where((v) => (v['bucket'] == 'completed') == (_t == 1))
                .toList();
            if (l.isEmpty) {
              return _CaEmpty(
                  icon: Icons.videocam_outlined,
                  title: _t == 0 ? 'Nothing to review' : 'No reviews yet',
                  body: _t == 0
                      ? 'Videos your clients record during workouts appear here.'
                      : 'Videos you’ve given feedback on are kept here.');
            }
            return Column(children: [for (final v in l) _videoRow(c, v)]);
          },
        ),
      ]);
}

String _mmss(num s) =>
    '${s ~/ 60}:${(s % 60).floor().toString().padLeft(2, '0')}';

class _ReviewPage extends StatefulWidget {
  const _ReviewPage({required this.id});
  final String id;
  @override
  State<_ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<_ReviewPage> {
  final _sum = TextEditingController();
  List<Map<String, dynamic>> _notes = [];
  VideoPlayerController? _v;
  bool _filled = false,
      _dirty = false,
      _busy = false,
      _videoFailed = false,
      _done = false;

  @override
  void dispose() {
    _v?.dispose();
    _sum.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _load() async {
    final d =
        await _caCall('videoReviewsApi', {'action': 'get', 'id': widget.id});
    final s = _mm(d['submission']);
    if (!mounted) return d;
    if (!_filled) {
      _filled = true;
      _done = s['bucket'] == 'completed';
      final f = _ml(s['feedback']);
      if (!_done) {
        // A draft from here or from the web carries on where it stopped.
        _sum.text = _st(f.firstWhere((x) => x['id'] == 'draft-summary',
            orElse: () => {})['comment']);
        _notes = [
          for (final x in f)
            if (_st(x['id']).startsWith('draft-') && x['id'] != 'draft-summary')
              {'text': x['comment'], 'atSeconds': x['atSeconds']}
        ];
      }
    }
    final url = _st(s['videoUrl']);
    if (url.isNotEmpty && _v == null) {
      final v = VideoPlayerController.networkUrl(Uri.parse(url));
      _v = v;
      v.initialize().then((_) {
        if (mounted) setState(() {});
      }).catchError((_) {
        if (mounted) setState(() => _videoFailed = true);
      });
    } else if (url.isEmpty && mounted) {
      setState(() => _videoFailed = true);
    }
    return d;
  }

  Future<bool> _save(String outcome) async {
    setState(() => _busy = true);
    final r = await _caDo(
        context,
        () => _caCall('videoReviewsApi', {
              'action': 'save',
              'id': widget.id,
              'outcome': outcome,
              'summary': _sum.text.trim(),
              'comments': _notes
            }),
        ok: switch (outcome) {
          'complete' => 'Feedback sent',
          'rerecord' => 'New video requested',
          _ => 'Draft saved'
        },
        fail: outcome == 'draft'
            ? 'Your draft wasn’t saved'
            : 'Your feedback wasn’t sent');
    if (mounted) setState(() => _busy = false);
    if (r == null) return false;
    _dirty = false;
    _caRefresh(const ['videos', 'overview', 'client:']);
    return true;
  }

  Future<void> _leave() async {
    if (_dirty && !_done && !await _save('draft')) {
      if (!mounted ||
          !await _caConfirm(context, 'Leave without saving?',
              'Your feedback so far will be lost.', 'Leave', danger: true))
        return;
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _addNote() async {
    final at = _v?.value.isInitialized == true
        ? _v!.value.position.inMilliseconds / 1000
        : null;
    _v?.pause();
    final c = TextEditingController();
    final t = await _showEnvSheet<String>(
        context,
        (x) => StatefulBuilder(
            builder: (x, set) => SingleChildScrollView(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _sheetHead(x,
                            at == null ? 'Comment' : 'Comment at ${_mmss(at)}'),
                        _CaField('What should they change or keep?', c,
                            lines: 3, max: 1000, onChanged: (_) => set(() {})),
                        const SizedBox(height: 18),
                        _Btn(
                            'Add comment',
                            c.text.trim().isEmpty
                                ? null
                                : () => Navigator.pop(x, c.text.trim()),
                            kind: _BtnKind.orange,
                            height: 54,
                            radius: 27),
                      ]),
                )));
    if (t == null || !mounted) return;
    setState(() {
      _dirty = true;
      _notes = [
        ..._notes,
        {'text': t, 'atSeconds': at}
      ]..sort((a, b) =>
          (_nn(a['atSeconds']) ?? -1).compareTo(_nn(b['atSeconds']) ?? -1));
    });
  }

  Widget _player() {
    final v = _v;
    if (_videoFailed) {
      return Container(
          height: 200,
          color: _kSubtle,
          alignment: Alignment.center,
          child: const Text('This video couldn’t be played.',
              style: TextStyle(fontSize: 16, color: _kGray)));
    }
    if (v == null || !v.value.isInitialized) {
      return Container(
          height: 240,
          color: const Color(0xFF161618),
          alignment: Alignment.center,
          child: const CircularProgressIndicator(
              color: Colors.white, strokeWidth: 2.5));
    }
    return Column(children: [
      ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .48),
        child: AspectRatio(
          aspectRatio: v.value.aspectRatio,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: v,
              builder: (_, s, __) => Semantics(
                button: true,
                label: s.isPlaying ? 'Pause video' : 'Play video',
                child: GestureDetector(
                  onTap: () => s.isPlaying ? v.pause() : v.play(),
                  child: Stack(fit: StackFit.expand, children: [
                    VideoPlayer(v),
                    if (!s.isPlaying)
                      const Center(
                          child: Icon(Icons.play_circle_fill_rounded,
                              size: 62, color: Colors.white)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
      ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: v,
        builder: (_, s, __) => Row(children: [
          Text(_mmss(s.position.inSeconds),
              style: const TextStyle(fontSize: 14, color: _kGray)),
          Expanded(
            child: Slider(
                value: s.position.inMilliseconds
                    .clamp(0, s.duration.inMilliseconds)
                    .toDouble(),
                max: math.max(1, s.duration.inMilliseconds).toDouble(),
                activeColor: _kOrange,
                inactiveColor: const Color(0xFFEDEDEF),
                onChanged: (x) => v.seekTo(Duration(milliseconds: x.round()))),
          ),
          Semantics(
            button: true,
            label: 'Playback speed, ${_num1(s.playbackSpeed)} times',
            excludeSemantics: true,
            child: _caLink(s.playbackSpeed == 1 ? '1×' : '½×',
                () => v.setPlaybackSpeed(s.playbackSpeed == 1 ? .5 : 1),
                color: _kInk),
          ),
        ]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (did, _) {
          if (!did && !_busy) _leave();
        },
        child: _CaPage(
          onBack: _busy ? () {} : _leave,
          bottom: _done || !_filled
              ? null
              : _wkBottomBar(context, [
                  Row(children: [
                    Expanded(
                        child: _Btn(
                            'Ask for a new video',
                            _busy ||
                                    (_sum.text.trim().isEmpty && _notes.isEmpty)
                                ? null
                                : () async {
                                    if (await _save('rerecord') && mounted)
                                      Navigator.pop(this.context);
                                  },
                            kind: _BtnKind.outline,
                            height: 52,
                            radius: 26)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _Btn(
                            _busy ? 'Sending…' : 'Send feedback',
                            _busy ||
                                    (_sum.text.trim().isEmpty && _notes.isEmpty)
                                ? null
                                : () async {
                                    if (await _save('complete') && mounted)
                                      Navigator.pop(this.context);
                                  },
                            kind: _BtnKind.orange,
                            height: 52,
                            radius: 26)),
                  ]),
                ]),
          children: [
            _CaLoad(
              id: 'review:${widget.id}',
              what: 'this video',
              load: _load,
              builder: (c, d) {
                final s = _mm(d['submission']), ex = _mm(s['exercise']);
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                          header: true,
                          child:
                              Text(_st(s['exerciseName']), style: _serif(30))),
                      const SizedBox(height: 4),
                      Text(
                          [_st(s['clientName']), _ago(_ts(s['uploadedAt']))]
                              .join(' · '),
                          style: const TextStyle(fontSize: 16, color: _kGray)),
                      const SizedBox(height: 14),
                      _player(),
                      if (ex.isNotEmpty &&
                          (_ni(ex['sets']) > 0 ||
                              _st(ex['targetReps']).isNotEmpty))
                        _CaRow(
                            title: 'Planned',
                            value: [
                              if (_ni(ex['sets']) > 0)
                                _plural(_ni(ex['sets']), 'set'),
                              if (_st(ex['targetReps']).isNotEmpty)
                                '${_st(ex['targetReps'])} reps'
                            ].join(' × '),
                            valueColor: _kInk),
                      if (_st(s['clientNote']).isNotEmpty)
                        _CaRow(
                            title:
                                'Note from ${_firstName(_st(s['clientName']))}',
                            sub: _st(s['clientNote']),
                            subLines: 12),
                      if (_done) ...[
                        _sectionHead('Your feedback'),
                        for (final f in _ml(s['feedback']))
                          _CaRow(
                              title: _st(f['comment']),
                              sub: _nn(f['atSeconds']) == null
                                  ? ''
                                  : 'At ${_mmss(_nn(f['atSeconds'])!)}'),
                      ] else ...[
                        _sectionHead('Comments',
                            action: 'Add', onAction: _addNote),
                        if (_notes.isEmpty)
                          _caNone(
                              'Pause where you want to say something, then tap Add.'),
                        for (final (i, n) in _notes.indexed)
                          _CaRow(
                            title: _st(n['text']),
                            sub: _nn(n['atSeconds']) == null
                                ? ''
                                : 'At ${_mmss(_nn(n['atSeconds'])!)}',
                            onTap: _nn(n['atSeconds']) == null
                                ? null
                                : () => _v?.seekTo(Duration(
                                    milliseconds:
                                        (_nn(n['atSeconds'])! * 1000).round())),
                            chevron: false,
                            trailing: IconButton(
                                tooltip: 'Remove comment',
                                icon: const Icon(Icons.close_rounded,
                                    size: 20, color: _kInk),
                                onPressed: () => setState(() {
                                      _dirty = true;
                                      _notes = [..._notes]..removeAt(i);
                                    })),
                          ),
                        _CaField('Overall feedback', _sum,
                            lines: 3,
                            max: 2000,
                            hint: 'What went well, and what to work on',
                            onChanged: (_) => setState(() => _dirty = true)),
                        const SizedBox(height: 10),
                        const Text(
                            'Your client sees this only after you send it. Leaving keeps a draft.',
                            style: TextStyle(
                                fontSize: 14.5, height: 1.4, color: _kGray)),
                      ],
                    ]);
              },
            ),
          ],
        ),
      );
}

// ================= Coach app: workouts and programs =================

/// Automatic draft saving: the same rules as the web editor (src/lib/drafts/draft-saver.ts).
///  - waits for a pause, saves one at a time, always the newest content, based on the revision the last save returned
///  - a failed save is retried with growing pauses, and a copy stays on this phone until the server has it
///  - when another device saved first it stops and reports a conflict instead of overwriting
class _Saver extends ChangeNotifier {
  _Saver(
      {required this.rev,
      required this.save,
      required this.storageKey,
      this.debounce = const Duration(seconds: 1)});
  int rev;
  final Future<int?> Function(Map<String, dynamic> value, int baseRev,
      String saveId, String? prevSaveId) save;
  final String storageKey;
  final Duration debounce;
  String status = 'saved'; // saved, pending, saving, error, conflict
  Object? error;
  Map<String, dynamic>? _waiting;
  String? _unanswered;
  Future<void>? _running;
  Timer? _timer;
  int _failures = 0;
  bool _gone = false;

  static const _permanent = {
    'invalid-argument',
    'failed-precondition',
    'permission-denied',
    'unauthenticated',
    'not-found'
  };

  void change(Map<String, dynamic> v) {
    _waiting = _mm(jsonDecode(jsonEncode(v)));
    _backup(_waiting!);
    if (status == 'conflict') return;
    _failures = 0;
    if (_running == null) _set('pending');
    _schedule(debounce);
  }

  Future<bool> flush() async {
    _timer?.cancel();
    while (status != 'conflict' && (_running != null || _waiting != null)) {
      final before = _failures;
      await (_running ?? _run());
      if (_failures > before) return false;
    }
    return status == 'saved';
  }

  Future<bool> overwrite(int serverRev, Map<String, dynamic> v) {
    rev = serverRev;
    _unanswered = null;
    _set('pending');
    change(v);
    return flush();
  }

  /// Work from an earlier visit that the server never confirmed.
  static Future<Map<String, dynamic>?> readBackup(String key) async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(key);
      final b = raw == null ? null : _mm(jsonDecode(raw));
      return b != null && b['rev'] is num && b['value'] is Map ? b : null;
    } catch (_) {
      return null;
    }
  }

  void resumeFrom(Map<String, dynamic> backup) {
    _unanswered = backup['prevSaveId'] as String?;
    change(_mm(backup['value']));
  }

  Future<void> clearBackup() async {
    try {
      await (await SharedPreferences.getInstance()).remove(storageKey);
    } catch (_) {}
  }

  Future<void> _backup(Map<String, dynamic> v) async {
    final text =
        jsonEncode({'rev': rev, 'prevSaveId': _unanswered, 'value': v});
    try {
      await (await SharedPreferences.getInstance()).setString(storageKey, text);
    } catch (_) {}
  }

  void _schedule(Duration d) {
    _timer?.cancel();
    _timer = Timer(d, () => _running ?? _run());
  }

  void _set(String s, [Object? e]) {
    status = s;
    error = e;
    if (!_gone) notifyListeners();
  }

  Future<void> _run() {
    final next = _waiting;
    if (next == null || status == 'conflict') return Future.value();
    _waiting = null;
    final saveId =
        '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${math.Random().nextInt(1 << 31).toRadixString(36)}';
    final prev = _unanswered;
    _unanswered = saveId;
    _set('saving');
    return _running = save(next, rev, saveId, prev).then<void>((r) {
      rev = r ?? rev;
      _unanswered = null;
      _failures = 0;
      _running = null;
      if (_waiting != null) {
        _backup(_waiting!);
        _set('pending');
        _schedule(Duration.zero);
      } else {
        clearBackup();
        _set('saved');
      }
    }, onError: (Object e) {
      _failures += 1;
      _waiting ??= next; // newer changes win over the ones that failed to save
      _backup(_waiting!);
      _running = null;
      if (_caCode(e) == 'aborted') return _set('conflict', e);
      _set('error', e);
      if (!_permanent.contains(_caCode(e)))
        _schedule(Duration(
            milliseconds:
                math.min(60000, 3000 * math.pow(2, _failures - 1).toInt())));
    });
  }

  @override
  void dispose() {
    _gone = true;
    _timer?.cancel();
    super.dispose();
  }
}

// ---------------- Exercises (shared by one-off workouts and programs) ----------------

Map<String, dynamic> _exFromCatalog(_CatEx e) => {
      'exerciseId': null,
      'catalogId': e.id,
      'muscleGroups': [...e.primary, ...e.secondary],
      'name': e.name,
      'sets': 3,
      'targetReps': '10',
      'restSeconds': 90,
      'targetWeight': null,
      'weightUnit': _kUnit,
      'instructions': e.instructions.join(' '),
      'coachNotes': '',
      'videoUrl': '',
      'thumbnailUrl': e.image,
    };
Map<String, dynamic> _exFromMine(Map<String, dynamic> e) => {
      'exerciseId': e['id'],
      'catalogId': e['catalogId'],
      'muscleGroups': e['muscleGroups'] ?? const [],
      'name': e['name'],
      'sets': 3,
      'targetReps': '10',
      'restSeconds': 90,
      'targetWeight': null,
      'weightUnit': _kUnit,
      'instructions': e['instructions'] ?? '',
      'coachNotes': '',
      'videoUrl': e['videoUrl'] ?? '',
      'thumbnailUrl': e['thumbnailUrl'] ?? '',
    };

/// The weight unit the coach used last, for new exercises.
String _kUnit = 'lb';

String _exLine(Map<String, dynamic> e) {
  final w = _nn(e['targetWeight']);
  return [
    '${_ni(e['sets']) == 0 ? '—' : _ni(e['sets'])} × ${_st(e['targetReps']).isEmpty ? '—' : _st(e['targetReps'])}',
    if (w != null && w > 0) '${_num1(w)} ${_st(e['weightUnit'])}',
    if (_nn(e['restSeconds']) != null) 'Rest ${_durS(_ni(e['restSeconds']))}',
  ].join(' · ');
}

/// The exercises of one workout: add, reorder by dragging, tap to edit. Changes the list in place.
class _ExercisesEditor extends StatefulWidget {
  const _ExercisesEditor({required this.items, required this.onChanged});
  final List<Map<String, dynamic>> items;
  final VoidCallback onChanged;
  @override
  State<_ExercisesEditor> createState() => _ExercisesEditorState();
}

class _ExercisesEditorState extends State<_ExercisesEditor> {
  final Map<Map<String, dynamic>, Key> _keys = Map.identity();
  void _did(VoidCallback f) {
    setState(f);
    widget.onChanged();
  }

  Future<void> _add() async {
    final k = await _caMenu(context, 'Add exercises', [
      ('lib', Icons.search_rounded, 'Exercise library'),
      ('mine', Icons.bookmark_border_rounded, 'Your exercises'),
      ('new', Icons.add_rounded, 'Create an exercise'),
    ]);
    if (k == null || !mounted) return;
    var add = <Map<String, dynamic>>[];
    if (k == 'lib') {
      final l = await _push<List<_CatEx>>(
          context,
          ColoredBox(
              color: Colors.white,
              child: SafeArea(
                  bottom: false,
                  child: _ExerciseLibrary(
                      existing: {
                    for (final e in widget.items) _st(e['catalogId'])
                  }..remove('')))));
      add = [for (final e in l ?? const <_CatEx>[]) _exFromCatalog(e)];
    } else if (k == 'mine') {
      final e =
          await _push<Map<String, dynamic>>(context, const _MyExercisesPage());
      if (e != null) add = [_exFromMine(e)];
    } else {
      final e = await _showEnvSheet<Map<String, dynamic>>(
          context, (c) => const _NewExercise());
      if (e != null) add = [_exFromMine(e)];
    }
    if (add.isNotEmpty && mounted) _did(() => widget.items.addAll(add));
  }

  Future<void> _edit(Map<String, dynamic> e) async {
    final r = await _showEnvSheet<Object>(context, (c) => _ExerciseForm(ex: e));
    if (r == null || !mounted) return;
    _did(() {
      final i = widget.items.indexWhere((x) => identical(x, e));
      if (i < 0) return;
      if (r == 'remove') {
        widget.items.removeAt(i);
      } else if (r == 'copy') {
        widget.items.insert(i + 1, {...e});
      } else {
        e.addAll(_mm(r));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.items;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _sectionHead('Exercises${l.isEmpty ? '' : ' (${l.length})'}',
          action: 'Add', onAction: _add),
      if (l.isEmpty)
        _CaEmpty(
            icon: Icons.fitness_center_outlined,
            title: 'No exercises yet',
            body: 'Choose from the library or use your own.',
            action: 'Add exercises',
            onAction: _add),
      ReorderableListView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        proxyDecorator: (w, _, __) =>
            Material(color: Colors.white, elevation: 3, child: w),
        onReorder: (a, b) =>
            _did(() => l.insert(b > a ? b - 1 : b, l.removeAt(a))),
        children: [
          for (final (i, e) in l.indexed)
            _CaRow(
              key: _keys.putIfAbsent(e, UniqueKey.new),
              leading: _thumb(_st(e['thumbnailUrl']), 54, 54),
              title:
                  _st(e['name']).isEmpty ? 'Unnamed exercise' : _st(e['name']),
              sub: _exLine(e),
              onTap: () => _edit(e),
              chevron: false,
              trailing: ReorderableDragStartListener(
                index: i,
                child: Semantics(
                    label: 'Drag to reorder',
                    child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.drag_handle_rounded,
                            size: 24, color: _kGray))),
              ),
            ),
        ],
      ),
    ]);
  }
}

class _ExerciseForm extends StatefulWidget {
  const _ExerciseForm({required this.ex});
  final Map<String, dynamic> ex;
  @override
  State<_ExerciseForm> createState() => _ExerciseFormState();
}

class _ExerciseFormState extends State<_ExerciseForm> {
  late final e = widget.ex;
  late final _sets = TextEditingController(
      text: _ni(e['sets']) == 0 ? '' : '${_ni(e['sets'])}');
  late final _reps = TextEditingController(text: _st(e['targetReps']));
  late final _w = TextEditingController(
      text:
          _nn(e['targetWeight']) == null ? '' : _num1(_nn(e['targetWeight'])!));
  late final _rest = TextEditingController(
      text: _nn(e['restSeconds']) == null ? '' : '${_ni(e['restSeconds'])}');
  late final _note = TextEditingController(text: _st(e['coachNotes']));
  late final _how = TextEditingController(text: _st(e['instructions']));
  late String _unit = _st(e['weightUnit']) == 'kg' ? 'kg' : 'lb';
  String? _err;

  @override
  void dispose() {
    for (final c in [_sets, _reps, _w, _rest, _note, _how]) {
      c.dispose();
    }
    super.dispose();
  }

  void _ok() {
    final s = int.tryParse(_sets.text.trim()),
        r = int.tryParse(_rest.text.trim().isEmpty ? '0' : _rest.text.trim()),
        w = _parseNum(_w);
    if (s == null || s < 1 || s > 20)
      return setState(() => _err = 'Enter 1 to 20 sets.');
    if (_reps.text.trim().isEmpty)
      return setState(() => _err = 'Enter the reps, for example 10 or 8-12.');
    if (r == null || r > 900)
      return setState(() => _err = 'Rest can be up to 900 seconds.');
    if (_w.text.trim().isNotEmpty && (w == null || w > 2000))
      return setState(() => _err = 'Check the weight.');
    _kUnit = _unit;
    Navigator.pop<Object>(context, {
      'sets': s,
      'targetReps': _reps.text.trim(),
      'restSeconds': r,
      'targetWeight': w == null || w == 0 ? null : w,
      'weightUnit': _unit,
      'coachNotes': _note.text.trim(),
      'instructions': _how.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    void ch() => setState(() => _err = null);
    return SingleChildScrollView(
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(context, _st(e['name'])),
            _fieldRow(null, 'Sets', _numField(_sets, '', 'Sets', ch)),
            _fieldRow(
                null,
                'Reps',
                SizedBox(
                  width: 128,
                  height: 46,
                  child: TextField(
                    controller: _reps,
                    textAlign: TextAlign.right,
                    onChanged: (_) => ch(),
                    inputFormatters: [LengthLimitingTextInputFormatter(20)],
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: _kInk),
                    decoration: InputDecoration(
                        hintText: '8-12',
                        hintStyle: const TextStyle(color: Color(0xFFB8B8BF)),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFE2E2E6))),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: _kOrange))),
                  ),
                )),
            _fieldRow(null, 'Weight', _numField(_w, _unit, 'Weight', ch)),
            Align(
                alignment: Alignment.centerRight,
                child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: _UnitToggle(
                        options: const ['lb', 'kg'],
                        value: _unit,
                        onChanged: (u) => setState(() => _unit = u)))),
            _fieldRow(null, 'Rest', _numField(_rest, 'sec', 'Rest', ch)),
            _CaField('Your notes', _note,
                lines: 2,
                max: 500,
                hint: 'Cues your client sees during the workout',
                onChanged: (_) => ch()),
            _CaField('Instructions', _how,
                lines: 3, max: 2000, onChanged: (_) => ch()),
            if (_err != null)
              Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_err!,
                      style: const TextStyle(fontSize: 15.5, color: _kRed))),
            const SizedBox(height: 18),
            _Btn('Done', _ok, kind: _BtnKind.orange, height: 54, radius: 27),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              _caLink('Duplicate', () => Navigator.pop<Object>(context, 'copy'),
                  color: _kInk),
              _caLink('Remove', () => Navigator.pop<Object>(context, 'remove'),
                  color: _kRed),
            ]),
          ]),
    );
  }
}

class _MyExercisesPage extends StatefulWidget {
  const _MyExercisesPage();
  @override
  State<_MyExercisesPage> createState() => _MyExercisesPageState();
}

class _MyExercisesPageState extends State<_MyExercisesPage> {
  final _q = TextEditingController();
  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _CaPage(
        title: 'Your exercises',
        refresh: const ['exercises'],
        children: [
          const SizedBox(height: 14),
          _caSearch(_q, 'Search your exercises', () => setState(() {})),
          _CaLoad(
            id: 'exercises',
            what: 'your exercises',
            load: () => _progs('listExercises'),
            builder: (c, d) {
              final all = _ml(d['exercises']), q = _q.text.trim().toLowerCase();
              if (all.isEmpty) {
                return const _CaEmpty(
                    icon: Icons.bookmark_border_rounded,
                    title: 'None yet',
                    body:
                        'Exercises you create here or on the website are kept in this list.');
              }
              final l = all
                  .where((e) => _st(e['name']).toLowerCase().contains(q))
                  .toList();
              return Column(children: [
                if (l.isEmpty)
                  _caNone('No exercise matches “${_q.text.trim()}”.'),
                for (final e in l)
                  _CaRow(
                      leading: _thumb(_st(e['thumbnailUrl']), 54, 54),
                      title: _st(e['name']),
                      sub: [
                        _cap(_st(e['category'])),
                        if (e['muscleGroups'] is List)
                          (e['muscleGroups'] as List)
                              .take(2)
                              .map((m) => _muscle('$m'))
                              .join(', ')
                      ].where((t) => t.isNotEmpty).join(' · '),
                      onTap: () => Navigator.pop(context, e)),
              ]);
            },
          ),
        ],
      );
}

/// A coach's own exercise. The server links it to the built-in one with the same name unless the coach says it's different,
/// the same rule as on the web.
class _NewExercise extends StatefulWidget {
  const _NewExercise();
  @override
  State<_NewExercise> createState() => _NewExerciseState();
}

class _NewExerciseState extends State<_NewExercise> {
  final _name = TextEditingController(), _how = TextEditingController();
  List<_CatEx> _cat = const [];
  bool _separate = false, _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    _Catalog.load().then((l) {
      if (mounted) setState(() => _cat = l);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _name.dispose();
    _how.dispose();
    super.dispose();
  }

  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  _CatEx? get _same {
    final n = _norm(_name.text);
    if (n.isEmpty) return null;
    for (final e in _cat) {
      if (_norm(e.name) == n) return e;
    }
    return null;
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    final x = <String, dynamic>{
      'name': _name.text.trim(),
      'instructions': _how.text.trim(),
      'category': '',
      'equipment': '',
      'muscleGroups': const [],
      'videoUrl': '',
      'thumbnailUrl': '',
      'catalogId': _separate ? '' : _same?.id,
    };
    try {
      final r = await _progs('saveExercise', {'exercise': x});
      _CaLoadState.memory.remove('exercises');
      final linked = _st(r['catalogId']),
          m = linked.isEmpty
              ? null
              : _cat.where((e) => e.id == linked).firstOrNull;
      if (mounted) {
        Navigator.pop(context, {
          ...x,
          'id': r['id'],
          'catalogId': linked.isEmpty ? null : linked,
          if (m != null) ...{
            'thumbnailUrl': m.image,
            'muscleGroups': [...m.primary, ...m.secondary],
            if (_how.text.trim().isEmpty)
              'instructions': m.instructions.join(' ')
          },
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _err = _caErr(e, 'The exercise wasn’t saved. Try again.');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = _same;
    return SingleChildScrollView(
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(context, 'New exercise'),
            _CaField('Name', _name,
                max: 100,
                caps: TextCapitalization.words,
                error: _err,
                onChanged: (_) => setState(() => _err = null)),
            if (m != null) ...[
              const SizedBox(height: 8),
              _CaRow(
                  leading: _thumb(m.image, 54, 54),
                  title: _separate
                      ? 'Kept as your own exercise'
                      : 'Same as “${m.name}” in the library',
                  sub: _separate
                      ? 'It won’t use the library’s picture or steps.'
                      : 'Its picture and steps will be used.',
                  trailing: _caLink(_separate ? 'Link it' : 'It’s different',
                      () => setState(() => _separate = !_separate))),
            ],
            _CaField('Instructions (optional)', _how, lines: 3, max: 2000),
            const SizedBox(height: 18),
            _Btn(_busy ? 'Saving…' : 'Save and add',
                _busy || _name.text.trim().length < 2 ? null : _save,
                kind: _BtnKind.orange, height: 54, radius: 27),
          ]),
    );
  }
}

// ---------------- One workout for one client ----------------

/// Plans a workout on a day, or edits this client's copy of one. The program it came from never changes.
/// A new workout is kept on this phone while it's being written, so closing the app doesn't lose it.
class _WorkoutEditorPage extends StatefulWidget {
  const _WorkoutEditorPage(
      {required this.clientId,
      required this.clientName,
      required this.date,
      this.planId});
  final String clientId, clientName;
  final DateTime date;
  final String? planId;
  @override
  State<_WorkoutEditorPage> createState() => _WorkoutEditorPageState();
}

class _WorkoutEditorPageState extends State<_WorkoutEditorPage> {
  final _name = TextEditingController(),
      _min = TextEditingController(),
      _notes = TextEditingController();
  final List<Map<String, dynamic>> _ex = [];
  late DateTime _date = widget.date;
  bool _ready = false,
      _busy = false,
      _dirty = false,
      _restored = false,
      _program = false;
  Object? _err;
  Timer? _deb;
  String get _key => 'coach_workout_${_me.uid}_${widget.clientId}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _err = null);
    try {
      if (widget.planId != null) {
        _fill(await _dash(
            'getPlan', {'clientId': widget.clientId, 'planId': widget.planId}));
      } else {
        final raw = (await SharedPreferences.getInstance()).getString(_key);
        final d =
            raw == null ? const <String, dynamic>{} : _mm(jsonDecode(raw));
        if (_ml(d['exercises']).isNotEmpty || _st(d['name']).isNotEmpty) {
          _fill(d);
          _restored = _dirty = true;
        }
      }
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _err = e);
    }
  }

  void _fill(Map<String, dynamic> p) {
    _name.text = _st(p['name']);
    _min.text = _ni(p['durationMin']) == 0 ? '' : '${_ni(p['durationMin'])}';
    _notes.text = _st(p['notes']);
    _program = p['fromProgram'] == true;
    _ex
      ..clear()
      ..addAll(_ml(p['exercises']));
  }

  @override
  void dispose() {
    if (_deb?.isActive ?? false) {
      _deb!.cancel();
      _keep();
    }
    for (final c in [_name, _min, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> get _workout => {
        'name': _name.text.trim(),
        'durationMin': int.tryParse(_min.text.trim()),
        'notes': _notes.text.trim(),
        'exercises': _ex
      };

  void _ch([String? _]) {
    setState(() => _dirty = true);
    if (widget.planId != null) return;
    _deb?.cancel();
    _deb = Timer(const Duration(milliseconds: 500), _keep);
  }

  Future<void> _keep() async {
    final text = jsonEncode(_workout);
    try {
      await (await SharedPreferences.getInstance()).setString(_key, text);
    } catch (_) {}
  }

  Future<void> _forget() async {
    _deb?.cancel();
    try {
      await (await SharedPreferences.getInstance()).remove(_key);
    } catch (_) {}
  }

  Future<void> _save({bool replace = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _dash('savePlan', {
        'clientId': widget.clientId,
        if (widget.planId != null)
          'planId': widget.planId
        else
          'date': _ymd(_date),
        if (replace) 'replace': true,
        'workout': _workout,
      });
      if (widget.planId == null) await _forget();
      _caRefresh(['client:${widget.clientId}', 'overview']);
      if (!mounted) return;
      _dirty = false;
      _envBanner(context, 'success',
          widget.planId == null ? 'Workout assigned' : 'Workout updated',
          message: '${_firstName(widget.clientName)} gets a notification.');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      if (_caCode(e) == 'already-exists' && !replace) {
        if (await _caConfirm(
            context,
            'Replace that day’s workout?',
            '${_dayName(_date)} already has a workout. It will be removed and this one put in its place.',
            'Replace workout')) {
          return _save(replace: true);
        }
        return;
      }
      _envBanner(context, 'error', 'The workout wasn’t saved',
          message: _caErr(e));
    }
  }

  Future<void> _delete() async {
    if (!await _caConfirm(
            context,
            'Remove this workout?',
            'It disappears from ${_firstName(widget.clientName)}’s schedule. This can’t be undone.',
            'Remove workout',
            danger: true) ||
        !mounted) return;
    final r = await _caDo(
        context,
        () => _dash('deletePlan',
            {'clientId': widget.clientId, 'planId': widget.planId}),
        ok: 'Workout removed',
        fail: 'That wasn’t removed');
    if (r == null || !mounted) return;
    _dirty = false;
    _caRefresh(['client:${widget.clientId}', 'overview']);
    Navigator.pop(context);
  }

  Future<void> _back() async {
    // New workouts stay on this phone; only edits to an existing one can be lost.
    if (widget.planId != null &&
        _dirty &&
        !await _caConfirm(context, 'Leave without saving?',
            'Your changes to this workout will be lost.', 'Leave',
            danger: true)) return;
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.planId != null;
    final ok = !_busy && _name.text.trim().isNotEmpty && _ex.isNotEmpty;
    return PopScope(
      canPop: !(edit && _dirty),
      onPopInvokedWithResult: (did, _) {
        if (!did) _back();
      },
      child: _CaPage(
        title: edit ? 'Edit workout' : 'Assign a workout',
        sub: 'For ${widget.clientName}',
        onBack: _back,
        trailing: edit && _ready
            ? _caIconBtn(Icons.delete_outline_rounded, 'Remove workout',
                _busy ? null : _delete)
            : null,
        bottom: !_ready
            ? null
            : _wkBottomBar(context, [
                if (!edit && _dirty)
                  const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text('Kept on this phone until you assign it.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14, color: _kGray))),
                _Btn(
                    _busy
                        ? 'Saving…'
                        : (edit
                            ? 'Save changes'
                            : 'Assign for ${_dayName(_date)}'),
                    ok && (!edit || _dirty) ? _save : null,
                    kind: _BtnKind.orange,
                    height: 54,
                    radius: 27),
              ]),
        children: [
          if (_err != null)
            _CaError(
                offline: _caOffline(_err!),
                message: _caErr(_err!, 'We couldn’t load this workout.'),
                onRetry: _load)
          else if (!_ready)
            const _CaSkeleton()
          else ...[
            if (_restored)
              Row(children: [
                const Expanded(
                    child: Text('Picked up where you left off.',
                        style: TextStyle(fontSize: 15, color: _kGray))),
                _caLink('Start over', () async {
                  await _forget();
                  if (mounted) {
                    setState(() {
                      _fill(const {});
                      _restored = _dirty = false;
                    });
                  }
                }),
              ]),
            if (_program)
              _caNone(
                  'This workout comes from a program. Changes here are only for ${_firstName(widget.clientName)}.'),
            _CaField('Workout name', _name,
                max: 80,
                hint: 'Upper body',
                caps: TextCapitalization.words,
                onChanged: _ch),
            const SizedBox(height: 10),
            if (!edit)
              _CaRow(
                  leading: const Icon(Icons.calendar_today_outlined,
                      size: 24, color: _kInk),
                  title: 'Date',
                  value: _dayName(_date),
                  onTap: () async {
                    final d = await _caPickDay(context, _date, min: _d0());
                    if (d != null && mounted) setState(() => _date = d);
                  }),
            _fieldRow(Icons.schedule_rounded, 'Length',
                _numField(_min, 'min', 'Length in minutes', _ch)),
            _ExercisesEditor(items: _ex, onChanged: _ch),
            _CaField('Notes for the workout (optional)', _notes,
                lines: 2, max: 2000, onChanged: _ch),
          ],
        ],
      ),
    );
  }
}

// ---------------- Programs (templates) ----------------

const _kTypeLabel = {
  'training': 'Training',
  'nutrition': 'Nutrition',
  'combined': 'Training and nutrition'
};

String _programLine(Map<String, dynamic> p) => [
      _kTypeLabel[_st(p['type'])] ?? '',
      if (_ni(p['durationWeeks']) > 0) _plural(_ni(p['durationWeeks']), 'week'),
      if (_ni(p['assignedCount']) > 0)
        _plural(_ni(p['assignedCount']), 'client'),
    ].where((t) => t.isNotEmpty).join(' · ');

String _programStatus(Map<String, dynamic> p) => p['status'] == 'archived'
    ? 'Archived'
    : _ni(p['version']) == 0
        ? 'Draft'
        : (p['hasUnpublishedChanges'] == true
            ? 'Unpublished changes'
            : 'Published');

Future<void> _newProgram(BuildContext context, {int kind = 0}) async {
  final id = await _showEnvSheet<String>(context,
      (c) => _NewProgramForm(type: kind == 1 ? 'nutrition' : 'training'));
  if (id != null && context.mounted) await _push(context, _ProgramPage(id: id));
}

class _NewProgramForm extends StatefulWidget {
  const _NewProgramForm({required this.type});
  final String type;
  @override
  State<_NewProgramForm> createState() => _NewProgramFormState();
}

class _NewProgramFormState extends State<_NewProgramForm> {
  final _name = TextEditingController();
  late String _type = widget.type;
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final r =
          await _progs('create', {'type': _type, 'name': _name.text.trim()});
      _caRefresh(const ['programs']);
      if (mounted) Navigator.pop(context, _st(r['id']));
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _err = _caErr(e, 'That wasn’t created. Try again.');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHead(context, 'New template',
                  'Build it once, then assign it to any client.'),
              _CaField('Name', _name,
                  max: 100,
                  hint: '8-week strength',
                  caps: TextCapitalization.words,
                  error: _err,
                  onChanged: (_) => setState(() => _err = null)),
              const SizedBox(height: 8),
              for (final t in _kTypeLabel.entries)
                _caChoice(t.value, _type == t.key,
                    () => setState(() => _type = t.key)),
              const SizedBox(height: 18),
              _Btn(_busy ? 'Creating…' : 'Create template',
                  _busy || _name.text.trim().length < 2 ? null : _go,
                  kind: _BtnKind.orange, height: 54, radius: 27),
            ]),
      );
}

class _ProgramsPage extends StatefulWidget {
  const _ProgramsPage(
      {required this.kind, this.assignTo = const {}, this.picking = false});

  /// 0 = templates with workouts, 1 = templates with nutrition.
  final int kind;
  final Set<String> assignTo;
  final bool picking;
  @override
  State<_ProgramsPage> createState() => _ProgramsPageState();
}

class _ProgramsPageState extends State<_ProgramsPage> {
  final _q = TextEditingController();
  int _t = 0;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _more(BuildContext c, Map<String, dynamic> p) async {
    final gone = p['status'] == 'archived', id = p['id'];
    final k = await _caMenu(c, _st(p['name']), [
      ('copy', Icons.copy_rounded, 'Duplicate'),
      gone
          ? ('restore', Icons.unarchive_outlined, 'Restore')
          : ('archive', Icons.archive_outlined, 'Archive'),
    ]);
    if (k == null || !c.mounted) return;
    if (k == 'archive' &&
        !await _caConfirm(
            c,
            'Archive this template?',
            'It can’t be assigned while archived. Clients who already have it keep it, and you can restore it any time.',
            'Archive')) {
      return;
    }
    if (!c.mounted) return;
    await _caDo(
        c,
        () => k == 'copy'
            ? _progs('duplicate', {'id': id})
            : _progs('archive', {'id': id, 'restore': k == 'restore'}),
        ok: switch (k) {
          'copy' => 'Template duplicated',
          'restore' => 'Template restored',
          _ => 'Template archived'
        });
    await _caRefresh(const ['programs']);
  }

  @override
  Widget build(BuildContext context) {
    final food = widget.kind == 1;
    return _CaPage(
      title: widget.picking
          ? (food ? 'Choose a nutrition plan' : 'Choose a program')
          : (food ? 'Nutrition templates' : 'Workout templates'),
      refresh: const ['programs'],
      bottom: _wkBottomBar(context, [
        _Btn('New template', () => _newProgram(context, kind: widget.kind),
            kind: _BtnKind.orange, height: 54, radius: 27)
      ]),
      children: [
        const SizedBox(height: 14),
        _caSearch(_q, 'Search templates', () => setState(() {})),
        if (!widget.picking) ...[
          const SizedBox(height: 4),
          _nutTabs(
              const ['Active', 'Archived'], _t, (i) => setState(() => _t = i))
        ],
        _CaLoad(
          id: 'programs',
          what: 'your templates',
          load: () => _progs('list', {'includeArchived': true}),
          builder: (c, d) {
            final q = _q.text.trim().toLowerCase();
            final mine = _ml(d['programs'])
                .where((p) =>
                    p['type'] == 'combined' ||
                    (p['type'] == 'nutrition') == food)
                .toList();
            final l = mine
                .where((p) =>
                    (p['status'] == 'archived') == (_t == 1) &&
                    _st(p['name']).toLowerCase().contains(q))
                .toList();
            if (l.isEmpty) {
              return _CaEmpty(
                  icon: food
                      ? Icons.restaurant_outlined
                      : Icons.event_note_outlined,
                  title: q.isNotEmpty
                      ? 'No matches'
                      : (_t == 1 ? 'Nothing archived' : 'No templates yet'),
                  body: q.isNotEmpty
                      ? 'No template matches “${_q.text.trim()}”.'
                      : (_t == 1
                          ? 'Archived templates are kept here.'
                          : 'Templates you make here or on the website show up in both places.'));
            }
            return Column(children: [
              for (final p in l)
                _CaRow(
                  key: ValueKey(p['id']),
                  title: _st(p['name']).isEmpty ? 'Untitled' : _st(p['name']),
                  sub: '${_programLine(p)}\n${_programStatus(p)}',
                  chevron: widget.picking,
                  trailing: widget.picking
                      ? null
                      : _caIconBtn(Icons.more_vert_rounded,
                          'More for ${_st(p['name'])}', () => _more(c, p)),
                  onTap: () => widget.picking && _ni(p['version']) > 0
                      ? _push(context,
                          _AssignPage(program: p, start: widget.assignTo))
                      : _push(
                          context,
                          _ProgramPage(
                              id: _st(p['id']), assignTo: widget.assignTo)),
                ),
            ]);
          },
        ),
      ],
    );
  }
}

class _ProgramPage extends StatefulWidget {
  const _ProgramPage({required this.id, this.assignTo = const {}});
  final String id;
  final Set<String> assignTo;
  @override
  State<_ProgramPage> createState() => _ProgramPageState();
}

class _ProgramPageState extends State<_ProgramPage>
    with WidgetsBindingObserver {
  Map<String, dynamic>? _p; // type, status, version, hasUnpublishedChanges
  Map<String, dynamic> _c = {}; // content being edited
  Map<String, dynamic>?
      _older; // unsaved work found on this phone, from before someone saved elsewhere
  _Saver? _s;
  Object? _err;
  bool _busy = false;
  List<String> _problems = [];
  final _t = {
    for (final k in const [
      'name',
      'description',
      'goal',
      'weeks',
      'progression',
      'calories',
      'protein',
      'carbs',
      'fat',
      'water',
      'guidance',
      'diet'
    ])
      k: TextEditingController()
  };
  static const _fields = [
    'name',
    'description',
    'goal',
    'difficulty',
    'durationWeeks',
    'training',
    'nutrition'
  ];
  String get _key => 'coach_draft_${_me.uid}_${widget.id}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  Future<void> _load() async {
    setState(() => _err = null);
    try {
      final p = _mm((await _progs('get', {'id': widget.id}))['program']);
      final left =
          p['status'] == 'archived' ? null : await _Saver.readBackup(_key);
      if (!mounted) return;
      final s = _Saver(
          rev: _ni(p['rev']),
          storageKey: _key,
          save: (v, rev, id, prev) async => _nn((await _progs('save', {
                'id': widget.id,
                'content': v,
                'baseRev': rev,
                'saveId': id,
                'prevSaveId': prev
              }))['rev'])
                  ?.round());
      _s?.dispose();
      s.addListener(() {
        if (mounted) setState(() {});
      });
      final current = left != null && _ni(left['rev']) == _ni(p['rev']);
      setState(() {
        _p = p;
        _s = s;
        _older = left != null && !current ? _mm(left['value']) : null;
        _fill(
            current ? _mm(left['value']) : {for (final k in _fields) k: p[k]});
      });
      if (current) s.resumeFrom(left);
    } catch (e) {
      if (mounted) setState(() => _err = e);
    }
  }

  void _fill(Map<String, dynamic> c) {
    _c = _mm(jsonDecode(jsonEncode(c)));
    String n(dynamic v) => _nn(v) == null ? '' : '${_ni(v)}';
    final tr = _mm(_c['training']),
        nu = _mm(_c['nutrition']),
        g = _mm(nu['targets']);
    final v = {
      'name': _st(_c['name']),
      'description': _st(_c['description']),
      'goal': _st(_c['goal']),
      'weeks': n(_c['durationWeeks']),
      'progression': _st(tr['progressionNote']),
      'calories': n(g['calories']),
      'protein': n(g['protein']),
      'carbs': n(g['carbs']),
      'fat': n(g['fat']),
      'water': n(g['waterMl']),
      'guidance': _st(nu['guidance']),
      'diet': _st(nu['dietaryNotes']),
    };
    v.forEach((k, x) => _t[k]!.text = x);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s != AppLifecycleState.resumed) _s?.flush();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final s = _s;
    if (s != null)
      s.flush().whenComplete(s.dispose); // finish what was typed last
    for (final c in _t.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Copies the fields into the draft and hands it to the saver. Parts this screen doesn't show are kept as they are.
  void _ch([String? _]) {
    int? n(String k) =>
        int.tryParse(_t[k]!.text.trim().replaceAll(RegExp(r'[.,].*'), ''));
    _c['name'] = _t['name']!.text;
    _c['description'] = _t['description']!.text;
    _c['goal'] = _t['goal']!.text;
    _c['durationWeeks'] = n('weeks');
    if (_c['training'] is Map)
      (_c['training'] as Map)['progressionNote'] = _t['progression']!.text;
    if (_c['nutrition'] is Map) {
      final nu = _c['nutrition'] as Map;
      nu['guidance'] = _t['guidance']!.text;
      nu['dietaryNotes'] = _t['diet']!.text;
      nu['targets'] = {
        ..._mm(nu['targets']),
        'calories': n('calories'),
        'protein': n('protein'),
        'carbs': n('carbs'),
        'fat': n('fat'),
        'waterMl': n('water')
      };
    }
    _p!['hasUnpublishedChanges'] = true;
    _problems = [];
    _s!.change(_c);
    setState(() {});
  }

  Future<void> _keepMine(Map<String, dynamic> v) async {
    final r = await _caDo(context, () => _progs('get', {'id': widget.id}),
        fail: 'We couldn’t save your version');
    if (r == null || !mounted) return;
    setState(() {
      _fill(v);
      _older = null;
    });
    await _s!.overwrite(_ni(_mm(r['program'])['rev']), _c);
  }

  Future<void> _useLatest() async {
    await _s?.clearBackup();
    await _load();
  }

  Future<void> _publish() async {
    setState(() {
      _busy = true;
      _problems = [];
    });
    try {
      if (!await _s!.flush()) {
        if (mounted && _s!.status != 'conflict')
          _envBanner(context, 'error', 'Not published',
              message:
                  'Your latest changes aren’t saved yet. ${_caErr(_s!.error ?? '')}');
        return;
      }
      final r = await _progs('publish', {'id': widget.id, 'baseRev': _s!.rev});
      if (!mounted) return;
      setState(() {
        _p!['version'] = r['version'];
        _p!['status'] = 'published';
        _p!['hasUnpublishedChanges'] = false;
      });
      _caRefresh(const ['programs']);
      _envBanner(context, 'success', 'Published',
          message: 'You can now assign it to clients.');
    } catch (e) {
      if (!mounted) return;
      final l = e is FirebaseFunctionsException && e.details is Map
          ? (e.details as Map)['problems']
          : null;
      if (l is List && l.isNotEmpty) {
        setState(() => _problems = [for (final x in l) '$x']);
      } else if (_caCode(e) == 'aborted') {
        _s!._set('conflict', e);
      } else {
        _envBanner(context, 'error', 'Not published', message: _caErr(e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _menu() async {
    final gone = _p!['status'] == 'archived';
    final k = await _caMenu(
        context, _st(_c['name']).isEmpty ? 'Template' : _st(_c['name']), [
      ('copy', Icons.copy_rounded, 'Duplicate'),
      gone
          ? ('restore', Icons.unarchive_outlined, 'Restore')
          : ('archive', Icons.archive_outlined, 'Archive'),
    ]);
    if (k == null || !mounted) return;
    if (!gone && !await _s!.flush()) {
      if (mounted)
        _envBanner(context, 'error', 'Your latest changes aren’t saved yet',
            message: 'Try again in a moment.');
      return;
    }
    if (!mounted) return;
    final r = await _caDo(
        context,
        () => k == 'copy'
            ? _progs('duplicate', {'id': widget.id})
            : _progs('archive', {'id': widget.id, 'restore': k == 'restore'}),
        ok: switch (k) {
          'copy' => 'Template duplicated',
          'restore' => 'Template restored',
          _ => 'Template archived'
        });
    _caRefresh(const ['programs']);
    if (r == null || !mounted) return;
    if (k == 'copy') {
      Navigator.of(context)
          .pushReplacement(_caRoute<void>(_ProgramPage(id: _st(r['id']))));
    } else {
      await _load();
    }
  }

  Widget _status() {
    final s = _s?.status ?? 'saved';
    final (t, c) = switch (s) {
      'saved' => ('All changes saved.', _kGray),
      'error' => ('Unable to save. Trying again…', _kRed),
      'conflict' => ('Changed on another device', _kRed),
      _ => ('Saving…', _kGray),
    };
    return Semantics(
        liveRegion: true,
        child: Text(t, style: TextStyle(fontSize: 14, color: c)));
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    if (p == null) {
      return _CaPage(children: [
        _err == null
            ? const _CaSkeleton()
            : _CaError(
                offline: _caOffline(_err!),
                message: _caErr(_err!, 'We couldn’t load this template.'),
                onRetry: _load),
      ]);
    }
    final gone = p['status'] == 'archived',
        conflict = _s!.status == 'conflict' || _older != null;
    final nothingNew =
        _ni(p['version']) > 0 && p['hasUnpublishedChanges'] != true;
    final days = _c['training'] is Map
        ? (_c['training'] as Map)['days'] as List? ?? []
        : null;
    final nu = _c['nutrition'] is Map ? _mm(_c['nutrition']) : null;
    final meals = _ml(nu?['meals']);
    final body = <Widget>[
      Text(
          [
            _kTypeLabel[_st(p['type'])] ?? '',
            _programStatus(p),
            if (_ni(p['version']) > 0) 'Version ${_ni(p['version'])}'
          ].join(' · '),
          style: const TextStyle(fontSize: 15, color: _kGray)),
      if (conflict)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                _older != null
                    ? 'This phone has changes that were never saved, and the template changed elsewhere since.'
                    : 'This template was changed on another device while you were editing.',
                style: const TextStyle(fontSize: 16, height: 1.4)),
            Row(children: [
              _caLink('Use the latest', _useLatest, color: _kInk),
              const SizedBox(width: 16),
              _caLink('Keep mine', () => _keepMine(_older ?? _c)),
            ]),
          ]),
        ),
      if (_problems.isNotEmpty)
        Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Before you can publish:',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: _kRed)),
              for (final x in _problems)
                Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text('• $x',
                        style: const TextStyle(fontSize: 15.5, height: 1.35))),
            ]),
          ),
        ),
      AbsorbPointer(
        absorbing: gone || conflict,
        child: Opacity(
          opacity: gone || conflict ? .5 : 1,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _CaField('Name', _t['name']!,
                max: 100, caps: TextCapitalization.words, onChanged: _ch),
            _CaField('Description', _t['description']!,
                lines: 2, max: 2000, onChanged: _ch),
            _CaField('Goal', _t['goal']!,
                max: 100, hint: 'Build strength', onChanged: _ch),
            const SizedBox(height: 8),
            _fieldRow(null, 'Length',
                _numField(_t['weeks']!, 'weeks', 'Length in weeks', _ch)),
            _CaRow(
                title: 'Level',
                value: _cap(_st(_c['difficulty']).isEmpty
                    ? 'any level'
                    : _st(_c['difficulty'])),
                valueColor: _kInk,
                onTap: () async {
                  final k = await _caMenu(context, 'Level', const [
                    ('', Icons.remove_rounded, 'Any level'),
                    ('beginner', Icons.looks_one_outlined, 'Beginner'),
                    ('intermediate', Icons.looks_two_outlined, 'Intermediate'),
                    ('advanced', Icons.looks_3_outlined, 'Advanced')
                  ]);
                  if (k == null || !mounted) return;
                  _c['difficulty'] = k;
                  _ch();
                }),
            if (days != null) ...[
              _sectionHead('Weekly schedule'),
              Text(
                  'Repeats every week${_ni(_c['durationWeeks']) > 0 ? ' for ${_plural(_ni(_c['durationWeeks']), 'week')}' : ''}.',
                  style: const TextStyle(fontSize: 15, color: _kGray)),
              for (final (i, d) in days.indexed)
                () {
                  final w = d is Map && d['rest'] != true && d['workout'] is Map
                      ? _mm(d['workout'])
                      : null;
                  final n = _ml(w?['exercises']).length;
                  return _CaRow(
                      title: _kDays[i],
                      sub: w == null
                          ? 'Rest day'
                          : '${_st(w['name']).isEmpty ? 'Workout' : _st(w['name'])} · ${_plural(n, 'exercise')}',
                      onTap: () async {
                        await _push(
                            context,
                            _ProgramDayPage(
                                days: days,
                                index: i,
                                saver: _s!,
                                onChanged: _ch));
                        if (mounted) setState(() {});
                      });
                }(),
              _CaField('How to progress (optional)', _t['progression']!,
                  lines: 2,
                  max: 2000,
                  hint: 'Add 5 lb when all sets are done',
                  onChanged: _ch),
            ],
            if (nu != null) ...[
              _sectionHead('Daily targets'),
              _fieldRow(null, 'Calories',
                  _numField(_t['calories']!, 'kcal', 'Calories', _ch)),
              _fieldRow(null, 'Protein',
                  _numField(_t['protein']!, 'g', 'Protein', _ch)),
              _fieldRow(
                  null, 'Carbs', _numField(_t['carbs']!, 'g', 'Carbs', _ch)),
              _fieldRow(null, 'Fat', _numField(_t['fat']!, 'g', 'Fat', _ch)),
              _fieldRow(
                  null, 'Water', _numField(_t['water']!, 'ml', 'Water', _ch)),
              _CaField('Guidance', _t['guidance']!,
                  lines: 3, max: 4000, onChanged: _ch),
              _CaField('Dietary notes', _t['diet']!,
                  lines: 2,
                  max: 1000,
                  hint: 'Allergies, foods to avoid',
                  onChanged: _ch),
              _sectionHead('Meals'),
              for (final m in meals)
                _CaRow(
                    title: _st(m['name']).isEmpty ? 'Meal' : _st(m['name']),
                    sub: _ml(m['items'])
                        .map((x) => _st(x['name']))
                        .where((x) => x.isNotEmpty)
                        .join(', '),
                    value: _st(m['time'])),
              _caNone(meals.isEmpty
                  ? 'Meals are optional. For now they’re added on the website.'
                  : 'For now, meals are edited on the website.'),
            ],
          ]),
        ),
      ),
    ];
    return _CaPage(
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (!gone) _status(),
        _caIconBtn(Icons.more_vert_rounded, 'More', _menu)
      ]),
      bottom: gone
          ? null
          : _wkBottomBar(context, [
              nothingNew
                  ? _Btn(
                      'Assign to clients',
                      () => _push(
                          context,
                          _AssignPage(
                              program: {..._c, ...p, 'name': _c['name']},
                              start: widget.assignTo)),
                      kind: _BtnKind.orange,
                      height: 54,
                      radius: 27)
                  : _Btn(_busy ? 'Publishing…' : 'Publish',
                      _busy || conflict ? null : _publish,
                      kind: _BtnKind.orange, height: 54, radius: 27),
            ]),
      children: body,
    );
  }
}

/// One day of a program. Edits the draft in place; the program screen's saver stores it.
class _ProgramDayPage extends StatefulWidget {
  const _ProgramDayPage(
      {required this.days,
      required this.index,
      required this.saver,
      required this.onChanged});
  final List days;
  final int index;
  final _Saver saver;
  final VoidCallback onChanged;
  @override
  State<_ProgramDayPage> createState() => _ProgramDayPageState();
}

class _ProgramDayPageState extends State<_ProgramDayPage> {
  late final Map<String, dynamic> _w =
      _mm((widget.days[widget.index] as Map)['workout']);
  late final List<Map<String, dynamic>> _ex = _ml(_w['exercises']);
  late bool _rest = (widget.days[widget.index] as Map)['rest'] == true ||
      (widget.days[widget.index] as Map)['workout'] is! Map;
  late final _name = TextEditingController(text: _st(_w['name']));
  late final _min = TextEditingController(
      text: _ni(_w['durationMin']) == 0 ? '' : '${_ni(_w['durationMin'])}');
  late final _notes = TextEditingController(text: _st(_w['notes']));

  @override
  void dispose() {
    for (final c in [_name, _min, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _ch([String? _]) {
    _w.addAll({
      'name': _name.text,
      'type': _st(_w['type']),
      'durationMin': int.tryParse(_min.text.trim()),
      'notes': _notes.text,
      'exercises': _ex
    });
    widget.days[widget.index] = {
      'dayIndex': widget.index,
      'rest': _rest,
      'workout': _rest ? null : _w
    };
    widget.onChanged();
    setState(() {});
  }

  Future<void> _copy() async {
    final k = await _caMenu(context, 'Copy this workout to', [
      for (var i = 0; i < 7; i++)
        if (i != widget.index) ('$i', Icons.calendar_today_outlined, _kDays[i])
    ]);
    if (k == null || !mounted) return;
    final i = int.parse(k), d = widget.days[i];
    if (d is Map &&
        d['rest'] != true &&
        d['workout'] is Map &&
        _ml((d['workout'] as Map)['exercises']).isNotEmpty) {
      if (!await _caConfirm(
          context,
          'Replace ${_kDays[i]}’s workout?',
          'The workout on ${_kDays[i]} will be replaced by this one.',
          'Replace workout')) return;
    }
    widget.days[i] =
        jsonDecode(jsonEncode({'dayIndex': i, 'rest': false, 'workout': _w}));
    widget.onChanged();
    if (mounted) _envBanner(context, 'success', 'Copied to ${_kDays[i]}');
  }

  @override
  Widget build(BuildContext context) => _CaPage(
        title: _kDays[widget.index],
        trailing: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: ListenableBuilder(
            listenable: widget.saver,
            builder: (_, __) => Text(
                switch (widget.saver.status) {
                  'saved' => 'All changes saved.',
                  'error' => 'Unable to save. Trying again…',
                  'conflict' => 'Changed on another device',
                  _ => 'Saving…'
                },
                style: TextStyle(
                    fontSize: 14,
                    color: const {'error', 'conflict'}
                            .contains(widget.saver.status)
                        ? _kRed
                        : _kGray)),
          ),
        ),
        bottom: _wkBottomBar(context, [
          _Btn('Done', () => Navigator.pop(context),
              kind: _BtnKind.black, height: 54, radius: 27)
        ]),
        children: [
          const SizedBox(height: 10),
          _nutTabs(const ['Workout', 'Rest day'], _rest ? 1 : 0, (i) {
            _rest = i == 1;
            _ch();
          }),
          if (_rest)
            _caNone(_ex.isEmpty
                ? 'No workout on this day.'
                : 'This day is now a rest day. Switch back before leaving to keep its exercises.')
          else ...[
            _CaField('Workout name', _name,
                max: 80,
                hint: 'Upper body',
                caps: TextCapitalization.words,
                onChanged: _ch),
            const SizedBox(height: 8),
            _fieldRow(Icons.schedule_rounded, 'Length',
                _numField(_min, 'min', 'Length in minutes', _ch)),
            _ExercisesEditor(items: _ex, onChanged: _ch),
            _CaField('Notes (optional)', _notes,
                lines: 2, max: 2000, onChanged: _ch),
            if (_ex.isNotEmpty)
              Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Align(
                      alignment: Alignment.centerLeft,
                      child: _caLink('Copy to another day', _copy))),
          ],
        ],
      );
}

/// Assign a published template: who, from when, and a note. Reports what happened for every client.
class _AssignPage extends StatefulWidget {
  const _AssignPage({required this.program, this.start = const {}});
  final Map<String, dynamic> program;
  final Set<String> start;
  @override
  State<_AssignPage> createState() => _AssignPageState();
}

class _AssignPageState extends State<_AssignPage> {
  late Set<String> _ids = {...widget.start};
  Map<String, String> _names = {};
  DateTime _from = _d0();
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _go(Map<String, String> names,
      [Map<String, String> onExisting = const {}, Set<String>? only]) async {
    setState(() => _busy = true);
    final ids = only ?? _ids;
    final r = await _caDo(
        context,
        () => _progs('assign', {
              'id': widget.program['id'],
              'clientIds': ids.toList(),
              'startDate': _ymd(_from),
              'endDate': null,
              'instructions': _note.text.trim(),
              'onExisting': onExisting
            }),
        fail: 'Nothing was assigned');
    _caRefresh(const ['client:', 'overview', 'programs']);
    if (!mounted) return;
    setState(() => _busy = false);
    if (r == null) return;
    final res = _ml(r['results']);
    String who(Iterable<Map<String, dynamic>> l) => l
        .map((x) => _firstName(names[_st(x['clientId'])] ?? 'A client'))
        .join(', ');
    final old = res.where((x) => x['status'] == 'outdated').toList(),
        bad = res.where((x) => x['status'] == 'error').toList();
    final done = res
            .where((x) => const ['assigned', 'upgraded'].contains(x['status']))
            .toList(),
        already = res.where((x) => x['status'] == 'already_assigned').toList();
    if (done.isNotEmpty)
      _envBanner(context, 'success', 'Assigned to ${who(done)}',
          message: 'Starting ${_dayName(_from)}.');
    if (old.isNotEmpty) {
      final yes = await _caConfirm(
          context,
          'Update their version?',
          '${who(old)} already ${old.length == 1 ? 'has' : 'have'} an older version. Updating replaces workouts that haven’t been started. Finished workouts stay.',
          'Update version');
      if (yes && mounted)
        return _go(names, {for (final x in old) _st(x['clientId']): 'upgrade'},
            {for (final x in old) _st(x['clientId'])});
    }
    if (!mounted) return;
    if (bad.isNotEmpty) {
      setState(() => _ids = {for (final x in bad) _st(x['clientId'])});
      _envBanner(context, 'error', 'Not assigned to ${who(bad)}',
          message: _st(bad.first['message']));
      return;
    }
    if (done.isEmpty && already.isNotEmpty) {
      _envBanner(context, 'info', 'Already assigned',
          message:
              '${who(already)} already ${already.length == 1 ? 'has' : 'have'} this from that day.');
      return;
    }
    if (done.isNotEmpty) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => _CaPage(
        title: 'Assign',
        sub: _st(widget.program['name']),
        bottom: _wkBottomBar(context, [
          _Btn(
              _busy
                  ? 'Assigning…'
                  : (_ids.isEmpty
                      ? 'Choose clients'
                      : 'Assign to ${_plural(_ids.length, 'client')}'),
              _busy || _ids.isEmpty ? null : () => _go(_names),
              kind: _BtnKind.orange,
              height: 54,
              radius: 27)
        ]),
        children: [
          _sectionHead('Clients', action: _ids.isEmpty ? 'Choose' : 'Change',
              onAction: () async {
            final l = await _pickClients(context,
                title: 'Who is it for?', many: true, start: _ids);
            if (l != null && mounted)
              setState(() => _ids = {for (final x in l) _st(x['clientId'])});
          }),
          _CaLoad(
            id: 'overview:${_ymd(_d0())}',
            what: 'your clients',
            rows: 2,
            load: () => _loadOverview(_d0()),
            builder: (c, o) {
              final all = _ml(o['clients']);
              _names = {
                for (final x in all) _st(x['clientId']): _st(x['name'])
              };
              return Column(children: [
                if (_ids.isEmpty) _caNone('Nobody chosen yet.'),
                for (final x in all.where((x) => _ids.contains(x['clientId'])))
                  _CaRow(
                      leading: _ProfileAvatar(
                          url: _st(x['photoUrl']),
                          name: _st(x['name']),
                          size: 44),
                      title: _st(x['name'])),
              ]);
            },
          ),
          _sectionHead('When'),
          _CaRow(
              leading: const Icon(Icons.calendar_today_outlined,
                  size: 24, color: _kInk),
              title: 'Starts',
              value: _dayName(_from),
              valueColor: _kInk,
              onTap: () async {
                final d = await _caPickDay(context, _from,
                    min: _d0(), title: 'Start date');
                if (d != null && mounted) setState(() => _from = d);
              }),
          if (_ni(widget.program['durationWeeks']) > 0)
            _CaRow(
                title: 'Length',
                value: _plural(_ni(widget.program['durationWeeks']), 'week'),
                valueColor: _kInk),
          _CaField('Note for your clients (optional)', _note,
              lines: 2, max: 2000),
        ],
      );
}

// ================= Shared with the client app (copied by build_coach.py; edit them in the client dashboard) =================

const _kOrange = Color(0xFFFF6500);

const _kInk = Color(0xFF0B0B0B);

const _kGray = Color(0xFF85858D);

const _kSubtle = Color(0xFFF7F7F8);

const _kLine = Color(0xFFEEEEF0);

const _kGreen = Color(0xFF16A34A);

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

String _numStr(num v) =>
    v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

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

String _hmLabel(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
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

const String _kFoodPhotoBase = '$_kWebBase/food-library/photos';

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

// ================= Coach messages: full-screen conversation (2026-12-10) =================
// Same `messages` collection and fields as before and as the coach web app (coachRef, clientRef, senderRef, text,
// read, createdAt). New optional `attachments: [{type: image|video, path, w?, h?}]` live in Storage under
// message_media/{clientUid}/. States shown: Sending (still on this device), Sent, Read (the coach opened it).
// No "delivered" or online status: the backend doesn't track them.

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

class _PeerChatPage extends StatefulWidget {
  const _PeerChatPage(
      {required this.peerRef,
      required this.peerName,
      required this.peerPhoto,
      this.onPeerProfile});
  final DocumentReference peerRef;
  final String peerName, peerPhoto;
  final VoidCallback? onPeerProfile;
  @override
  State<_PeerChatPage> createState() => _PeerChatPageState();
}

class _PeerChatPageState extends State<_PeerChatPage>
    with WidgetsBindingObserver {
  final _db = FirebaseFirestore.instance;
  late final DocumentReference _me =
      _db.collection('users').doc(FirebaseAuth.instance.currentUser!.uid);
  late final _text =
      TextEditingController(text: _kChatDrafts[widget.peerRef.id] ?? '');
  final _focus = FocusNode();
  final _scroll = ScrollController();
  StreamSubscription? _sub;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _live = [];
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> _older = [];
  final List<_ChatPending> _pending = [];
  _ChatAttach? _att;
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
      _kChatDrafts[widget.peerRef.id] = _text.text;
      setState(() {});
    });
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

  Query<Map<String, dynamic>> get _base => _db
      .collection('messages')
      .where('coachRef', isEqualTo: _me)
      .where('clientRef', isEqualTo: widget.peerRef);

  /// Newest page live. Uses the clientRef + createdAt index; without it, falls back to the whole thread.
  void _listen() {
    _sub?.cancel();
    final q = _indexed
        ? _base.orderBy('createdAt', descending: true).limit(_page)
        : _base;
    _sub = q.snapshots(includeMetadataChanges: true).listen((s) {
      final mine = s.docs
          .where((d) =>
              (d.data()['clientRef'] as DocumentReference?)?.id ==
              widget.peerRef.id)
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
          (d.data()['clientRef'] as DocumentReference?)?.id ==
          widget.peerRef.id);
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
    final text = _text.text.trim();
    final att = _att;
    if ((text.isEmpty && att == null) || _sending) return;
    HapticFeedback.lightImpact();
    final ref =
        _db.collection('messages').doc(); // stable id: retries never duplicate
    if (att == null) {
      _text.clear();
      _kChatDrafts.remove(widget.peerRef.id);
      // Text goes through Firestore's own queue: offline it shows as Sending and goes out when back online.
      ref.set({
        'coachRef': _me,
        'clientRef': widget.peerRef,
        'coachId': _me.id,
        'clientId': widget.peerRef.id,
        'senderRef': _me,
        'text': text,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
        'clientCreatedAt': Timestamp.now(),
      }).catchError((e) {
        if (mounted) {
          _text.text = text;
          setState(() => _err =
              e is FirebaseException && e.code == 'permission-denied'
                  ? 'This client is no longer on your team.'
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
    _kChatDrafts.remove(widget.peerRef.id);
    _jumpToLatest();
    await _upload(p);
  }

  Future<void> _upload(_ChatPending p) async {
    setState(() => p.failed = false);
    final uid = widget.peerRef.id;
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
        'coachRef': _me,
        'clientRef': widget.peerRef,
        'coachId': _me.id,
        'clientId': widget.peerRef.id,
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
        onTap: widget.onPeerProfile,
        child: _ProfileAvatar(
            url: widget.peerPhoto, name: widget.peerName, size: s),
      );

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
                                child: _textWithLinks(
                                    text, mine ? Colors.white : _kInk),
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
    final name = widget.peerName.isEmpty ? 'Client' : widget.peerName;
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
                  button: widget.onPeerProfile != null,
                  label: name,
                  excludeSemantics: true,
                  onTap: widget.onPeerProfile,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onPeerProfile,
                    child: Row(children: [
                      _ProfileAvatar(
                          url: widget.peerPhoto,
                          name: widget.peerName,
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
                                      url: widget.peerPhoto,
                                      name: widget.peerName,
                                      size: 64),
                                  const SizedBox(height: 14),
                                  Text('Start a conversation',
                                      style: _serif(26),
                                      textAlign: TextAlign.center),
                                  const SizedBox(height: 6),
                                  Text(
                                      _err ??
                                          'Ask how training is going, share an update, or answer a question.',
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
                    decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Write a message…',
                        hintStyle: TextStyle(color: _kGray),
                        contentPadding: EdgeInsets.symmetric(vertical: 13)),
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
