import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Captures a widget as a PNG image using its [GlobalKey].
/// The widget must be wrapped in a [RepaintBoundary] for this to work.
/// Returns null if the widget isn't mounted or hasn't rendered yet.
Future<Uint8List?> captureChartAsPng(GlobalKey chartKey) async {

  // findRenderObject() locates the widget's render object in the tree
  final boundary = chartKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;

  if (boundary == null) return null; // widget not ready or not in the tree

  final image = await boundary.toImage(pixelRatio: 3.0); // 3x for sharp output on high-density screens
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png); // convert to PNG bytes

  return byteData?.buffer.asUint8List(); // return as raw bytes, or null (?.) if conversion failed
}