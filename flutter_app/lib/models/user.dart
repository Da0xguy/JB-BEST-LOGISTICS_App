enum UserRole { customer, rider, staff, admin }

class User {
  const User({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.phone,
    this.mustChangePassword = false,
  });

  final String id;
  final String email;
  final String name;
  final String? phone;
  final UserRole role;
  final bool mustChangePassword;

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: '${json['id'] ?? ''}',
        email: '${json['email'] ?? ''}',
        name: '${json['name'] ?? ''}',
        phone: json['phone'] as String?,
        role: roleFrom(json['role']),
        mustChangePassword: json['mustChangePassword'] == true,
      );

  static UserRole roleFrom(Object? value) => switch (value) {
        'rider' => UserRole.rider,
        'warehouse' || 'warehouse_staff' => UserRole.staff,
        'admin' => UserRole.admin,
        _ => UserRole.customer,
      };
}
