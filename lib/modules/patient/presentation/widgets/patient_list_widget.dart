import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:marrowmind/modules/patient/domain/patient.dart';
import 'package:marrowmind/modules/patient/presentation/screens/patient_creation_screen.dart';
import 'package:marrowmind/modules/patient/presentation/widgets/patient_tile.dart';
import 'package:marrowmind/modules/patient/presentation/widgets/empty_view.dart';
import 'package:marrowmind/modules/patient/presentation/widgets/new_case_button.dart';
import 'package:marrowmind/modules/patient/utils/delete_patient.dart';
import 'package:marrowmind/modules/patient/utils/providers.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class PatientListWidget extends ConsumerStatefulWidget {
  final CameraDescription camera;

  const PatientListWidget({super.key, required this.camera});

  @override
  ConsumerState<PatientListWidget> createState() => _PatientListWidgetState();
}

class _PatientListWidgetState extends ConsumerState<PatientListWidget> {
  @override
  Widget build(BuildContext context) {
    final patients = ref.watch(patientsStreamProvider);

    return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NewCaseButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      PatientCreationScreen(camera: widget.camera),
                ),
              ),
            ),
            const SizedBox(height: 16),

            /// content depending on patients
            Expanded(
              child: patients.when(
                data: (patients) => patients.isEmpty
                    ? const EmptyView()
                    : ListView.separated(
                        itemCount: patients.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final patient = patients[i];
                          return Slidable(
                            key: ValueKey(patient.id), // keep slidable state stable
                            closeOnScroll: true,
                            endActionPane: ActionPane(
                              motion: const DrawerMotion(),
                              extentRatio: 0.25, // width of the actions
                              children: [
                                SlidableAction(
                                  onPressed: (ctx) async {
                                    await deletePatient(context, ref, patient);
                                  },
                                  autoClose: true,
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                  icon: Icons.delete_outline,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(right: 1.0),
                              child: PatientTile(
                                camera: widget.camera,
                                patient: patient,
                              ),
                            ),
                          );
                        },
                      ),
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (e, _) => Center(
                  child: Text('Error: $e'),
                ),
              ),
            ),
          ],
        ),
    );
  }
}
