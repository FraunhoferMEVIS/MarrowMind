import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:marrowmind/modules/patient/presentation/screens/patient_list_screen.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class AppDrawer extends StatelessWidget {
  final CameraDescription camera;

  const AppDrawer({super.key, required this.camera});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: kBackground,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: kAppBar),
              child: Text(
                'MarrowMind',
                style: TextStyle(
                  color: kTextPrimary,
                  fontSize: Constants.fontSizeM,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(
                Icons.home_outlined,
                color: kTextPrimary,
              ),
              title: const Text(
                'Home',
                style: TextStyle(
                  color: kTextPrimary,
                  fontSize: Constants.fontSizeS,
                ),
              ),
              onTap: () {
                Navigator.pop(context); // close drawer
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.people_outline,
                color: kTextPrimary,
              ),
              title: const Text(
                'Patients',
                style: TextStyle(
                  color: kTextPrimary,
                  fontSize: Constants.fontSizeS,
                ),
              ),
              onTap: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PatientListScreen(camera: camera),
                  ),
                  (route) => false, // remove everything
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
