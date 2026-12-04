class Patient {
  final int? id;
  final String fullName;
  final String birthDate;
  final String gender;
  final String address;
  final String phone;
  final String notes;

  Patient({
    this.id,
    required this.fullName,
    required this.birthDate,
    required this.gender,
    required this.address,
    required this.phone,
    this.notes = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'fullName': fullName,
        'birthDate': birthDate,
        'gender': gender,
        'address': address,
        'phone': phone,
        'notes': notes,
      };

  factory Patient.fromMap(Map<String, dynamic> map) => Patient(
        id: map['id'],
        fullName: map['fullName'],
        birthDate: map['birthDate'],
        gender: map['gender'],
        address: map['address'],
        phone: map['phone'],
        notes: map['notes'] ?? '',
      );
}

class MedicalVisit {
  final int? id;
  final int patientId;
  final String visitDate;
  final double? weightKg;
  final double? heightCm;
  final double? headCircumferenceCm;
  final String diagnosis;
  final String labResults;
  final String radiologyNotes;
  final String treatment;
  final String followUpDate;
  final List<String> imagePaths;

  MedicalVisit({
    this.id,
    required this.patientId,
    required this.visitDate,
    this.weightKg,
    this.heightCm,
    this.headCircumferenceCm,
    required this.diagnosis,
    this.labResults = '',
    this.radiologyNotes = '',
    required this.treatment,
    this.followUpDate = '',
    this.imagePaths = const [],
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'patientId': patientId,
        'visitDate': visitDate,
        'weightKg': weightKg,
        'heightCm': heightCm,
        'headCircumferenceCm': headCircumferenceCm,
        'diagnosis': diagnosis,
        'labResults': labResults,
        'radiologyNotes': radiologyNotes,
        'treatment': treatment,
        'followUpDate': followUpDate,
        'imagePaths': imagePaths.join('|'),
      };

  factory MedicalVisit.fromMap(Map<String, dynamic> map) => MedicalVisit(
        id: map['id'],
        patientId: map['patientId'],
        visitDate: map['visitDate'],
        weightKg: map['weightKg'],
        heightCm: map['heightCm'],
        headCircumferenceCm: map['headCircumferenceCm'],
        diagnosis: map['diagnosis'],
        labResults: map['labResults'] ?? '',
        radiologyNotes: map['radiologyNotes'] ?? '',
        treatment: map['treatment'],
        followUpDate: map['followUpDate'] ?? '',
        imagePaths: (map['imagePaths'] != null && map['imagePaths'].toString().isNotEmpty)
            ? map['imagePaths'].toString().split('|')
            : [],
      );
}
