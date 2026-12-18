import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/patient/utils/generate_patient_id.dart';
import 'package:marrowmind/modules/patient/utils/submit_form.dart';
import 'package:marrowmind/modules/shared/utils/input_decoration.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class PatientCreationWidget extends StatefulWidget {
  final CameraDescription camera;

  const PatientCreationWidget({super.key, required this.camera});

  @override
  State<PatientCreationWidget> createState() => _PatientCreationWidgetState();
}

class _PatientCreationWidgetState extends State<PatientCreationWidget> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _smearController = TextEditingController();
  final _patientIdController = TextEditingController();

  String _patientId = '';

  final FocusNode _nameFocus = FocusNode();
  final FocusNode _smearFocus = FocusNode();
  final FocusNode _patientIdFocus = FocusNode(
    skipTraversal: true, // skip when pressing Enter/Tab
    canRequestFocus: false, // cannot be focused at all
  );

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() => generatePatientId(
          nameController: _nameController,
          patientIdController: _patientIdController,
        ));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _smearController.dispose();
    _patientIdController.dispose();
    _nameFocus.dispose();
    _smearFocus.dispose();
    _patientIdFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Container(
                decoration: BoxDecoration(
                  color: kSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Patient Details',
                        style: GoogleFonts.poppins(
                          fontSize: Constants.fontSizeS,
                          fontWeight: FontWeight.bold,
                          color: kTextField,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),

                      ///Patient Name
                      TextFormField(
                        controller: _nameController,
                        focusNode: _nameFocus,
                        autofocus: false,
                        decoration: inputDecoration('Patient Name'),
                        style: GoogleFonts.poppins(color: kTextField),
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (_) => _smearFocus.requestFocus(),
                        autofillHints: const[AutofillHints.name],
                        autocorrect: false,
                        enableSuggestions: false,
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                                ? 'Enter patient name'
                                : null,
                      ),
                      const SizedBox(height: 20),

                      /// Patient ID (read‑only)
                      TextFormField(
                        readOnly: true,
                        controller: _patientIdController,
                        focusNode: _patientIdFocus,
                        decoration: inputDecoration('Patient ID').copyWith(
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                        ),
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                        autofillHints: const <String>[],
                      ),
                      const SizedBox(height: 20),

                      /// Smear ID
                      TextFormField(
                        controller: _smearController,
                        focusNode: _smearFocus,
                        decoration: inputDecoration('Smear ID'),
                        style: GoogleFonts.poppins(color: kTextField),
                        textInputAction: TextInputAction.done,
                        autofillHints: const <String>[],
                        autocorrect: false,
                        enableSuggestions: false,
                        onFieldSubmitted: (_) =>
                            FocusScope.of(context).unfocus(),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                                ? 'Enter smear ID'
                                : null,
                      ),
                      const SizedBox(height: 32),

                      /// Submit Button
                      ElevatedButton(
                        onPressed: () => submitForm(
                          context: context,
                          formKey: _formKey,
                          nameController: _nameController,
                          patientIdController: _patientIdController,
                          smearController: _smearController,
                          camera: widget.camera,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kAccentSuccess,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          'Continue',
                          style: GoogleFonts.poppins(
                            fontSize: Constants.fontSizeS,
                            fontWeight: FontWeight.w600,
                            color: kSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    );
  }
}
