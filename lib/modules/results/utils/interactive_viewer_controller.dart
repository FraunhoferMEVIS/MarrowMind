import 'package:flutter/cupertino.dart';

/// Controller for managing InteractiveViewer transformations
class InteractiveViewerController extends ChangeNotifier {
  // notifies all listeners to trigger the reset transformation
  void reset() => notifyListeners();
}