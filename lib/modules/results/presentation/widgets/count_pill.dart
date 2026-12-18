import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class CountPill extends StatelessWidget {
  final String text;

  const CountPill({required this.text});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.secondaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          color: kBackground,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
