class EmployeeInput {
  const EmployeeInput({
    required this.fullName,
    required this.email,
    required this.mobileNumber,
    required this.department,
    required this.designation,
    required this.joiningDate,
    required this.isActive,
  });

  final String fullName;
  final String email;
  final String mobileNumber;
  final String department;
  final String designation;
  final DateTime joiningDate;
  final bool isActive;
}
