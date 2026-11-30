class UserProfile {
  UserProfile({
    this.id = '',
    this.name = 'Demo User',
    this.email = 'demo@bhabsa.com',
    this.mobile = '9999999999',
    this.photoUrl,
  });

  final String id;
  final String name;
  final String email;
  final String mobile;
  final String? photoUrl;

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? 'Demo User',
      email: map['email']?.toString() ?? 'demo@bhabsa.com',
      mobile: map['mobile']?.toString() ?? '9999999999',
      photoUrl: map['photoUrl']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'mobile': mobile,
      'photoUrl': photoUrl,
    };
  }
}
