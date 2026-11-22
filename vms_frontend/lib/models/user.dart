class AuthUser {
  final String username;
  final String token;

  AuthUser({required this.username, required this.token});

  factory AuthUser.fromJson(Map<String, dynamic> json, {String fallbackUsername = ''}) {
    return AuthUser(
      username: json['username']?.toString() ?? fallbackUsername,
      token: json['token']?.toString() ?? '',
    );
  }
}
