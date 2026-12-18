import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/patient/domain/patient.dart';
import 'package:marrowmind/modules/patient/presentation/screens/patient_list_screen.dart';
import 'package:marrowmind/modules/results/utils/setup_share_handling.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';
import 'package:path_provider/path_provider.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import 'modules/shared/navigation/nav_routes.dart';

late final Isar isar;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Obtain the list of available cameras on the device
  final cameras = await availableCameras();
  final firstCamera = cameras.first; // Get the first camera
  final directory = await getApplicationSupportDirectory();
  isar = await Isar.open(
    /// pass all schemas in a single list
    [PatientSchema, RoiSchema],
    directory: directory.path,
    inspector: true,
  );

  runApp(
    // Provide the camera to the app using Riverpod's ProviderScope
    ProviderScope(
      overrides: [
        firstCameraProvider.overrideWithValue(firstCamera),
      ],
      child: const MyApp(),
    ),
  );
}

// Riverpod provider for the camera
final firstCameraProvider = Provider<CameraDescription>((ref) {
  throw UnimplementedError('Camera should be passed via overrides');
});


class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  late final StreamSubscription<List<SharedMediaFile>>? mediaSubscription;
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    mediaSubscription = setupShareHandling(navigatorKey);
  }

  @override
  void dispose() {
    mediaSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'MarrowMind',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: kBackground),
        useMaterial3: true,
      ),
       initialRoute: '/disclaimer',
       routes: routes.toIdWidgetBuilderMap(),
      home: Consumer(
        builder: (context, ref, _) {
          final camera = ref.watch(firstCameraProvider); // Access the camera
          //return HomeScreen(camera: camera);
          return PatientListScreen(camera: camera);
        },
      ),
    );
  }
}
