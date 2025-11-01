import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_app/providers/device_provider.dart';
import 'package:smart_app/screens/connection_screen.dart';
import 'package:smart_app/screens/home_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => DeviceProvider(),
      child: MaterialApp(
        title: 'Smart Navigation System',
        theme: ThemeData(
          brightness: Brightness.dark,
          primarySwatch: Colors.teal,
          scaffoldBackgroundColor: Colors.black,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.black,
            elevation: 0,
          ),
        ),
        home: const InitialScreen(),
      ),
    );
  }
}

class InitialScreen extends StatelessWidget {
  const InitialScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DeviceProvider>(
      builder: (context, deviceProvider, child) {
        // If in hardware mode and both devices are already connected, go to home.
        if (deviceProvider.operatingMode == OperatingMode.hardware &&
            deviceProvider.isNodeMcuConnected &&
            deviceProvider.isCameraConnected) {
          return const HomeScreen();
        }
        // In all other cases, show the ConnectionScreen to let the user choose.
        return const ConnectionScreen();
      },
    );
  }
}