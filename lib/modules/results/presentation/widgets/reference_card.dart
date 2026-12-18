import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ReferenceCard extends StatelessWidget {
  final ImageProvider<Object>? image;
  final VoidCallback? onTap;

  const ReferenceCard({
    required this.image,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(10);

    return SizedBox(
      width: 60,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onTap,
            child: ClipRRect(
              borderRadius: borderRadius,
              child: AspectRatio(
                aspectRatio: 1,
                child: image != null
                    ? Image(image: image!, fit: BoxFit.cover)
                    : Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceVariant,
                          borderRadius: borderRadius,
                          border: Border.all(color: Colors.grey.shade400),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.photo,
                                  size: 28, color: Colors.grey),
                              const SizedBox(height: 6),
                              Text(
                                'Reference',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
