/// The parts of a child's page.
enum ChildTab {
  summary('الملخص'),
  attendance('الحضور'),
  recitations('التسميع'),
  exams('الاختبارات'),
  points('النقاط');

  const ChildTab(this.label);
  final String label;

  static ChildTab named(String? name) => values.asNameMap()[name] ?? summary;
}
