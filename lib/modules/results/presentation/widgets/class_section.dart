import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/results/presentation/widgets/count_pill.dart';
import 'package:marrowmind/modules/results/presentation/widgets/reference_card.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

import '../../utils/on_long_press_bottom_sheet.dart';

enum CellAction {
  changeClass,
  resetClass,
}

/// A single class section: "Myeloblast — 10 (32%)" + description + thumbnails
/// Now with a reference image card on the right.
class ClassSection extends StatelessWidget {
  final String title;
  final int count;
  final String percentText;
  final String? description;
  final List<Uint8List> thumbnails;
  final void Function(int index)? onThumbnailTap;

  /// Optional reference image shown on the right (asset/network/memory).
  final ImageProvider<Object>? referenceImage;

  /// Optional: tap to open the reference in a viewer.
  final VoidCallback? onReferenceTap;

  final bool isExpanded;
  final ValueChanged<bool>? onExpansionChanged;

  final int? selectedThumbnailIndex;

  final void Function(int localIndex, CellAction action)? onThumbnailLongPress;

  /// takes a cell index and returns true or false
  final bool Function(int index)? isThumbnailCorrected;

  const ClassSection({
    super.key,
    required this.title,
    required this.count,
    required this.percentText,
    required this.description,
    required this.thumbnails,
    this.referenceImage,
    this.onReferenceTap,
    this.onThumbnailTap,
    required this.isExpanded,
    this.onExpansionChanged,
    this.selectedThumbnailIndex,
    this.onThumbnailLongPress,
    this.isThumbnailCorrected,
  });

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      // ExpansionTile manages its own expansion state.
      // Using a unique key forces Flutter to discard the old tile and build a new one,
      // allowing `initiallyExpanded` to take effect on state changes.
      key: ValueKey('${title}_$isExpanded'),
      // Specifies if the list tile is initially expanded
      initiallyExpanded: isExpanded,
      // Called when the tile expands or collapses
      onExpansionChanged: onExpansionChanged,
      title: Row(
        children: [
          /// title
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.poppins(
                color: kTextPrimary,
                fontWeight: FontWeight.w400,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          CountPill(text: '$count ($percentText)'),
        ],
      ),

      /// subtitle
      subtitle: (description == null || description!.isEmpty)
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      description ?? '',
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      softWrap: true,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 52,
                    child: ReferenceCard(
                      image: referenceImage,
                      // function reference
                      onTap: onReferenceTap,
                    ),
                  ),
                ],
              )),
      childrenPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        SizedBox(
          height: 100,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              /// Thumbnails (scrollable, takes remaining space)
              Expanded(
                child: ListView.separated(
                    // preserve horizontal scroll even across rebuilds
                    key: PageStorageKey('thumbs_$title'),
                    scrollDirection: Axis.horizontal,
                    itemCount: thumbnails.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (ctx, index) {
                      // true if this thumbnail is the one that should be highlighted
                      final isSelected = selectedThumbnailIndex == index;

                      return GestureDetector(
                        /// anonymous function
                        onTap: () => onThumbnailTap?.call(index),

                        /// handle long press functionality
                        onLongPress: () async {
                          final action = await onLongPressBottomSheet(context);

                          if (action == null) return;
                          onThumbnailLongPress?.call(index, action);
                        },

                        /// each thumbnail
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              // draw border for selected thumbnail
                              color: isSelected
                                  ? Colors.yellow
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.memory(
                                  thumbnails[index],
                                  width: 100,
                                  height: 100,
                                  fit: BoxFit.cover,
                                ),
                              ),

                              /// ?. "only does this if it's not null".
                              /// call(index) is to invoke a function that's stored in a variable.
                              /// when true it creates creates the visual indicator
                              if (isThumbnailCorrected?.call(index) == true)
                                Positioned(
                                  top: 2,
                                  right: 2,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.black.withOpacity(0.6),
                                    ),
                                    child: const Icon(
                                      Icons.person_outlined,
                                      size: 10,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
              ),
            ],
          ),
        ),
        const SizedBox(
          height: 12,
        ),
      ],
    );
  }
}
