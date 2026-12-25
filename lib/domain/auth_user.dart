enum AuthProviderType {
  google('Google'),
  guest('Guest (Offline)');

  const AuthProviderType(this.label);
  final String label;

  static AuthProviderType fromName(String? value) {
    return AuthProviderType.values.firstWhere(
      (p) => p.name == value,
      orElse: () => AuthProviderType.guest,
    );
  }
}

class AuthUser {
  const AuthUser({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.provider,
    this.isLocalOnly = true,
  });

  final String uid;
  final String displayName;
  final String email;
  final AuthProviderType provider;

  /// True when signed in with the local free-tier session adapter (before
  /// Firebase Auth cloud project credentials are attached).
  final bool isLocalOnly;

  bool get isGoogle => provider == AuthProviderType.google;

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'provider': provider.name,
        'isLocalOnly': isLocalOnly,
      };

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        uid: json['uid'] as String,
        displayName: json['displayName'] as String,
        email: (json['email'] as String?) ?? '',
        provider: AuthProviderType.fromName(json['provider'] as String?),
        isLocalOnly: (json['isLocalOnly'] as bool?) ?? true,
      );
}
