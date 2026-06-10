class AppUser {
  final String uid;
  final String phone;
  final String name;
  final String role; // customer, driver, admin
  final String address;

  AppUser({
    required this.uid,
    required this.phone,
    required this.name,
    required this.role,
    required this.address,
  });

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    return AppUser(
      uid: uid,
      phone: data['phone'] ?? '',
      name: data['name'] ?? '',
      role: data['role'] ?? 'customer',
      address: data['address'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'phone': phone,
      'name': name,
      'role': role,
      'address': address,
    };
  }
}
