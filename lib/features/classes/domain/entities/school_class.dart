class SchoolClass {
  const SchoolClass({
    required this.id,
    required this.name,
    this.teacherIds = const [],
    this.studentIds = const [],
  });

  final String id;
  final String name;
  final List<String> teacherIds; // الخدام
  final List<String> studentIds; // المخدومين
}