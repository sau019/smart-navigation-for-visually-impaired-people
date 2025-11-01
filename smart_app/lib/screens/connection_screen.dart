import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_app/providers/device_provider.dart';
import 'package:smart_app/screens/home_screen.dart';

class ConnectionScreen extends StatelessWidget {
  const ConnectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deviceProvider = Provider.of<DeviceProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Operating Mode'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            // --- New Mode Selector using standard buttons ---
            Row(
              children: [
                _buildModeButton(context, OperatingMode.hardware),
                const SizedBox(width: 10),
                _buildModeButton(context, OperatingMode.phone),
              ],
            ),
            const Divider(height: 40, color: Colors.grey),
            // --- Conditional UI based on selected mode ---
            if (deviceProvider.operatingMode == OperatingMode.hardware)
              const HardwareConnectionView()
            else
              const PhoneModeView(),
          ],
        ),
      ),
    );
  }

  Widget _buildModeButton(BuildContext context, OperatingMode mode) {
    final deviceProvider = Provider.of<DeviceProvider>(context);
    final isSelected = deviceProvider.operatingMode == mode;

    return Expanded(
      child: OutlinedButton.icon(
        icon: Icon(mode == OperatingMode.hardware ? Icons.developer_board : Icons.smartphone),
        label: Text(mode == OperatingMode.hardware ? 'Hardware' : 'Phone'),
        style: OutlinedButton.styleFrom(
          foregroundColor: isSelected ? Colors.white : Colors.grey,
          backgroundColor: isSelected ? Colors.teal : Colors.transparent,
          side: BorderSide(color: isSelected ? Colors.teal : Colors.grey),
          padding: const EdgeInsets.symmetric(vertical: 15),
        ),
        onPressed: () => deviceProvider.setOperatingMode(mode),
      ),
    );
  }
}

class HardwareConnectionView extends StatelessWidget {
  const HardwareConnectionView({super.key});

  String _nodeMcuStatusText(DeviceConnectionState state) {
    switch (state) {
      case DeviceConnectionState.connected:
        return "Connected";
      case DeviceConnectionState.connecting:
        return "Connecting...";
      case DeviceConnectionState.disconnected:
        return "Disconnected";
      case DeviceConnectionState.error:
        return "Error";
    }
  }

  String _cameraStatusText(CameraConnectionState state) {
    switch (state) {
      case CameraConnectionState.connected:
        return "Connected";
      case CameraConnectionState.connecting:
        return "Connecting...";
      case CameraConnectionState.disconnected:
        return "Disconnected";
      case CameraConnectionState.error:
        return "Error";
    }
  }

  @override
  Widget build(BuildContext context) {
    final deviceProvider = Provider.of<DeviceProvider>(context);
    return Column(
      children: [
        const Text(
          "Connect to external hardware.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: Colors.white70),
        ),
        const SizedBox(height: 20),
        _buildConnectionCard(
          title: 'NodeMCU Controller',
          status: _nodeMcuStatusText(deviceProvider.nodeMcuState),
          nodeMcuState: deviceProvider.nodeMcuState,
          cameraState: deviceProvider.cameraState,
          isConnected: deviceProvider.isNodeMcuConnected,
          icon: Icons.developer_board,
        ),
        const SizedBox(height: 20),
        _buildConnectionCard(
          title: 'ESP32 Camera',
          status: _cameraStatusText(deviceProvider.cameraState),
          nodeMcuState: deviceProvider.nodeMcuState,
          cameraState: deviceProvider.cameraState,
          isConnected: deviceProvider.isCameraConnected,
          icon: Icons.camera_alt,
        ),
        const SizedBox(height: 40),
        ElevatedButton.icon(
          icon: const Icon(Icons.wifi_tethering),
          label: const Text('Connect to Hardware'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.teal,
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
            textStyle: const TextStyle(fontSize: 18),
          ),
          onPressed: () => deviceProvider.connectHardware(),
        ),
      ],
    );
  }
}

class PhoneModeView extends StatelessWidget {
  const PhoneModeView({super.key});

  @override
  Widget build(BuildContext context) {
    final deviceProvider = Provider.of<DeviceProvider>(context);
    return Column(
      children: [
        const Text(
          "Use the phone's camera and sensors as an emergency fallback.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: Colors.white70),
        ),
        const SizedBox(height: 20),
        _buildConnectionCard(
          title: 'Phone Camera',
          status: deviceProvider.isPhoneCameraInitialized ? "Ready" : "Not Initialized",
          nodeMcuState: DeviceConnectionState.disconnected,
          cameraState: deviceProvider.isPhoneCameraInitialized ? CameraConnectionState.connected : CameraConnectionState.disconnected,
          isConnected: deviceProvider.isPhoneCameraInitialized,
          icon: Icons.smartphone,
        ),
        const SizedBox(height: 40),
        ElevatedButton.icon(
          icon: const Icon(Icons.play_arrow),
          label: const Text('Start Phone Mode'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueAccent,
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
            textStyle: const TextStyle(fontSize: 18),
          ),
          onPressed: () {
            Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
          },
        ),
      ],
    );
  }
}

Widget _buildConnectionCard({
  required String title,
  required String status,
  required DeviceConnectionState nodeMcuState,
  required CameraConnectionState cameraState,
  required bool isConnected,
  required IconData icon,
}) {
  Color statusColor;
  IconData statusIcon;

  if (title == 'NodeMCU Controller') {
    switch (nodeMcuState) {
      case DeviceConnectionState.connected:
        statusColor = Colors.greenAccent;
        statusIcon = Icons.check_circle;
        break;
      case DeviceConnectionState.connecting:
        statusColor = Colors.orangeAccent;
        statusIcon = Icons.sync;
        break;
      case DeviceConnectionState.disconnected:
        statusColor = Colors.grey;
        statusIcon = Icons.cancel;
        break;
      case DeviceConnectionState.error:
        statusColor = Colors.redAccent;
        statusIcon = Icons.error;
        break;
    }
  } else {
    switch (cameraState) {
      case CameraConnectionState.connected:
        statusColor = Colors.greenAccent;
        statusIcon = Icons.check_circle;
        break;
      case CameraConnectionState.connecting:
        statusColor = Colors.orangeAccent;
        statusIcon = Icons.sync;
        break;
      case CameraConnectionState.disconnected:
        statusColor = Colors.grey;
        statusIcon = Icons.cancel;
        break;
      case CameraConnectionState.error:
        statusColor = Colors.redAccent;
        statusIcon = Icons.error;
        break;
    }
  }

  return Card(
    color: Colors.grey[900],
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 24),
              const SizedBox(width: 10),
              Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                statusIcon,
                color: statusColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(status, style: const TextStyle(fontSize: 16)),
            ],
          ),
        ],
      ),
    ),
  );
}