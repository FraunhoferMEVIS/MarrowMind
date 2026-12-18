import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/home/domain/image_result.dart';
import 'package:marrowmind/modules/results/presentation/widgets/image_details_widget.dart';
import 'package:marrowmind/modules/results/utils/interactive_viewer_controller.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class ImageDetailsScreen extends StatefulWidget {
  final ImageResult result;

  const ImageDetailsScreen({super.key, required this.result});

  @override
  State<ImageDetailsScreen> createState() => _ImageDetailsScreenState();
}

class _ImageDetailsScreenState extends State<ImageDetailsScreen> {
  final InteractiveViewerController interactiveViewerController = InteractiveViewerController();

  @override
  void dispose() {
    interactiveViewerController.dispose(); // must be disposed when no longer needed to prevent memory leaks
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kAppBar,
        elevation: 0,
        iconTheme: const IconThemeData(color: kTextPrimary),
        title: Text(
          'ROI',
          style: GoogleFonts.poppins(
            color: kTextPrimary,
            fontWeight: FontWeight.w600,
            fontSize: Constants.fontSizeM,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_outlined, size: 22), // custom back icon
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.fit_screen, color: Colors.white),
            onPressed: interactiveViewerController.reset, // triggers overlay reset
            tooltip: 'Reset view',
          ),
        ],
      ),
      body: ImageDetailsWidget(
        result: widget.result,
        interactiveViewerController: interactiveViewerController,
      ),
    );
  }
}
