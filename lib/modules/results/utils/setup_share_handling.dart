import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:marrowmind/modules/results/utils/handle_shared_media.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

StreamSubscription<List<SharedMediaFile>> setupShareHandling(
    GlobalKey<NavigatorState> navigatorKey) {
  // 1. Stream while app is running: listens continuously for new shared media
  // received while the application is already open and running in the background.
  final subscription =
      ReceiveSharingIntent.instance.getMediaStream().listen((files) {
    final context = navigatorKey.currentContext;
    if (context == null) return;
    if (kDebugMode) {
      debugPrint('getMediaStream: received ${files.length} files');
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = navigatorKey.currentContext;
      if (context == null) {
        if (kDebugMode) {
          debugPrint('getMediaStream: no context yet, dropping event');
        }
        return;
      }
      // Since the stream must be non-async, call the async handler without 'await'.
      // Dart's event loop will handle the Future in the background.
      handleSharedMedia(files, context);
    });
  }, onError: (err) {
    if (kDebugMode) {
      debugPrint("getMediaStream error: $err");
    }
  });

  // 2. Initial media when app is launched from share: Checks for media that
  // caused the application to launch
  ReceiveSharingIntent.instance.getInitialMedia().then((files) async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final context = navigatorKey.currentContext;
      if (context == null) return;

      await handleSharedMedia(files, context);
      // only reset after initial handling to clear the intent/launch data
      // otherwise the same case can be imported multiple times
      await ReceiveSharingIntent.instance.reset();
    });
  }).catchError((err) {
    if (kDebugMode) {
      debugPrint("getInitialMedia error: $err");
    }
  });

  return subscription;
}
