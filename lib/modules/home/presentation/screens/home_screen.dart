import 'package:camera/camera.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/home/presentation/widgets/app_drawer.dart';
import 'package:marrowmind/modules/home/presentation/widgets/home_widget.dart';
import 'package:flutter/material.dart';
import 'package:marrowmind/modules/patient/presentation/screens/patient_list_screen.dart';
import 'package:marrowmind/modules/results/presentation/screens/case_management_screen.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class HomeScreen extends StatelessWidget {
  final CameraDescription camera;
  final String patientName;
  final String patientId;
  final List<String> smearId;

  const HomeScreen({
    super.key,
    required this.camera,
    required this.patientName,
    required this.patientId,
    required this.smearId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // hide for now
      // drawer: AppDrawer(
      //   camera: camera,
      // ),
      // Remove AppBar from here for NOW.
      body: HomeWidget(
        camera: camera,
        patientId: patientId,
        patientName: patientName,
        smearId: smearId,
      ),
    );
  }
}
