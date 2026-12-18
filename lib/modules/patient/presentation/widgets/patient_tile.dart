import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marrowmind/modules/home/presentation/screens/home_screen.dart';
import 'package:marrowmind/modules/patient/domain/patient.dart';
import 'package:marrowmind/modules/patient/utils/helpers.dart';
import 'package:marrowmind/modules/results/presentation/screens/case_management_screen.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

import '../../utils/number_of_cells.dart';

class PatientTile extends ConsumerWidget {
  final CameraDescription camera;
  final Patient patient;

  const PatientTile({Key? key, required this.camera, required this.patient}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final smear = patient.smearId.isEmpty ? '-' : patient.smearId.join(', ');
    final numberOfCells = ref.watch(patientNumberOfCellsStreamProvider(patient.patientId));

    return Card(
      // so that the slidable is of the same height with the card
      // and that there is a space btn the patient tile and the delete icon
      margin: EdgeInsets.zero,
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      color: kSurface,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: kBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => HomeScreen(
                camera: camera,
                patientId: patient.patientId,
                patientName: patient.patientName,
                smearId: patient.smearId,
              ),
            ),
          );
        },
        child: IntrinsicHeight(
          /// lets the accent fill the tile vertically
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 6, color: kAccentSuccess),

              /// content
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Row(
                    children: [
                      /// Text block
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              patient.patientName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: kBackground,
                              ),
                            ),
                            const SizedBox(height: 4),
                            DefaultTextStyle(
                              style: theme.textTheme.labelMedium!
                                  .copyWith(color: kTextSecondary),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Patient ${patient.patientId}'),
                                  Text('Smear ${smear}'),
                                  Text(timeAgo(patient.createdAt)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 12),
                      Container(width: 1, height: 36, color: kBorder),
                      const SizedBox(width: 12),

                      /// Display the number of cells for each patient
                      /// along with proper feedback
                      numberOfCells.when(
                        loading: () => const Text(
                          'Loading',
                          style: TextStyle(
                            color: kTextSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        data: (count) => Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              '$count',
                              style: const TextStyle(
                                color: kBackground,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Text(
                              'cells',
                              style: TextStyle(
                                color: kTextSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        error: (err, _) => Text(
                          'Error',
                          style: TextStyle(
                            color: kTextSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      const SizedBox(width: 4),
                      const Icon(Icons.chevron_right, color: kPlaceholder),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
