import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/index.dart';
import 'package:flutter/material.dart';
import 'client_complete_model.dart';
export 'client_complete_model.dart';

/// Client onboarding complete: You're in.
///
/// Go to Envision opens the dashboard.
class ClientCompleteWidget extends StatefulWidget {
  const ClientCompleteWidget({super.key});

  static String routeName = 'ClientComplete';
  static String routePath = '/clientComplete';

  @override
  State<ClientCompleteWidget> createState() => _ClientCompleteWidgetState();
}

class _ClientCompleteWidgetState extends State<ClientCompleteWidget> {
  late ClientCompleteModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ClientCompleteModel());

    logFirebaseEvent('screen_view',
        parameters: {'screen_name': 'ClientComplete'});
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
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        body: Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            Expanded(
              child: Container(
                width: MediaQuery.sizeOf(context).width * 1.0,
                height: MediaQuery.sizeOf(context).height * 1.0,
                child: custom_widgets.ClientWelcome(
                  width: MediaQuery.sizeOf(context).width * 1.0,
                  height: MediaQuery.sizeOf(context).height * 1.0,
                  imageUrl:
                      'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/envision-8wd5is/assets/vogugaxequup/IMG_0077.JPG',
                  onContinue: () async {
                    logFirebaseEvent(
                        'CLIENT_COMPLETE_Container_gql0f9m5_CALLB');
                    logFirebaseEvent('ClientWelcome_navigate_to');

                    context.goNamed(EnvisionDashboardWidget.routeName);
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
