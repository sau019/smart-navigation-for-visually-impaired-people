
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_app/providers/device_provider.dart';
import 'package:smart_app/services/storage_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _emergencyController;
  late final TextEditingController _guardianController;
  late final TextEditingController _doctorController;

  @override
  void initState() {
    super.initState();
    final deviceProvider = Provider.of<DeviceProvider>(context, listen: false);
    final profile = deviceProvider.profileData;
    _nameController = TextEditingController(text: profile.name);
    _emergencyController = TextEditingController(text: profile.emergencyContact);
    _guardianController = TextEditingController(text: profile.guardianContact);
    _doctorController = TextEditingController(text: profile.doctorContact);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emergencyController.dispose();
    _guardianController.dispose();
    _doctorController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    final deviceProvider = Provider.of<DeviceProvider>(context, listen: false);
    final newProfile = ProfileData(
      name: _nameController.text,
      emergencyContact: _emergencyController.text,
      guardianContact: _guardianController.text,
      doctorContact: _doctorController.text,
    );
    deviceProvider.saveProfile(newProfile);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile Saved!'), backgroundColor: Colors.green),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTextField(_nameController, 'Your Name', Icons.person),
            const SizedBox(height: 20),
            _buildTextField(_emergencyController, 'Emergency Contact Number', Icons.contact_emergency, keyboardType: TextInputType.phone),
            const SizedBox(height: 20),
            _buildTextField(_guardianController, 'Guardian Contact Number', Icons.family_restroom, keyboardType: TextInputType.phone),
            const SizedBox(height: 20),
            _buildTextField(_doctorController, 'Doctor Contact Number', Icons.medical_services, keyboardType: TextInputType.phone),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Save Profile'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                padding: const EdgeInsets.symmetric(vertical: 15),
                textStyle: const TextStyle(fontSize: 18),
              ),
              onPressed: _saveProfile,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {TextInputType keyboardType = TextInputType.text}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: Icon(icon, color: Colors.tealAccent),
        enabledBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: Colors.grey),
        ),
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: Colors.tealAccent),
        ),
      ),
    );
  }
}
