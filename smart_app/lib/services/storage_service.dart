
import 'package:shared_preferences/shared_preferences.dart';

class ProfileData {
  final String name;
  final String emergencyContact;
  final String guardianContact;
  final String doctorContact;

  ProfileData({
    this.name = '',
    this.emergencyContact = '',
    this.guardianContact = '',
    this.doctorContact = '',
  });
}

class StorageService {
  static const _nameKey = 'profile_name';
  static const _emergencyKey = 'profile_emergency';
  static const _guardianKey = 'profile_guardian';
  static const _doctorKey = 'profile_doctor';

  Future<void> saveProfile(ProfileData profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, profile.name);
    await prefs.setString(_emergencyKey, profile.emergencyContact);
    await prefs.setString(_guardianKey, profile.guardianContact);
    await prefs.setString(_doctorKey, profile.doctorContact);
  }

  Future<ProfileData> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    return ProfileData(
      name: prefs.getString(_nameKey) ?? '',
      emergencyContact: prefs.getString(_emergencyKey) ?? '',
      guardianContact: prefs.getString(_guardianKey) ?? '',
      doctorContact: prefs.getString(_doctorKey) ?? '',
    );
  }
}
