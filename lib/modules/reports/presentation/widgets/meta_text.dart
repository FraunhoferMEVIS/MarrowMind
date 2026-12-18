import 'package:flutter/material.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class MetaText extends StatelessWidget {
  final String text;

  const MetaText(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: kSurface.withValues(alpha: 0.78),
        fontSize: Constants.fontSizeXS,
        fontWeight: FontWeight.w400,
        height: 1.3,
      ),
    );
  }
}