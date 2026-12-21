import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'b_envision_welcome_pro_model.dart';
export 'b_envision_welcome_pro_model.dart';

/// Cinematic entry into the code-backed premium Envision experience.
class BEnvisionWelcomeProWidget extends StatefulWidget {
  const BEnvisionWelcomeProWidget({super.key});

  static String routeName = 'BEnvisionWelcomePro';
  static String routePath = '/envision-welcome-pro';

  @override
  State<BEnvisionWelcomeProWidget> createState() =>
      _BEnvisionWelcomeProWidgetState();
}

class _BEnvisionWelcomeProWidgetState extends State<BEnvisionWelcomeProWidget> {
  late BEnvisionWelcomeProModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => BEnvisionWelcomeProModel());

    logFirebaseEvent('screen_view',
        parameters: {'screen_name': 'BEnvisionWelcomePro'});
    // On page load action.
    SchedulerBinding.instance.addPostFrameCallback((_) async {
      logFirebaseEvent('B_ENVISION_WELCOME_PRO_BEnvisionWelcomeP');
      logFirebaseEvent('BEnvisionWelcomePro_set_dark_mode_settin');
      setDarkModeSetting(context, ThemeMode.light);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).night,
        body: Stack(
          alignment: AlignmentDirectional(0.0, 0.0),
          children: [
            Align(
              alignment: AlignmentDirectional(0.0, 0.0),
              child: Container(
                width: double.infinity,
                height: double.infinity,
                child: custom_widgets.EnvisionWelcome(
                  width: double.infinity,
                  height: double.infinity,
                  onApple: () async {
                    logFirebaseEvent(
                        'B_ENVISION_WELCOME_PRO_Container_63jtzio');
                    logFirebaseEvent('EnvisionWelcome_auth');
                    GoRouter.of(context).prepareAuthEvent();
                    final user = await authManager.signInWithApple(context);
                    if (user == null) {
                      return;
                    }
                    if (valueOrDefault(currentUserDocument?.role, '') != '') {
                      if (valueOrDefault(currentUserDocument?.role, '') ==
                          'coach') {
                        logFirebaseEvent('EnvisionWelcome_navigate_to');

                        context.goNamedAuth(
                            EnvisionCoachProWidget.routeName, context.mounted);
                      } else {
                        logFirebaseEvent('EnvisionWelcome_navigate_to');

                        context.goNamedAuth(
                            EnvisionDashboardWidget.routeName, context.mounted);
                      }
                    } else {
                      logFirebaseEvent('EnvisionWelcome_navigate_to');

                      context.pushNamedAuth(
                          CEnvisionRoleProWidget.routeName, context.mounted);
                    }
                  },
                  onGoogle: () async {
                    logFirebaseEvent(
                        'B_ENVISION_WELCOME_PRO_Container_63jtzio');
                    logFirebaseEvent('EnvisionWelcome_auth');
                    GoRouter.of(context).prepareAuthEvent();
                    final user = await authManager.signInWithGoogle(context);
                    if (user == null) {
                      return;
                    }
                    if (valueOrDefault(currentUserDocument?.role, '') != '') {
                      if (valueOrDefault(currentUserDocument?.role, '') ==
                          'coach') {
                        logFirebaseEvent('EnvisionWelcome_navigate_to');

                        context.goNamedAuth(
                            EnvisionCoachProWidget.routeName, context.mounted);
                      } else {
                        logFirebaseEvent('EnvisionWelcome_navigate_to');

                        context.goNamedAuth(
                            EnvisionDashboardWidget.routeName, context.mounted);
                      }
                    } else {
                      logFirebaseEvent('EnvisionWelcome_navigate_to');

                      context.pushNamedAuth(
                          CEnvisionRoleProWidget.routeName, context.mounted);
                    }
                  },
                  onEmail: () async {
                    logFirebaseEvent(
                        'B_ENVISION_WELCOME_PRO_Container_63jtzio');
                    logFirebaseEvent('EnvisionWelcome_navigate_to');

                    context.pushNamed(EmailLoginWidget.routeName);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
