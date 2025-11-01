import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_app/providers/device_provider.dart';
import 'package:smart_app/screens/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  @override
  Widget build(BuildContext context) {
    final deviceProvider = Provider.of<DeviceProvider>(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.person),
          tooltip: 'User Profile',
          onPressed: () {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
          },
        ),
        title: const Text('Smart Vision'),
        actions: [
          IconButton(
            tooltip: 'Disconnect System',
            icon: const Icon(Icons.power_settings_new),
            onPressed: () {
              deviceProvider.disconnectAll();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // --- Camera View ---
          Expanded(
            flex: 3,
            child: Container(
              color: Colors.black,
              width: double.infinity,
              child: Consumer<DeviceProvider>(
                builder: (context, provider, child) {
                  if (provider.operatingMode == OperatingMode.phone) {
                    // Phone Camera View
                    if (!provider.isPhoneCameraInitialized || provider.phoneCameraController == null) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return CameraPreview(provider.phoneCameraController!);
                  } else {
                    // ESP32 Camera View
                    final imageBytes = provider.latestImageBytes;
                    if (imageBytes == null) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 10),
                            Text('Connecting to camera...'),
                          ],
                        ),
                      );
                    }
                    return Image.memory(
                      imageBytes,
                      gaplessPlayback: true, // Reduces flicker
                      fit: BoxFit.contain,
                    );
                  }
                },
              ),
            ),
          ),
          // --- Information Panel ---
          Expanded(
            flex: 2,
            child: Container(
              width: double.infinity,
              color: Colors.grey[900],
              padding: const EdgeInsets.all(16.0),
              child: Consumer<DeviceProvider>(
                builder: (context, provider, child) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SYSTEM STATUS',
                        style: TextStyle(color: Colors.tealAccent, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                      const SizedBox(height: 10),
                      const _PhoneModeControls(),
                      const Divider(color: Colors.grey, height: 30),
                      const Text(
                        'AI ASSISTANT',
                        style: TextStyle(color: Colors.tealAccent, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Text(
                            provider.aiResult,
                            style: const TextStyle(fontSize: 18, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: _buildFabMenu(context),
    );
  }


  Widget _buildFabMenu(BuildContext context) {
    final deviceProvider = Provider.of<DeviceProvider>(context, listen: false);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        FloatingActionButton(
          heroTag: 'btn_find_exit',
          onPressed: () => deviceProvider.setAiMode(AiMode.findExit),
          tooltip: 'Find Exit',
          backgroundColor: deviceProvider.currentAiMode == AiMode.findExit ? Colors.blue : Colors.grey[700],
          child: const Icon(Icons.exit_to_app),
        ),
        const SizedBox(height: 8),
        FloatingActionButton(
          heroTag: 'btn_labeling',
          onPressed: () => deviceProvider.setAiMode(AiMode.labeling),
          tooltip: 'Image Labeling (More Accurate)',
          backgroundColor: deviceProvider.currentAiMode == AiMode.labeling ? Colors.teal : Colors.grey[700],
          child: const Icon(Icons.label),
        ),
        const SizedBox(height: 8),
        FloatingActionButton(
          heroTag: 'btn_objects',
          onPressed: () => deviceProvider.setAiMode(AiMode.objects),
          tooltip: 'Object Locator', // Renamed for clarity
          mini: true,
          backgroundColor: deviceProvider.currentAiMode == AiMode.objects ? Colors.teal : Colors.grey[700],
          child: const Icon(Icons.category),
        ),
        const SizedBox(height: 8),
        FloatingActionButton(
          heroTag: 'btn_text',
          onPressed: () => deviceProvider.setAiMode(AiMode.text),
          tooltip: 'Text Recognition',
          mini: true,
          backgroundColor: deviceProvider.currentAiMode == AiMode.text ? Colors.teal : Colors.grey[700],
          child: const Icon(Icons.text_fields),
        ),
        const SizedBox(height: 8),
        FloatingActionButton(
          heroTag: 'btn_faces',
          onPressed: () => deviceProvider.setAiMode(AiMode.faces),
          tooltip: 'Face Detection',
          mini: true,
          backgroundColor: deviceProvider.currentAiMode == AiMode.faces ? Colors.teal : Colors.grey[700],
          child: const Icon(Icons.face),
        ),
        const SizedBox(height: 8),
        FloatingActionButton(
          heroTag: 'btn_currency',
          onPressed: () => deviceProvider.setAiMode(AiMode.currency),
          tooltip: 'Currency Identifier (INR)',
          mini: true,
          backgroundColor: deviceProvider.currentAiMode == AiMode.currency ? Colors.teal : Colors.grey[700],
          child: const Icon(Icons.currency_rupee),
        ),
      ],
    );
  }
}

class _PhoneModeControls extends StatelessWidget {
  const _PhoneModeControls({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DeviceProvider>(
      builder: (context, deviceProvider, child) {
        if (deviceProvider.operatingMode != OperatingMode.phone) {
          return const SizedBox.shrink(); // Show nothing if not in phone mode
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildControlButton(
                context,
                icon: Icons.sos,
                label: 'SOS',
                onPressed: () => deviceProvider.handleButtonCommand('S'),
              ),
              _buildControlButton(
                context,
                icon: deviceProvider.isAiProcessingEnabled ? Icons.pause_circle : Icons.play_circle,
                label: 'AI',
                onPressed: () => deviceProvider.handleButtonCommand('T'),
              ),
              _buildControlButton(
                context,
                icon: Icons.text_fields,
                label: 'Read Text',
                onPressed: () => deviceProvider.handleButtonCommand('R'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildControlButton(BuildContext context, {required IconData icon, required String label, required VoidCallback onPressed}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(icon, color: Colors.white, size: 30),
          onPressed: onPressed,
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ],
    );
  }
}