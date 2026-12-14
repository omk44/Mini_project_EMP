class HR {
  const HR({
    required this.id,
    required this.fullName,
    required this.email,
    required this.mobileNumber,
  });

  final String id;
  final String fullName;
  final String email;
  final String mobileNumber;

  factory HR.fromJson(Map<String, dynamic> json) => HR(
    id: json['id'] as String,
    fullName: json['fullName'] as String,
    email: json['email'] as String,
    mobileNumber: json['mobileNumber'] as String,
  );

  Map<String, dynamic> toJson() => {
    'fullName': fullName,
    'email': email,
    'mobileNumber': mobileNumber,
  };
}
