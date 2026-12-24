class StudentModel {
  StudentModel({
    required this.uid,
    required this.fullName,
    required this.email,
    this.university = '',
    this.department = '',
    this.degreeProgram = '',
    this.currentSemester = '',
    this.studentId = '',
    this.profilePhotoUrl = '',
    this.profileCompleted = false,
    this.gpa,
    this.cgpa,
    this.attendedClasses,
    this.totalClasses,
  });

  final String uid;
  final String fullName;
  final String email;
  final String university;
  final String department;
  final String degreeProgram;
  final String currentSemester;
  final String studentId;
  final String profilePhotoUrl;
  final bool profileCompleted;
  final double? gpa;
  final double? cgpa;
  final int? attendedClasses;
  final int? totalClasses;

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'university': university,
      'department': department,
      'degreeProgram': degreeProgram,
      'currentSemester': currentSemester,
      'studentId': studentId,
      'profilePhotoUrl': profilePhotoUrl,
      'profileCompleted': profileCompleted,
      if (gpa != null) 'gpa': gpa,
      if (cgpa != null) 'cgpa': cgpa,
      if (attendedClasses != null) 'attendedClasses': attendedClasses,
      if (totalClasses != null) 'totalClasses': totalClasses,
    };
  }

  StudentModel copyWith({
    bool replaceGrades = false,
    String? fullName,
    String? email,
    String? university,
    String? department,
    String? degreeProgram,
    String? currentSemester,
    String? studentId,
    String? profilePhotoUrl,
    bool? profileCompleted,
    double? gpa,
    double? cgpa,
    int? attendedClasses,
    int? totalClasses,
  }) {
    return StudentModel(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      university: university ?? this.university,
      department: department ?? this.department,
      degreeProgram: degreeProgram ?? this.degreeProgram,
      currentSemester: currentSemester ?? this.currentSemester,
      studentId: studentId ?? this.studentId,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      gpa: replaceGrades ? gpa : gpa ?? this.gpa,
      cgpa: replaceGrades ? cgpa : cgpa ?? this.cgpa,
      attendedClasses: attendedClasses ?? this.attendedClasses,
      totalClasses: totalClasses ?? this.totalClasses,
    );
  }

  factory StudentModel.fromMap(Map<String, dynamic> map) {
    return StudentModel(
      uid: map['uid'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      university: map['university'] as String? ?? '',
      department: map['department'] as String? ?? '',
      degreeProgram: map['degreeProgram'] as String? ?? '',
      currentSemester: map['currentSemester'] as String? ?? '',
      studentId: map['studentId'] as String? ?? '',
      profilePhotoUrl: map['profilePhotoUrl'] as String? ?? '',
      profileCompleted: map['profileCompleted'] as bool? ?? false,
      gpa: (map['gpa'] as num?)?.toDouble(),
      cgpa: (map['cgpa'] as num?)?.toDouble(),
      attendedClasses: (map['attendedClasses'] as num?)?.toInt(),
      totalClasses: (map['totalClasses'] as num?)?.toInt(),
    );
  }
}
