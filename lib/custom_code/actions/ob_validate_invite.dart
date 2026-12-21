// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/enums/enums.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart'; // Imports other custom actions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:cloud_functions/cloud_functions.dart';

Future<dynamic> obValidateInvite(String code) async {
  try {
    final r = await FirebaseFunctions.instance
        .httpsCallable('validateInvite')
        .call({'code': code});
    final data = Map<String, dynamic>.from(r.data as Map);
    FFAppState().update(() {
      (FFAppState() as dynamic).obCoachName =
          (data['coachName'] ?? '').toString();
      FFAppState().envisionInviteCode = (data['code'] ?? code).toString();
    });
    return data;
  } on FirebaseFunctionsException catch (e) {
    debugPrint('Coach code check failed: ${e.code}');
    final said = e.message ?? '';
    final fromServer = const [
          'invalid-argument',
          'not-found',
          'failed-precondition',
          'resource-exhausted'
        ].contains(e.code) &&
        said.contains(' ') &&
        said != said.toUpperCase();
    if (fromServer) return {'error': said};
    if (e.code == 'unauthenticated')
      return {
        'error':
            'Your sign-in has expired. Go back to the welcome page, sign in again, then enter your code.'
      };
    return {
      'error':
          "We couldn't check that code because we couldn't reach our server. Check your internet, then try again."
    };
  } catch (e) {
    debugPrint('Coach code result could not be read: $e');
    return {
      'error':
          "We couldn't check that code because of a problem on our side, not your code. Wait a few minutes, then try again."
    };
  }
}

// Set your action name, define your arguments and return parameter,
// and then add the boilerplate code using the `</>` button on the right!
