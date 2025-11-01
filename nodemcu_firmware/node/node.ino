// NodeMCU ESP-12E Firmware (Definitive Final Version)

// --- LIBRARY INCLUDES ---
// This code requires the "WebSockets" library by Markus Sattler, version 2.3.7.
#include <ESP8266WiFi.h>
#include <WebSocketsServer.h>

// --- PREPROCESSOR CHECK ---
#ifndef ESP8266
#error This code is designed for ESP8266 only. Please select a NodeMCU or ESP8266 board in the Arduino IDE.
#endif

// ===============================================================
//                       HARDWARE PIN DEFINITIONS
// ===============================================================
#define TRIGGER_PIN D1
#define ECHO_PIN    D2
#define LEFT_MOTOR_PIN   D5
#define RIGHT_MOTOR_PIN  D6
#define STOP_MOTOR_PIN   D7
#define TOGGLE_BUTTON_PIN D3
#define SOS_BUTTON_PIN    D4
#define READ_MODE_BUTTON_PIN D8

// ===============================================================
//                       WI-FI & WEBSOCKET CONFIG
// ===============================================================
const char* ssid = "hotspot";
const char* password = "000000000";

WebSocketsServer webSocket = WebSocketsServer(81);

// ===============================================================
//                       GLOBAL VARIABLES
// ===============================================================
bool systemActive = true;
long lastDistanceCheck = 0;
long lastDebounceTime = 0;
long debounceDelay = 500;

// ===============================================================
//                       WEBSOCKET EVENT HANDLER
// ===============================================================
void onWebSocketEvent(uint8_t num, WStype_t type, uint8_t * payload, size_t length) {
  switch (type) {
    case WStype_DISCONNECTED:
      Serial.printf("[%u] Disconnected!\n", num);
      break;
    case WStype_CONNECTED:
      {
        IPAddress ip = webSocket.remoteIP(num);
        Serial.printf("[%u] Connected from %d.%d.%d.%d url: %s\n", num, ip[0], ip[1], ip[2], ip[3], payload);
      }
      break;
    case WStype_TEXT:
      Serial.printf("[%u] Received text: %s\n", num, payload);
      if (length > 0) {
        digitalWrite(LEFT_MOTOR_PIN, LOW);
        digitalWrite(RIGHT_MOTOR_PIN, LOW);
        digitalWrite(STOP_MOTOR_PIN, LOW);
        switch (payload[0]) {
          case 'L': digitalWrite(LEFT_MOTOR_PIN, HIGH); break;
          case 'R': digitalWrite(RIGHT_MOTOR_PIN, HIGH); break;
          case 'S': digitalWrite(STOP_MOTOR_PIN, HIGH); break;
          case 'O': break;
        }
      }
      break;
  }
}

// ===============================================================
//                       CORE SENSOR/BUTTON FUNCTIONS
// ===============================================================

long getDistanceCm() {
  digitalWrite(TRIGGER_PIN, LOW);
  delayMicroseconds(2);
  digitalWrite(TRIGGER_PIN, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIGGER_PIN, LOW);
  long duration = pulseIn(ECHO_PIN, HIGH);
  return duration * 0.0343 / 2;
}

void checkButtons() {
    if ((millis() - lastDebounceTime) > debounceDelay) {
        String message = "";
        if (digitalRead(TOGGLE_BUTTON_PIN) == LOW) {
            systemActive = !systemActive;
            Serial.print("System Active: "); Serial.println(systemActive);
            if (!systemActive) {
                 digitalWrite(LEFT_MOTOR_PIN, LOW);
                 digitalWrite(RIGHT_MOTOR_PIN, LOW);
                 digitalWrite(STOP_MOTOR_PIN, LOW);
            }
            message = "BTN:T";
            lastDebounceTime = millis();
        } 
        else if (digitalRead(SOS_BUTTON_PIN) == LOW) {
            Serial.println("SOS Button Pressed");
            digitalWrite(STOP_MOTOR_PIN, HIGH); delay(1000); digitalWrite(STOP_MOTOR_PIN, LOW);
            message = "BTN:S";
            lastDebounceTime = millis();
        } 
        else if (digitalRead(READ_MODE_BUTTON_PIN) == LOW) {
            Serial.println("Read Mode Button Pressed");
            message = "BTN:R";
            lastDebounceTime = millis();
        }

        if (message != "") {
          webSocket.broadcastTXT(message);
        }
    }
}

// ===============================================================
//                           SETUP
// ===============================================================
void setup() {
    Serial.begin(115200);
    Serial.println("Starting Smart Cane Firmware (Final Version)...");

    pinMode(TRIGGER_PIN, OUTPUT);
    pinMode(ECHO_PIN, INPUT);
    pinMode(LEFT_MOTOR_PIN, OUTPUT);
    pinMode(RIGHT_MOTOR_PIN, OUTPUT);
    pinMode(STOP_MOTOR_PIN, OUTPUT);
    pinMode(TOGGLE_BUTTON_PIN, INPUT_PULLUP);
    pinMode(SOS_BUTTON_PIN, INPUT_PULLUP);
    pinMode(READ_MODE_BUTTON_PIN, INPUT_PULLUP);

    WiFi.begin(ssid, password);
    Serial.print("Connecting to Wi-Fi...");
    while (WiFi.status() != WL_CONNECTED) {
      delay(500);
      Serial.print(".");
    }
    Serial.println("\nConnected!");
    Serial.print("IP Address: ");
    Serial.println(WiFi.localIP());

    webSocket.begin();
    webSocket.onEvent(onWebSocketEvent);
    Serial.println("WebSocket server started at port 81.");
}

// ===============================================================
//                           LOOP
// ===============================================================
void loop() {
    webSocket.loop();
    checkButtons();

    if (systemActive) {
        if (millis() - lastDistanceCheck > 200) {
            long distance = getDistanceCm();
            String message = "DIST:" + String(distance);
            webSocket.broadcastTXT(message);
            
            if (distance < 50 && distance > 0) {
                digitalWrite(STOP_MOTOR_PIN, HIGH);
                digitalWrite(LEFT_MOTOR_PIN, LOW);
                digitalWrite(RIGHT_MOTOR_PIN, LOW);
            } else {
                digitalWrite(STOP_MOTOR_PIN, LOW);
            }
            
            lastDistanceCheck = millis();
        }
    }
    delay(50);
}
