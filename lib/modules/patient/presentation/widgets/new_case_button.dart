import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class NewCaseButton extends StatelessWidget {
  final VoidCallback onPressed;

  const NewCaseButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      icon: const Icon(
        Icons.add,
        color: kSurface,
      ),
      label: Text(
        'New Case',
        style: GoogleFonts.poppins(
          fontSize: Constants.fontSizeS,
          fontWeight: FontWeight.w600,
          color: kSurface,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: kAccentSuccess,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 0,
      ),
      onPressed: onPressed,
    );
  }
}
