class JoinRequest {
  const JoinRequest({
    required this.classId,
    required this.className,
    required this.studentId,
    required this.studentName,
    this.studentPhone,
  });

  final String classId;
  final String className;
  final String studentId;
  final String studentName;
  final String? studentPhone;
}
