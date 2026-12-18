import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/computer_vision/utils/bounding_box_overlay.dart';
import 'package:marrowmind/modules/home/domain/detected_object.dart';
import 'package:marrowmind/modules/home/domain/image_result.dart';
import 'package:marrowmind/modules/results/domain/class_group.dart';
import 'package:marrowmind/modules/results/domain/descriptions.dart';
import 'package:marrowmind/modules/results/presentation/widgets/class_section.dart';
import 'package:marrowmind/modules/results/utils/cell_reference_image.dart';
import 'package:marrowmind/modules/results/utils/change_class_dialog.dart';
import 'package:marrowmind/modules/results/utils/helpers.dart';
import 'package:marrowmind/modules/results/utils/interactive_viewer_controller.dart';
import 'package:marrowmind/modules/results/utils/effective_classifications.dart';
import 'package:marrowmind/modules/results/utils/fetch_corrections.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

import '../../utils/cell_class_keys.dart';
import '../../utils/persist_corrections.dart';

class ImageDetailsWidget extends StatefulWidget {
  final ImageResult result;
  final InteractiveViewerController interactiveViewerController;

  const ImageDetailsWidget({
    super.key,
    required this.result,
    required this.interactiveViewerController,
  });

  @override
  State<ImageDetailsWidget> createState() => _ImageDetailsWidgetState();
}

class _ImageDetailsWidgetState extends State<ImageDetailsWidget> {
  late final int total = widget.result.detections.length;
  late List<ClassGroup> groups;

  DetectedObject? selectedDetection;
  String? expandedClassKey;
  Set<int> selectedCellTileDetections = {};
  int? selectedThumbnailLocalIndex; // stores which thumbnail (within the currently expanded group) is selected

  // Stores the user's corrections: cell number → new class label.
  // Empty at first — only filled when the user manually changes a cell's label.
  // e.g. {1: "monocytic_blast", 3: "lymphocyte"}
  final Map<int,String> correctedClassByIndex = {};

  void onThumbnailSelection(int detectionIndex, int localIndex) {
    setState(() {
      selectedThumbnailLocalIndex = localIndex; // store the tapped thumbnail’s local index for UI highlighting
      selectedDetection = widget.result.detections[detectionIndex]; // select the corresponding bounding box on the main image
    });
  }

  void clearSelection() {
    setState(() {
      selectedDetection = null;
    });
  }

  // Groups cells by their current class label (e.g. all "monocytic_blast" together).
  // Called every time a correction is made so the UI stays in sync.
  void rebuildGroups() {
    groups = buildGroups(
      effectiveClassifications(widget.result.classifications, correctedClassByIndex), // For each detected cell, returns whichever label should currently be shown.
      widget.result.thumbnailPatches,
    );
  }

  // Renders immediately with model labels, then loads any saved corrections
  // from the database and re-renders with them applied.
  Future<void> loadCorrectionsThenBuild() async {
    rebuildGroups(); // render immediately before async work

    final roiId = widget.result.roiId;

    // Fetch corrections from Isar
    final corrections = await fetchCorrections(roiId, widget.result.classifications.length);

    if (!mounted) return;
    setState(() {
      correctedClassByIndex
        ..clear()
        ..addAll(corrections); // apply loaded corrections
      rebuildGroups(); // re-group cells with corrections now applied
    });
  }

