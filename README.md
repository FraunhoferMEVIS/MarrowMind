# MarrowMind

MarrowMind is a proof-of-concept smartphone app for the automated analysis of
bone marrow smears, developed as part of the DATI pilot project of the same
name. The app captures bone marrow smear images through a microscope ocular or
from the image gallery, then detects and classifies the cells in them using a
YOLO11-based cell detector and a ResNet50-based cell classifier. Results can
be reviewed and corrected by the user, and the app generates shareable
reports and visualizations of the cell distribution. Cases can be shared
between app instances for consultation and second opinions.

> **Disclaimer:**
> 
> **The software is not qualified for the use as a medical
> product or as a part thereof.**
> 
> This is **reference / research code**, not a medical
> device, and is not published to any app store. It is distributed as source
> code only. The trained AI models are **not** included in the source-code
> publication.

## Project background

AI systems offer reliable support for decision-making in many areas of
application. Such support systems have been lacking in blood cancer
diagnostics to date. At the same time, there is an increasing lack of
personnel and time for the assessment of bone marrow samples as the basis for
leukemia diagnostics. The aim of the MarrowMind project is to improve
diagnostics by combining AI algorithms with a curated bone marrow image
dataset in an open-source smartphone app.

## Features

- Image acquisition through a microscope ocular or from the image gallery.
- On-device cell detection and classification.
- Per-patient case management with a local database.
- Manual reclassification of detected cells, with persistence.
- Smear-distribution charts and granulopoiesis-shift analysis.
- Case export/import via `.marrowmind` ZIP archives, with CSV and PDF report
  generation.
- Android share-sheet integration.
- Complete on-device processing. No network connection required.

## Prerequisites

- Flutter (see `environment.sdk` in `pubspec.yaml`; currently `^3.5.3`).
- Android SDK with NDK (the app targets Android; `compileSdk = 35`).
- A Vulkan-capable device or emulator for the ExecuTorch backends (see
  [Configuration](#configuration) below).

## Build & run

```bash
# install dependencies
flutter pub get

# (optional) regenerate Isar schema code after changing domain models
dart run build_runner build --delete-conflicting-outputs

# run on a connected device
flutter run
```

Release builds are signed with the debug keystore, which is sufficient for
local `flutter run --release` because this app is not intended for store
distribution (see `android/app/build.gradle`).

## Model weights

**Model weights are not shipped in this repository.** The app expects the
following ExecuTorch (`.pte`) model files to be present in `assets/`:

- `assets/yolo11n_best_vulkan.pte` — the YOLO11 cell detector.
- `assets/cell_classifier_vulkan.pte` — the ResNet50-based cell classifier.

The `assets/` folder declaration in `pubspec.yaml` references these files, so
the build will fail if they are absent.

## Assets

- `assets/cell_classification_labels.txt` — the ordered list of class labels
  used by the classifier. Provenance: this label set was authored by the
  project contributors for the trained classifier and is cleared for
  redistribution with the source under the project license (see below).
- `assets/cell_reference_images/` — reference cell images used to illustrate
  cell classes in the UI. Ensure you have the rights to redistribute these
  before publishing the repository.
- `assets/mevis.svg` — Fraunhofer MeVis logo shown on the disclaimer screen.
  Obtain clearance to redistribute, or remove and replace with a text
  attribution.
- `assets/mm_icon.png` — app icon.

## Configuration

### `isar_flutter_libs` fork pin

The local database uses Isar. Because upstream Isar does not ship prebuilt
Android binaries compatible with current toolchains, the project pins a fork
of `isar_flutter_libs`:

```yaml
isar_flutter_libs:
  git:
    url: https://github.com/MrLittleWhite/isar_flutter_libs.git
    ref: 59103190aa2ac03041d61ad6d127b540be079ec8
```

If `flutter pub get` fails to fetch this dependency, verify network access to
GitHub and that the pinned commit still exists in the fork.

### ExecuTorch backends (`hooks`)

`pubspec.yaml` configures the `executorch_flutter` package via a `hooks`
section to build the **xnnpack** and **vulkan** backends:

```yaml
hooks:
  user_defines:
    executorch_flutter:
      backends:
        - xnnpack
        - vulkan
```

This is advanced configuration that compiles native backends and may not build
on every contributor machine (it requires a working NDK with Vulkan
headers/toolchain). If you only need CPU inference, you can temporarily
remove `vulkan` from the list, but the bundled `.pte` models target Vulkan.

## Privacy

All patient data (images, detections, classifications, corrections) is
stored **locally** on the device in an Isar database and the app-specific
documents directory. No data is transmitted off the device. Exported
`.marrowmind` archives, CSV, and PDF files are created only when the user
explicitly shares them. Treat the sample assets and any real patient images
you add with appropriate care.

## License

Licensed under [Creative Commons Attribution-NonCommercial 4.0 International
(CC BY-NC 4.0)](./LICENSE).

You are free to share and adapt the material for non-commercial purposes,
provided you give appropriate credit. Commercial use is not permitted. See
the [LICENSE](./LICENSE) file for the full text.
