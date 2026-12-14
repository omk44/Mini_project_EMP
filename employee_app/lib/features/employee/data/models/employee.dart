import 'package:employee_app/core/utils/date_only.dart';

class Employee {
  const Employee({
    required this.id,
    this.createdByHRId,
    required this.fullName,
    required this.email,
    required this.mobileNumber,
    required this.department,
    required this.designation,
    required this.joiningDate,
    required this.isActive,
  });

  final String id;
  final String? createdByHRId;
  final String fullName;
  final String email;
  final String mobileNumber;
  final String department;
  final String designation;
  final DateTime joiningDate;
  final bool isActive;

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'] as String,
      createdByHRId: json['createdByHRId'] as String?,
      fullName: json['fullName'] as String,
      email: json['email'] as String,
      mobileNumber: json['mobileNumber'] as String,
      department: json['department'] as String,
      designation: json['designation'] as String,
      joiningDate: DateTime.parse(json['joiningDate'] as String),
      isActive: json['isActive'] as bool,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'createdByHRId': createdByHRId,
      'fullName': fullName,
      'email': email,
      'mobileNumber': mobileNumber,
      'department': department,
      'designation': designation,
      'joiningDate': formatDateOnly(joiningDate),
      'isActive': isActive,
    };
  }

  Map<String, dynamic> toCreateJson(String initialPassword) => {
    'fullName': fullName,
    'email': email,
    'mobileNumber': mobileNumber,
    'department': department,
    'designation': designation,
    'joiningDate': formatDateOnly(joiningDate),
    'isActive': isActive,
    'password': initialPassword,
  };

  Map<String, dynamic> toUpdateJson() => {
    'fullName': fullName,
    'email': email,
    'mobileNumber': mobileNumber,
    'department': department,
    'designation': designation,
    'joiningDate': formatDateOnly(joiningDate),
    'isActive': isActive,
  };

  Map<String, dynamic> toProfileUpdateJson() => {
    'fullName': fullName,
    'email': email,
    'mobileNumber': mobileNumber,
  };

  Employee copyWith({
    String? fullName,
    String? email,
    String? mobileNumber,
    String? department,
    String? designation,
    DateTime? joiningDate,
    bool? isActive,
  }) {
    return Employee(
      id: id,
      createdByHRId: createdByHRId,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      department: department ?? this.department,
      designation: designation ?? this.designation,
      joiningDate: joiningDate ?? this.joiningDate,
      isActive: isActive ?? this.isActive,
    );
  }
}
