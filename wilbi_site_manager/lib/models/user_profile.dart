class UserProfile {
  final String id;
  final String fullName;
  final String role;
  final bool isActive;
  final bool mustChangePassword;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.role,
    required this.isActive,
    required this.mustChangePassword,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      fullName: map['full_name'] as String,
      role: map['role'] as String,
      isActive: map['is_active'] as bool,
      mustChangePassword: map['must_change_password'] as bool,
    );
  }

  bool get isAdmin => role == 'admin';
}
