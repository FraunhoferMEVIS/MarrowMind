import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:marrowmind/main.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/home/utils/providers.dart';

Future<void> onDelete({
  required int i,
  required List<XFile> capturedImages,
  required List<bool> isProcessing,
  required WidgetRef ref,
  required Set<String> cancelled,
  required void Function(VoidCallback fn) setStateFn,
}) async {
  final imgPath = capturedImages[i].path;
  final wasProcessed = !isProcessing[i];

  // stop showing that tile
  setStateFn(() {
    capturedImages.removeAt(i);
    isProcessing.removeAt(i);
  });

  if (wasProcessed) {
    ref.read(processedImagesProvider.notifier).state--;
  }

  // prevent any in-flight pipelines from finishing on this image:
  cancelled.add(imgPath);

  // delete from Isar, if it exists:
  await isar.writeTxn(() async {
    // find the roi record by its imagePath
    final roi =
        await isar.rois.filter().imagePathEqualTo(imgPath).findFirst();

    if (roi == null) {
      if (kDebugMode) {
        print('No ROI record found for path=$imgPath');
      }
      return;
    }

    // actually delete it and check the result
    final didDelete = await isar.rois.delete(roi.id);
    if (kDebugMode) {
      if (didDelete) {
        print('Deleted ROI(id=${roi.id})');
      } else {
        print('Failed to delete ROI(id=${roi.id})');
      }
    }
  });
}
