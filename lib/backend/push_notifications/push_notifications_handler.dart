import 'dart:async';

import 'serialization_util.dart';

import '/backend/backend.dart';
import '../../flutter_flow/flutter_flow_util.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';


final _handledMessageIds = <String?>{};

class PushNotificationsHandler extends StatefulWidget {
  const PushNotificationsHandler({Key? key, required this.child})
      : super(key: key);

  final Widget child;

  @override
  _PushNotificationsHandlerState createState() =>
      _PushNotificationsHandlerState();
}

class _PushNotificationsHandlerState extends State<PushNotificationsHandler> {
  bool _loading = false;

  Future handleOpenedPushNotification() async {
    if (isWeb) {
      return;
    }

    final notification = await FirebaseMessaging.instance.getInitialMessage();
    if (notification != null) {
      await _handlePushNotification(notification);
    }
    FirebaseMessaging.onMessageOpenedApp.listen(_handlePushNotification);
  }

  Future _handlePushNotification(RemoteMessage message) async {
    if (_handledMessageIds.contains(message.messageId)) {
      return;
    }
    _handledMessageIds.add(message.messageId);

    await _handlePushNotificationData(message.data);
  }

  Future _handlePushNotificationData(Map<String, dynamic> messageData) async {
    safeSetState(() => _loading = true);
    try {
      final initialPageName = messageData['initialPageName'] as String;
      final initialParameterData = getInitialParameterData(messageData);
      final parametersBuilder = parametersBuilderMap[initialPageName];
      if (parametersBuilder != null) {
        final parameterData = await parametersBuilder(initialParameterData);
        if (mounted) {
          context.pushNamed(
            initialPageName,
            pathParameters: parameterData.pathParameters,
            extra: parameterData.extra,
          );
        } else {
          appNavigatorKey.currentContext?.pushNamed(
            initialPageName,
            pathParameters: parameterData.pathParameters,
            extra: parameterData.extra,
          );
        }
      }
    } catch (e) {
      print('Error: $e');
    } finally {
      safeSetState(() => _loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      handleOpenedPushNotification();
    });
  }

  @override
  Widget build(BuildContext context) => _loading
      ? Container(
          color: Colors.white,
          child: Center(
            child: Image.asset(
              'assets/images/Three_Orange_Slashes_Logo.png',
              width: MediaQuery.sizeOf(context).width * 0.55,
              fit: BoxFit.contain,
            ),
          ),
        )
      : widget.child;
}

class ParameterData {
  const ParameterData(
      {this.requiredParams = const {}, this.allParams = const {}});
  final Map<String, String?> requiredParams;
  final Map<String, dynamic> allParams;

  Map<String, String> get pathParameters => Map.fromEntries(
        requiredParams.entries
            .where((e) => e.value != null)
            .map((e) => MapEntry(e.key, e.value!)),
      );
  Map<String, dynamic> get extra => Map.fromEntries(
        allParams.entries.where((e) => e.value != null),
      );

  static Future<ParameterData> Function(Map<String, dynamic>) none() =>
      (data) async => ParameterData();
}

final parametersBuilderMap =
    <String, Future<ParameterData> Function(Map<String, dynamic>)>{
  'ClientConfirm': (data) async => ParameterData(
        allParams: {
          'trainingSpace': await getDocumentParameter<UsersRecord>(
              data, 'trainingSpace', UsersRecord.fromSnapshot),
        },
      ),
  'EnvisionCoachPro': ParameterData.none(),
  'CEnvisionRolePro': ParameterData.none(),
  'EnvisionNutrition': ParameterData.none(),
  'FitnessClientOnboardingPage': ParameterData.none(),
  'EnvisionDashboard': ParameterData.none(),
  'PlainSolidWhitePage': ParameterData.none(),
  'CoachComplete': ParameterData.none(),
  'CoachSpecialties': ParameterData.none(),
  'AEnvisionLaunch': ParameterData.none(),
  'CoachSetup': ParameterData.none(),
  'FitnessOnboardingStepPage': ParameterData.none(),
  'FitnessOnboardingStepPage2': ParameterData.none(),
  'FitnessOnboardingStepPage3': ParameterData.none(),
  'FitnessOnboardingStepPage4': ParameterData.none(),
  'FitnessOnboardingStepPage5': ParameterData.none(),
  'FitnessOnboardingStepPage6': ParameterData.none(),
  'FitnessOnboardingStepPage7': ParameterData.none(),
  'OnboardingCompleteSuccessPage': ParameterData.none(),
  'EnvisionAuthGate': ParameterData.none(),
  'CoachDashboard': ParameterData.none(),
  'ClientJoin': (data) async => ParameterData(
        allParams: {
          'code': getParameter<String>(data, 'code'),
        },
      ),
  'emailLogin': ParameterData.none(),
  'BEnvisionWelcomePro': ParameterData.none(),
  'ClientComplete': ParameterData.none(),
};

Map<String, dynamic> getInitialParameterData(Map<String, dynamic> data) {
  try {
    final parameterDataStr = data['parameterData'];
    if (parameterDataStr == null ||
        parameterDataStr is! String ||
        parameterDataStr.isEmpty) {
      return {};
    }
    return jsonDecode(parameterDataStr) as Map<String, dynamic>;
  } catch (e) {
    print('Error parsing parameter data: $e');
    return {};
  }
}
