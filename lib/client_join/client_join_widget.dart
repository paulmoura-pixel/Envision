import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart' as custom_widgets;
import 'package:flutter/material.dart';
import 'client_join_model.dart';
export 'client_join_model.dart';

/// Client invite-code entry.
class ClientJoinWidget extends StatefulWidget {
  const ClientJoinWidget({
    super.key,
    this.code,
  });

  /// Invite code from a shared link (optional)
  final String? code;

  static String routeName = 'ClientJoin';
  static String routePath = '/client-join';

  @override
  State<ClientJoinWidget> createState() => _ClientJoinWidgetState();
}

class _ClientJoinWidgetState extends State<ClientJoinWidget> {
  late ClientJoinModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ClientJoinModel());

    logFirebaseEvent('screen_view', parameters: {'screen_name': 'ClientJoin'});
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
        body: SafeArea(
          top: true,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            child: custom_widgets.EnvisionClientOnboarding(
              width: double.infinity,
              height: double.infinity,
              inviteCode: widget.code,
            ),
          ),
        ),
      ),
    );
  }
}
