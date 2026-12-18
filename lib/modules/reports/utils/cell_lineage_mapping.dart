// ---------------------------------------------------------------------------
// Mapping: exact cell-type string (lowercase) → lineage
// ---------------------------------------------------------------------------

import 'cell_lineage.dart';

const Map<String, CellLineage> cellLineageMapping = {
  // ── granulopoiesis ────────────────────────────────────────────────────────
  'myeloblast':                             CellLineage.granulopoiesis,
  'myelocytic_blast':                       CellLineage.granulopoiesis,
  'promyelocyte':                           CellLineage.granulopoiesis,

  // Neutrophilic branch
  'neutrophilic_myelocyte':                 CellLineage.granulopoiesis,
  'neutrophilic_metamyelocyte':             CellLineage.granulopoiesis,
  'neutrophilic_band':                      CellLineage.granulopoiesis,
  'segmented_neutrophil':                   CellLineage.granulopoiesis,
  'neutrophil_extracellular_trap':          CellLineage.granulopoiesis,

  // Eosinophilic branch
  'eosinophilic_myelocyte':                 CellLineage.granulopoiesis,
  'eosinophilic_metamyelocyte':             CellLineage.granulopoiesis,
  'eosinophilic_band':                      CellLineage.granulopoiesis,
  'segmented_eosinophil':                   CellLineage.granulopoiesis,

  // Basophilic branch
  'immature_basophil':                      CellLineage.granulopoiesis,
  'segmented_basophil':                     CellLineage.granulopoiesis,

  // ── Erythropoiesis ────────────────────────────────────────────────────────
  'proerythroblast_or_basophilic_erythroblast': CellLineage.erythropoiesis,
  'polychromatic_erythroblast':             CellLineage.erythropoiesis,
  'orthochromatic_erythroblast':            CellLineage.erythropoiesis,

  // ── lymphopoiesis ─────────────────────────────────────────────────────────
  'lymphocytic_blast':                      CellLineage.lymphopoiesis,
  'immature_lymphocyte':                    CellLineage.lymphopoiesis,
  'lymphocyte':                             CellLineage.lymphopoiesis,
  'smudge_cell':                            CellLineage.lymphopoiesis, // degraded lymphocyte

  // ── thrombopoiesis ──────────────────────────────────────────────────────
  'megakaryocyte':                          CellLineage.thrombopoiesis,
  'giant_platelet':                         CellLineage.thrombopoiesis,
  'thrombocyte':                            CellLineage.thrombopoiesis,

  // ── monopoiesis ───────────────────────────────────────────────────────────
  'monocytic_blast':                        CellLineage.monopoiesis,
  'immature_monocyte':                      CellLineage.monopoiesis,
  'monocyte':                               CellLineage.monopoiesis,

  // ── Other / non-classifiable ─────────────────────────────────────────────
  'artifact':                               CellLineage.other,
  'mitosis':                                CellLineage.other,
  'not_identifiable':                       CellLineage.other,
  'other_cell':                             CellLineage.other,
  'pseudo_gaucher_cell':                    CellLineage.other,
  'spicule':                                CellLineage.other,
};

/// Returns the [CellLineage] for a cell-type string (case-insensitive).
CellLineage lineageOf(String cellType) {
  final normalizedCellType = cellType.toLowerCase();
  return cellLineageMapping[normalizedCellType] ?? CellLineage.other;
}
