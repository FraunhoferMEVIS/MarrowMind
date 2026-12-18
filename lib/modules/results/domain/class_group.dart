class ClassGroup {
  final String key; // e.g., "myeloblast"
  final String title; // label for display
  final List<int> indices; // indices into patches/labels
  int get count => indices.length;

  ClassGroup({
    required this.key,
    required this.title,
    required this.indices,
  });
}
