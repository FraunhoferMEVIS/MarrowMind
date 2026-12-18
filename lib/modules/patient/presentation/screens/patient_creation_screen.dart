import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/patient/presentation/widgets/patient_creation_widget.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class PatientCreationScreen extends StatelessWidget {
  final CameraDescription camera;

  const PatientCreationScreen({super.key, required this.camera});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // allows the body to resize when the keyboard appears
      resizeToAvoidBottomInset: true,
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kAppBar,
        elevation: 0,
        iconTheme: const IconThemeData(color: kTextPrimary),
        title: Text(
          'New Case',
          style: GoogleFonts.poppins(
            color: kTextPrimary,
            fontWeight: FontWeight.w600,
            fontSize: Constants.fontSizeM,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_outlined), // custom back icon
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: PatientCreationWidget(camera: camera),
    );
  }
}
