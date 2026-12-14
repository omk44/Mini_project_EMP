class Employee {
  final int id;
  final String name;

  Employee(this.id, this.name);

  // Convert JSON Map into Employee object
  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      json['id'],
      json['name'],
    );
  }

  // Convert Employee object into JSON Map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }
}