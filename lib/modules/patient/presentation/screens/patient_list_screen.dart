import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/patient/presentation/widgets/patient_list_widget.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class PatientListScreen extends StatelessWidget {
  final CameraDescription camera;

  const PatientListScreen({super.key, required this.camera});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        centerTitle: true,
        automaticallyImplyLeading: false, // no back/hamburger
        title: Text(
          'MarrowMind',
          style: GoogleFonts.poppins(
            color: kTextPrimary,
            fontWeight: FontWeight.w600,
            fontSize: Constants.fontSizeM,
          ),
        ),
        backgroundColor: kAppBar,
      ),
      body: PatientListWidget(camera: camera),
    );
  }
}
