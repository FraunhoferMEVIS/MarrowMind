import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/home/utils/alert_dialog.dart';
import 'package:marrowmind/modules/home/utils/providers.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class ImageTile extends ConsumerWidget {
  //final VoidCallback onTap; // feature not needed atm
  final File imageFile;
  final int index;
  final bool processing;
  final VoidCallback onDelete;

  const ImageTile({
    super.key,
    //required this.onTap,
    required this.imageFile,
    required this.index,
    required this.processing,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const sizedBox = SizedBox(width: 12);
    /// subscribe to these providers;
    // ref.watch(...) makes this widget rebuild when the provider value changes.
    final progress = ref.watch(imageProgressProvider(imageFile.path));
    final status = ref.watch(imageStatusProvider(imageFile.path));

    return GestureDetector(
      //onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 8,
        ),
        child: Container(
          width: double.infinity,
          child: Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: kAccentSuccess,
                child: Text(
                  '$index',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: kSurface,
                  ),
                ),
              ),
              sizedBox,
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  imageFile,
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                ),
              ),
              sizedBox,
              /// ...[] spread operator, used inside a list/collection
              // spread all the elements of this inner list to the parent list
              if (processing) ...[
                Text(
                  status,
                  style: GoogleFonts.poppins(
                    fontSize: Constants.fontSizeXS,
                    color: kPlaceholder,
                  ),
                ),
                sizedBox,
                SizedBox(
                  child: Text(
                    progress,
                    style: GoogleFonts.poppins(
                      fontSize: Constants.fontSizeXS,
                      color: kAccentSuccess,
                    ),
                  ),
                ),
                sizedBox,
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    color: kAccentSuccess,
                    strokeWidth: 2.5, // slightly thinner to match icon feel
                  ),
                ),
              ] else
                ...[
                  Text(
                    "Complete ",
                    style: GoogleFonts.poppins(
                      fontSize: Constants.fontSizeXS,
                      color: kPlaceholder,
                    ),
                  ),
                  sizedBox,
                  Icon(
                    Icons.check,
                    color: kAccentSuccess,
                    size: 24,
                  ),
                ],
              Spacer(),
              IconButton(
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 22,
                  ),
                  color: Colors.white,
                  onPressed: () =>
                      showDialog<String>(
                        context: context,
                        builder:
                            (BuildContext context) =>
                            buildAlertDialog(context, onDelete),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
