import 'package:flutter/material.dart';

/// Returns the reference asset image for a given cell type key.
/// Falls back to a generic placeholder if no image is found.
AssetImage cellReferenceImage(String cellType) {
  const map = {
    'artifact': 'assets/cell_reference_images/artifact.png',
    'eosinophilic_band': 'assets/cell_reference_images/eosinophilic_band.png',
    'eosinophilic_metamyelocyte': 'assets/cell_reference_images/eosinophilic_metamyelocyte.png',
    'eosinophilic_myelocyte': 'assets/cell_reference_images/eosinophilic_myelocyte.png',
    'giant_platelet': 'assets/cell_reference_images/giant_platelet.png',
    'immature_basophil': 'assets/cell_reference_images/immature_basophil.png',
    'immature_lymphocyte': 'assets/cell_reference_images/immature_lymphocyte.png',
    'immature_monocyte': 'assets/cell_reference_images/immature_monocyte.png',
    'lymphocyte': 'assets/cell_reference_images/lymphocyte.png',
    'lymphocytic_blast': 'assets/cell_reference_images/lymphocytic_blast.png',
    'megakaryocyte': 'assets/cell_reference_images/megakaryocyte.png',
    'mitosis': 'assets/cell_reference_images/mitosis.png',
    'monocyte': 'assets/cell_reference_images/monocyte.png',
    'monocytic_blast': 'assets/cell_reference_images/monocytic_blast.png',
    'myeloblast': 'assets/cell_reference_images/myeloblast.png',
    'myelocytic_blast': 'assets/cell_reference_images/myelocytic_blast.png',
    'neutrophilic_band': 'assets/cell_reference_images/neutrophilic_band.png',
    'neutrophilic_metamyelocyte': 'assets/cell_reference_images/neutrophilic_metamyelocyte.png',
    'neutrophilic_myelocyte': 'assets/cell_reference_images/neutrophilic_myelocyte.png',
    'neutrophil_extracellular_trap': 'assets/cell_reference_images/neutrophil_extracellular_trap.png',
    'not_identifiable': 'assets/cell_reference_images/not_identifiable.png',
    'orthochromatic_erythroblast': 'assets/cell_reference_images/orthochromatic_erythroblast.png',
    'polychromatic_erythroblast': 'assets/cell_reference_images/polychromatic_erythroblast.png',
    'proerythroblast_or_basophilic_erythroblast': 'assets/cell_reference_images/proerythroblast_or_basophilic_erythroblast.png',
    'promyelocyte': 'assets/cell_reference_images/promyelocyte.png',
    'pseudo_gaucher_cell': 'assets/cell_reference_images/pseudo_gaucher_cell.png',
    'smudge_cell': 'assets/cell_reference_images/smudge_cell.png',
    'spicule': 'assets/cell_reference_images/spicule.png',
    'thrombocyte': 'assets/cell_reference_images/thrombocyte.png',
    'other_cell': 'assets/cell_reference_images/other_cell.png',
    'segmented_basophil': 'assets/cell_reference_images/segmented_basophil.png',
    'segmented_eosinophil': 'assets/cell_reference_images/segmented_eosinophil.png',
    'segmented_neutrophil': 'assets/cell_reference_images/segmented_neutrophil.png',
  };

  final path = map[cellType.toLowerCase()] ?? 'assets/cell_reference_images/other_cell.png';
  return AssetImage(path);
}