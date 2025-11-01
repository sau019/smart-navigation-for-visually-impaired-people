# Explanation Manual: Smart Navigation System (Wi-Fi Edition)

This document provides a detailed explanation of the system architecture, component roles, and communication workflow.

## System Architecture

The system operates on a **Mobile Hotspot** model, making it fully portable. It consists of three main parts:

1.  **Mobile Hotspot (Your Phone):** The central hub of the network.
2.  **Main Controller Unit (NodeMCU):** The device for sensing and haptic feedback, connected to the hotspot.
3.  **Camera Unit (ESP32-CAM):** The image-capturing module, also connected to the hotspot.
4.  **User Interface (Flutter App):** The mobile application running on the phone that provides the hotspot.

--- 

### 1. Main Controller Unit (NodeMCU)

This is the core of the physical device. It is responsible for all real-time interaction with the user and the immediate environment.

- **Responsibilities:**
    - **Sensing:** Uses an ultrasonic sensor to measure object distance.
    - **Haptic Feedback:** Controls vibration motors to provide feedback.
    - **User Input:** Reads push buttons for user control.
- **Communication:**
    - It connects to the phone's **Wi-Fi Hotspot**.
    - It runs a **WebSocket server** on port 81.
    - It **sends** sensor data (distance) and button press events to the Flutter app over the WebSocket.
    - It **receives** motor control commands from the app over the WebSocket.


### 2. Camera Unit (ESP32-CAM)

This unit acts as a wireless eyeball for the system.

- **Responsibilities:**
    - **Image Capture:** Captures a live video feed.
    - **Web Server:** Runs a lightweight web server to stream the video.
- **Communication:**
    - It connects to the phone's **Wi-Fi Hotspot**.
    - The Flutter app connects to the camera's IP address on the hotspot network to get the video stream.


### 3. User Interface (Flutter App)

The Flutter application is the brain of the operation, running on the same phone that provides the Wi-Fi hotspot.

- **Responsibilities:**
    - **Network Hub:** The app knows the IP addresses of the NodeMCU and ESP32-CAM on its own hotspot network.
    - **Data Display:** Shows the live video feed and other data.
    - **Machine Learning:** Runs ML algorithms on the video frames.
- **Communication:**
    - It connects to the **NodeMCU via a WebSocket** to exchange sensor data and control commands.
    - It connects to the **ESP32-CAM via HTTP** to get the video stream.

--- 

## Workflow Example

1.  The user activates the Wi-Fi hotspot on their phone.
2.  The user powers on the NodeMCU and ESP32-CAM devices.
3.  Both devices automatically find and connect to the phone's hotspot.
4.  The user opens the Flutter app.
5.  The user presses "Connect to Devices". The app establishes a WebSocket connection to the NodeMCU and starts requesting frames from the ESP32-CAM.
6.  As the user walks, the NodeMCU detects an obstacle and sends a distance message (`DIST:85`) over the WebSocket. It also vibrates the appropriate motor.
7.  The user presses the "Read Mode" button.
8.  The NodeMCU sends a `BTN:R` message over the WebSocket.
9.  The app receives the message, switches its AI mode to Text Recognition, and runs an OCR model on the next video frame it receives.
10. The app uses a text-to-speech engine to read the recognized text aloud.