class UserModel {
  final int? userId;
  final String username;
  final String password;
  final String role;

  UserModel({
    this.userId,
    required this.username,
    required this.password,
    this.role = 'Admin',
  });

  Map<String, dynamic> toMap() {
    return {
      if (userId != null) 'user_id': userId,
      'username': username,
      'password': password,
      'role': role,
    };
  }
  
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return  UserModel(
      userId: map['user_id'] as int?,
      username: map['username'] as String,
      password: map['password'] as String,
      role: (map['role'] as String?) ?? 'Admin',
    );
  }

  UserModel copyWith({
    int? userId,
    String? username,
    String? password,
    String? role,
  }) {
    return UserModel(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      password: password ?? this.password,
      role: role ?? this.role,
    );
  }
}