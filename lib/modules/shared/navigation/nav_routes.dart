import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marrowmind/main.dart';
import 'package:marrowmind/modules/patient/presentation/screens/patient_creation_screen.dart';
import 'package:marrowmind/modules/patient/presentation/screens/patient_list_screen.dart';
import 'package:marrowmind/modules/shared/navigation/data/route_flag.dart';
import 'package:marrowmind/modules/shared/presentation/screens/disclaimer_screen.dart';

class RouteConfigItem {
  final String routeId; // unique identifier for the route
  final WidgetBuilder builder; // builder function that returns the widget to display for this route
  final String label; // label or description for the route
  final RouteFlag displayFlag; // Use RouteFlag enum
  final Icon icon; // Optional icon, default is Icons.dangerous_outlined
  final Icon iconSelected; // Optional selected icon, default is Icons.dangerous

  RouteConfigItem(
    this.routeId,
    this.builder,
    this.label,
    this.displayFlag, {
    Icon? icon,
    Icon? iconSelected,
  }) : icon = icon ?? const Icon(Icons.dangerous_outlined),
  iconSelected = iconSelected ?? const Icon(Icons.dangerous);
}

// Class that manages a list of route configurations
class RouteConfig {
  final List<RouteConfigItem> configItems;

  RouteConfig(this.configItems);

  // Method to convert the list of route configurations into a Map
  // The Map's keys are route IDs, and values are the associated WidgetBuilders
  Map<String, WidgetBuilder> toIdWidgetBuilderMap() {
    var list = <String, WidgetBuilder>{};
    for (RouteConfigItem cfgItem in configItems) {
      list[cfgItem.routeId] = cfgItem.builder;
    }
    return list;
  }
}

final routes = RouteConfig([
  RouteConfigItem('/disclaimer', (context) => const DisclaimerScreen(), "MarrowMind", RouteFlag.NONE), // the app defaults to '/disclaimer' if initial route in MaterialApp is not set
  RouteConfigItem(
    '/home',
        (context) => Consumer(
      builder: (context, ref, _) {
        final camera = ref.watch(firstCameraProvider);
        return PatientListScreen(camera: camera);
      },
    ),
    "Patient List",
    RouteFlag.NONE,
  ),
  RouteConfigItem(
      '/patient_entry',
      (context) => Consumer(
        builder: (context, ref, _) {
          final camera = ref.watch(firstCameraProvider); // Access the camera
          return PatientCreationScreen(camera: camera);
        },
      ),
      "Patient Entry", RouteFlag.BOTTOM, icon: const Icon(Icons.local_hospital_outlined), iconSelected:const Icon(Icons.local_hospital)),
]);
