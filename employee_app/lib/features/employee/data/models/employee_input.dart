class EmployeeInput {
  const EmployeeInput({
    this.id,
    required this.fullName,
    required this.email,
    required this.mobileNumber,
    required this.department,
    required this.designation,
    required this.joiningDate,
    required this.isActive,
    this.initialPassword,
  });

  final String? id;
  final String fullName;
  final String email;
  final String mobileNumber;
  final String department;
  final String designation;
  final DateTime joiningDate;
  final bool isActive;
  final String? initialPassword;

  EmployeeInput copyWith({String? id}) => EmployeeInput(
    id: id ?? this.id,
    fullName: fullName,
    email: email,
    mobileNumber: mobileNumber,
    department: department,
    designation: designation,
    joiningDate: joiningDate,
    isActive: isActive,
    initialPassword: initialPassword,
  );
}

class EmployeeProfileInput {
  const EmployeeProfileInput({
    required this.fullName,
    required this.email,
    required this.mobileNumber,
  });

  final String fullName;
  final String email;
  final String mobileNumber;
}
