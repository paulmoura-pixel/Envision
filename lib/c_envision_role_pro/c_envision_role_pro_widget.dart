import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/widgets/index.dart' as custom_widgets;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'c_envision_role_pro_model.dart';
export 'c_envision_role_pro_model.dart';

/// Premium role routing into code-backed client and coach workspaces.
class CEnvisionRoleProWidget extends StatefulWidget {
  const CEnvisionRoleProWidget({super.key});

  static String routeName = 'CEnvisionRolePro';
  static String routePath = '/envision-role-pro';

  @override
  State<CEnvisionRoleProWidget> createState() => _CEnvisionRoleProWidgetState();
}

class _CEnvisionRoleProWidgetState extends State<CEnvisionRoleProWidget> {
  late CEnvisionRoleProModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => CEnvisionRoleProModel());

    logFirebaseEvent('screen_view',
        parameters: {'screen_name': 'CEnvisionRolePro'});
    // On page load action.
    SchedulerBinding.instance.addPostFrameCallback((_) async {
      logFirebaseEvent('C_ENVISION_ROLE_PRO_CEnvisionRolePro_ON_');
      logFirebaseEvent('CEnvisionRolePro_custom_action');
      await actions.obResumeSignup(
        context,
      );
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
        backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          child: custom_widgets.EnvisionRoleSelect(
            width: double.infinity,
            height: double.infinity,
          ),
        ),
      ),
    );
  }
}
