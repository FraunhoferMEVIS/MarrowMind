import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

InputDecoration inputDecoration(String label) {
  return InputDecoration(
    labelText: label,
    labelStyle: GoogleFonts.poppins(fontSize: Constants.fontSizeXS, color: kTextSecondary),
    filled: true,
    fillColor: kSurface,
    errorStyle: GoogleFonts.poppins(color: kError, fontSize: Constants.fontSizeXXS),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(Constants.borderRadius),
      borderSide: const BorderSide(color: kBorder, width: 1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(Constants.borderRadius),
      borderSide: const BorderSide(color: kAccentSuccess, width: 2),
    ),
    contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
  );
}