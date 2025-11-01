
# Smart Navigation System for the Visually Impaired

This project is a smart navigation and object recognition system designed to assist visually impaired individuals. It combines hardware sensors and a mobile application to provide real-time feedback about the user's surroundings.

## Key Features

- **Obstacle Detection:** An ultrasonic sensor detects nearby objects and provides haptic (vibration) feedback to the user.
- **Visual Recognition:** An ESP32-CAM captures images of the environment, which are processed by a machine learning model in the companion Flutter application.
- **Interactive Control:** The user can control the device using physical push buttons.
- **Mobile Interface:** A Flutter application provides a user interface for viewing camera feeds and receiving information.

## Core Components

1.  **NodeMCU (ESP8266):** The main controller that manages the ultrasonic sensor, vibration motors, and push buttons. It connects to a mobile Wi-Fi hotspot and communicates with the Flutter app via WebSockets.

2.  **ESP32-CAM:** An independent camera module that connects to the same mobile hotspot to stream video to the Flutter application for analysis.

3.  **Flutter Application:** The mobile app that serves as the central user interface, displaying video, running ML algorithms, and communicating with the hardware.

