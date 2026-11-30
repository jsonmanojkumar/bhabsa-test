import 'adapter/user_profile.dart';

class UserProfileDbProvider {
  static Future<UserProfile> getProfile(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return UserProfile(
      id: userId,
      name: 'Demo User',
      email: 'demo@bhabsa.com',
      mobile: '9999999999',
    );
  }
}