  @override
  void initState() {
    super.initState();
    rebuildGroups();
    loadCorrectionsThenBuild();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: Column(
        children: [
          /// Image + overlay
          Expanded(
            flex: 3,
            child: Container(
              color: Colors.transparent,
              child: BoundingBoxOverlay(
                    selectedImage: widget.result.file,
                    selectedImageWidth: widget.result.width,
                    selectedImageHeight: widget.result.height,
                    detectedObjects: widget.result.detections,
                    selectedObject: selectedDetection,
                    selectedCellTile: selectedCellTileDetections,
                    interactiveViewerController: widget.interactiveViewerController,
              ),
            ),
          ),

          const SizedBox(height: 2,),

          /// Summary + grouped sections
          Expanded(
            flex: 3,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemBuilder: (ctx, idx) {
                if (idx == 0) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Total: $total cells detected • ${groups.length} classes',
                      style: GoogleFonts.poppins(
                        color: kTextPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }
                final g = groups[idx - 1];
                final description = cellDescriptions[g.key];
                return ClassSection(
                  title: g.title,
                  count: g.count,
                  percentText: '${(g.count / total * 100).toStringAsFixed(0)}%',
                  description: description,
                  thumbnails: g.indices
                      .map((i) => widget.result.thumbnailPatches[i])
                      .toList(growable: false),
                  // The thumbnails in this section represent only a subset of detections.
                  /// `localIndex` refers to the tapped thumbnail's position within this subset.
                  /// `g.indices[localIndex]` gives the corresponding index in the full detections list.
                  onThumbnailTap: (localIndex) {
                    final detectionIndex = g.indices[localIndex];
                    onThumbnailSelection(detectionIndex, localIndex);
                  },
                  referenceImage: cellReferenceImage(g.key), // g.title is the cell type key
                  onReferenceTap: () {
                    showDialog(
                      context: context,
                      builder: (_) => Dialog(
                        insetPadding: const EdgeInsets.all(16),
                        child: InteractiveViewer(
                          child: Image(image: cellReferenceImage(g.key), fit: BoxFit.contain),
                        ),
                      ),
                    );
                  },
                  /// checks if it's true/false
                  isExpanded: expandedClassKey == g.key,
                  /// tells the app which section to show or hide based on the user's tap
                  onExpansionChanged: (expanded) {
                    setState(() {
                      // If opening, set this as the active section; if closing, reset to none.
                      expandedClassKey = expanded ? g.key : null;

                      // Sync the set of highlighted indices with the currently expanded group.
                      selectedCellTileDetections = expanded ? g.indices.toSet() : {};

                      // clear the selected box when not expanded
                      selectedDetection = null;

                      // reset highlight
                      selectedThumbnailLocalIndex = null;
                    });
                  },
                  /// only pass highlight index to the currently expanded section
                  selectedThumbnailIndex: (expandedClassKey == g.key) ? selectedThumbnailLocalIndex : null,

                  /// handle long press
                  onThumbnailLongPress: (localIndex, action) async {
                    // Each group has its own local index (0, 1, 2...).
                    // Convert it to the global detection index so we know which cell this is.
                    // e.g. neutrophil group: localIndex is 1 but g.indices[1] → detectionIndex 3
                    // which is the global index
                    final detectionIndex = g.indices[localIndex];

                    /// RESET HANDLING
                    if (action == CellAction.resetClass) {
                      // Nothing to reset if this cell was never corrected.
                      if (!correctedClassByIndex.containsKey(detectionIndex)) return;

                      // Grab the original model label before removing the correction.
                      final originalLabel = extractClassKey(widget.result.classifications[detectionIndex]);

                      setState(() {
                        // Remove the correction — cell will go back to the model's original label.
                        correctedClassByIndex.remove(detectionIndex);
                        rebuildGroups(); // re-group cells with the correction removed

                        // Clear any active selection so the UI doesn't highlight a stale cell.
                        expandedClassKey = null;
                        selectedCellTileDetections = {};
                        selectedDetection = null;
                        selectedThumbnailLocalIndex = null;
                      });

                      // Save the updated corrections to the database.
                      await persistCorrections(
                        isarCellId: widget.result.roiId,
                        classifications: widget.result.classifications,
                        correctedClassByIndex: correctedClassByIndex,
                      );

                      // Inform the user the correction was removed.
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Reset to ${humanize(originalLabel)}'),
                            backgroundColor: Colors.orange,
                            duration: const Duration(milliseconds: 1000),
                          ),
                        );
                      }

                      return;
                    }

                    // Ignore any other actions except "change class".
                    if (action != CellAction.changeClass) return;

                    /// CHANGE CLASS HANDLING
                    // Use the user's correction if one exists, otherwise use the model's label.
                    // This is what gets pre-selected when the dialog opens.
                    final currentKey = correctedClassByIndex[detectionIndex] ??
                        extractClassKey(widget.result.classifications[detectionIndex]);

                    // Open the dialog and wait for the user to pick a new class.
                    final chosen = await changeClassDialog(
                      context: context,
                      currentKey: currentKey,
                      options: cellClassKeys, // all 33 possible class labels
                    );

                    // User dismissed the dialog or picked the same class — nothing to do.
                    if (chosen == null || chosen == currentKey) return;

                    setState(() {
                      // Store the new correction — this overrides the model's label for this cell.
                      correctedClassByIndex[detectionIndex] = chosen;
                      rebuildGroups(); // re-group cells with the new correction applied

                      // Clear any active selection so the UI doesn't highlight a stale cell.
                      expandedClassKey = null;
                      selectedCellTileDetections = {};
                      selectedDetection = null;
                      selectedThumbnailLocalIndex = null;
                    });

                    // Save the updated corrections to the database.
                    await persistCorrections(
                      isarCellId: widget.result.roiId,
                      classifications: widget.result.classifications,
                      correctedClassByIndex: correctedClassByIndex,
                    );

                    // Inform the user which label was applied.
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Cell reclassified as ${humanize(chosen)}'),
                          backgroundColor: kAccentSuccess,
                          duration: const Duration(milliseconds: 1000),
                        ),
                      );
                    }
                  },

                // Returns true if the user has manually corrected this cell's label.
                // Converts local index → global detection index before checking.
                isThumbnailCorrected: (localIndex) =>
                  correctedClassByIndex.containsKey(g.indices[localIndex]),

                );
              },
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemCount: groups.length + 1, // + summary row
            ),
          ),
          const SizedBox(height: 40,),
        ],
      ),
    );
  }
}
