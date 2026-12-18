import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class ResultRow extends StatelessWidget {
  final Roi roi;
  final VoidCallback onOpen;
  final int index;

  const ResultRow({
    required this.roi,
    required this.onOpen,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    const thumbSize = 56.0;
    final dpr = MediaQuery.of(context).devicePixelRatio;
    final targetCacheW = (thumbSize * dpr).round();
    final int detectionsCount = _safeDecodeList(roi.detectionsJson).length;

    /// Using material to get ripple animations from the button
    return Material(
      color: kTextSecondary,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias, // ensures ripple stays within rounded corners
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              /// Index
              CircleAvatar(
                radius: 12,
                backgroundColor: kAccentSuccess,
                child: Text(
                  index.toString(),
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: kSurface,
                  ),
                ),
              ),

              const SizedBox(width: 12),

              /// Thumbnail from saved image
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(roi.imagePath),
                  width: thumbSize,
                  height: thumbSize,
                  fit: BoxFit.cover,
                  // downscale for perf; avoids decoding full-res in list
                  cacheWidth: targetCacheW,
                  errorBuilder: (_, __, ___) => Container(
                    width: thumbSize,
                    height: thumbSize,
                    color: kBorder,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.broken_image_outlined,
                      color: kSurface,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              /// Date Info
              Text(
                roi.timeStamp.toLocal().toIso8601String().split('T').first,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  color: kTextPrimary,
                  fontWeight: FontWeight.normal,
                  fontSize: Constants.fontSizeXS,
                ),
              ),

              const SizedBox(width: 12),
              Container(width: 1, height: 36, color: kBorder),
              const SizedBox(width: 12),

              /// No. of Cells
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      "$detectionsCount",
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        color: kTextPrimary,
                        fontWeight: FontWeight.normal,
                        fontSize: Constants.fontSizeXS,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'cells',
                      style: TextStyle(
                        color: kTextPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              /// Icon
              const Icon(
                Icons.chevron_right,
                color: kAccentSuccess,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

List<dynamic> _safeDecodeList(String jsonStr) {
  try {
    final v = jsonDecode(jsonStr);
    return (v is List) ? v : const [];
  } catch (_) {
    return const [];
  }
}
