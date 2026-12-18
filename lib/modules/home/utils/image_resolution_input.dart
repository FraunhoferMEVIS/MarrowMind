import 'package:flutter/material.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class ImageResolutionInput extends StatelessWidget {
  final TextEditingController controller;

  const ImageResolutionInput({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      child: TextField(
        controller: controller,
        style: const TextStyle(
          color: kSurface,
        ),
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
        ),
        decoration: InputDecoration(
          labelText: 'Image Resolution (optional)',
          labelStyle: const TextStyle(
            color: kTextSecondary,
          ),
          hintText: '0.1522',
          prefixIcon: const Icon(
            Icons.tune_outlined,
            color: kTextSecondary,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          isDense: true,
        ),
      ),
    );
  }
}