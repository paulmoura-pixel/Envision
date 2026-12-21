import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/firebase_storage/storage.dart';
import '/components/envision_log_sheet_widget.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/upload_data.dart';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/index.dart';
import 'package:flutter/material.dart';
import 'envision_dashboard_model.dart';
export 'envision_dashboard_model.dart';

class EnvisionDashboardWidget extends StatefulWidget {
  const EnvisionDashboardWidget({super.key});

  static String routeName = 'EnvisionDashboard';
  static String routePath = '/envisionDashboard';

  @override
  State<EnvisionDashboardWidget> createState() =>
      _EnvisionDashboardWidgetState();
}

class _EnvisionDashboardWidgetState extends State<EnvisionDashboardWidget> {
  late EnvisionDashboardModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => EnvisionDashboardModel());

    logFirebaseEvent('screen_view',
        parameters: {'screen_name': 'EnvisionDashboard'});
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
        body: Stack(
          children: [
            Container(
              width: double.infinity,
              height: double.infinity,
              child: custom_widgets.EnvisionDashboard(
                width: double.infinity,
                height: double.infinity,
                onPlus: () async {
                  logFirebaseEvent('ENVISION_DASHBOARD_Container_s11s57g7_CA');
                  logFirebaseEvent('EnvisionDashboard_bottom_sheet');
                  await showModalBottomSheet(
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    enableDrag: false,
                    context: context,
                    builder: (context) {
                      return GestureDetector(
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          FocusManager.instance.primaryFocus?.unfocus();
                        },
                        child: Padding(
                          padding: MediaQuery.viewInsetsOf(context),
                          child: EnvisionLogSheetWidget(),
                        ),
                      );
                    },
                  ).then((value) => safeSetState(() {}));
                },
                onCoach: () async {
                  logFirebaseEvent('ENVISION_DASHBOARD_Container_s11s57g7_CA');
                  logFirebaseEvent('EnvisionDashboard_navigate_to');

                  context.pushNamed(EnvisionCoachProWidget.routeName);
                },
                onHome: () async {},
                onDateChanged: () async {},
                onMealTap: () async {},
                onNotes: () async {},
                onLogWorkout: () async {},
                onUploadVideo: () async {
                  logFirebaseEvent('ENVISION_DASHBOARD_Container_s11s57g7_CA');
                  logFirebaseEvent('EnvisionDashboard_upload_media_to_fireba');
                  final selectedMedia = await selectMediaWithSourceBottomSheet(
                    context: context,
                    allowPhoto: false,
                    allowVideo: true,
                  );
                  if (selectedMedia != null &&
                      selectedMedia.every(
                          (m) => validateFileFormat(m.storagePath, context))) {
                    safeSetState(
                        () => _model.isDataUploading_uploadData3qd = true);
                    var selectedUploadedFiles = <FFUploadedFile>[];

                    var downloadUrls = <String>[];
                    try {
                      selectedUploadedFiles = selectedMedia
                          .map((m) => FFUploadedFile(
                                name: m.storagePath.split('/').last,
                                bytes: m.bytes,
                                height: m.dimensions?.height,
                                width: m.dimensions?.width,
                                blurHash: m.blurHash,
                                originalFilename: m.originalFilename,
                              ))
                          .toList();

                      downloadUrls = (await Future.wait(
                        selectedMedia.map(
                          (m) async => await uploadData(m.storagePath, m.bytes),
                        ),
                      ))
                          .where((u) => u != null)
                          .map((u) => u!)
                          .toList();
                    } finally {
                      _model.isDataUploading_uploadData3qd = false;
                    }
                    if (selectedUploadedFiles.length == selectedMedia.length &&
                        downloadUrls.length == selectedMedia.length) {
                      safeSetState(() {
                        _model.uploadedLocalFile_uploadData3qd =
                            selectedUploadedFiles.first;
                        _model.uploadedFileUrl_uploadData3qd =
                            downloadUrls.first;
                      });
                    } else {
                      safeSetState(() {});
                      return;
                    }
                  }

                  if (!(_model.uploadedFileUrl_uploadData3qd != '')) {
                    return;
                  }
                  logFirebaseEvent('EnvisionDashboard_backend_call');

                  await ExerciseVideoSubmissionsRecord.collection
                      .doc()
                      .set(createExerciseVideoSubmissionsRecordData(
                        client: currentUserReference,
                        coach: currentUserDocument?.coach,
                        videoPath: _model.uploadedFileUrl_uploadData3qd,
                        uploadedAt: getCurrentTimestamp,
                        reviewStatus: 'pending',
                      ));
                  logFirebaseEvent('EnvisionDashboard_show_snack_bar');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Video sent to your coach for review',
                        style: TextStyle(
                          color: FlutterFlowTheme.of(context).primaryText,
                        ),
                      ),
                      duration: Duration(milliseconds: 4000),
                      backgroundColor: FlutterFlowTheme.of(context).secondary,
                    ),
                  );
                },
                onLogMeasurements: () async {},
                onLogPhoto: () async {},
                onBodyComp: () async {},
                onSeeAllPhotos: () async {},
                onExerciseToggled: () async {},
                onSetGoal: () async {
                  logFirebaseEvent('ENVISION_DASHBOARD_Container_s11s57g7_CA');
                  logFirebaseEvent('EnvisionDashboard_custom_action');
                  await actions.showEnvisionNutritionGoals(
                    context,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
