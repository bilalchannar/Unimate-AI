class StudentModel {
  StudentModel({
    required this.uid,
    required this.fullName,
    required this.email,
    this.university = '',
    this.degreeProgram = '',
    this.currentSemester = '',
  });

  final String uid;
  final String fullName;
  final String email;
  final String university;
  final String degreeProgram;
  final String currentSemester;

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'university': university,
      'degreeProgram': degreeProgram,
      'currentSemester': currentSemester,
    };
  }

  factory StudentModel.fromMap(Map<String, dynamic> map) {
    return StudentModel(
      uid: map['uid'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      university: map['university'] as String? ?? '',
      degreeProgram: map['degreeProgram'] as String? ?? '',
      currentSemester: map['currentSemester'] as String? ?? '',
    );
  }
}
