import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:http/http.dart' as http;
import 'package:smart_app/services/ml_service.dart';
import 'package:smart_app/services/storage_service.dart';
import 'package:smart_app/services/tts_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:async/async.dart';
import 'package:audio_session/audio_session.dart';
import 'package:camera/camera.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:image/image.dart' as img;

enum AiMode { none, objects, text, faces, currency, labeling, findExit }

enum OperatingMode { hardware, phone }

enum DeviceConnectionState { disconnected, connecting, connected, error }

enum CameraConnectionState { disconnected, connecting, connected, error }

class DeviceProvider extends ChangeNotifier {
  // Services
  final TtsService _ttsService = TtsService();
  final MlService _mlService = MlService();
  final StorageService _storageService = StorageService();

  // State
  OperatingMode _operatingMode = OperatingMode.hardware;
  DeviceConnectionState _nodeMcuState = DeviceConnectionState.disconnected;
  CameraConnectionState _cameraState = CameraConnectionState.disconnected;
  String _headphoneStatus = "Checking...";

  CameraController? _phoneCameraController;
  bool _isPhoneCameraInitialized = false;

  AiMode _currentAiMode = AiMode.objects;
  String _aiResult = "AI is initializing...";
  Uint8List? _latestImageBytes;
  bool _isProcessingFrame = false;
  bool _isAiProcessingEnabled = true;
  bool _isSosActive = false;

  ProfileData _profileData = ProfileData();

  // Network
  WebSocketChannel? _nodeMcuChannel;
  final String _nodeMcuUrl = "ws://192.168.43.100:81";
  final String _esp32CamUrl = "http://10.121.85.108/capture";

  // Getters
  OperatingMode get operatingMode => _operatingMode;
  bool get isNodeMcuConnected =>
      _nodeMcuState == DeviceConnectionState.connected;
  bool get isCameraConnected => _cameraState == CameraConnectionState.connected;

  DeviceConnectionState get nodeMcuState => _nodeMcuState;
  CameraConnectionState get cameraState => _cameraState;
  String get headphoneStatus => _headphoneStatus;
  CameraController? get phoneCameraController => _phoneCameraController;
  bool get isPhoneCameraInitialized => _isPhoneCameraInitialized;
  AiMode get currentAiMode => _currentAiMode;
  String get aiResult => _aiResult;
  Uint8List? get latestImageBytes => _latestImageBytes;
  bool get isAiProcessingEnabled => _isAiProcessingEnabled;
  bool get isSosActive => _isSosActive;
  ProfileData get profileData => _profileData;

  Timer? _frameProcessorTimer;
  CancelableOperation? _frameProcessingOperation;

  DeviceProvider() {
    _requestPermissions();
    _initAudioSession();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    _profileData = await _storageService.loadProfile();
    notifyListeners();
  }

  Future<void> saveProfile(ProfileData profile) async {
    await _storageService.saveProfile(profile);
    _profileData = profile;
    notifyListeners();
  }

  Future<void> setOperatingMode(OperatingMode mode) async {
    if (_operatingMode == mode) return;
    _operatingMode = mode;
    await disconnectAll();
    _aiResult = "Switched to ${mode.name} mode.";
    if (mode == OperatingMode.phone) {
      await _initializePhoneCamera();
      _cameraState = CameraConnectionState.connected;
    }
    notifyListeners();
  }

  Future<void> _initializePhoneCamera() async {
    if (_isPhoneCameraInitialized) return;
    final cameras = await availableCameras();
    final firstCamera = cameras.first;

    _phoneCameraController = CameraController(
        firstCamera, ResolutionPreset.high,
        enableAudio: false);
    await _phoneCameraController!.initialize();
    _isPhoneCameraInitialized = true;
    _phoneCameraController!.startImageStream((image) {
      if (!_isProcessingFrame && _operatingMode == OperatingMode.phone) {
        _processCameraFrame(phoneImage: image);
      }
    });
    notifyListeners();
  }

  Future<void> _disposePhoneCamera() async {
    await _phoneCameraController?.stopImageStream();
    await _phoneCameraController?.dispose();
    _phoneCameraController = null;
    _isPhoneCameraInitialized = false;
  }

  Future<void> _initAudioSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());
    _headphoneStatus = "(Automatic)";
    notifyListeners();
  }

  Future<void> _requestPermissions() async {
    await [Permission.camera, Permission.sms, Permission.location].request();
  }

  void connectHardware() {
    if (operatingMode != OperatingMode.hardware) return;
    _connectNodeMCU();
    _connectEsp32Cam();
  }

  void _connectNodeMCU() {
    _nodeMcuState = DeviceConnectionState.connecting;
    notifyListeners();
    try {
      _nodeMcuChannel = WebSocketChannel.connect(Uri.parse(_nodeMcuUrl));
      _nodeMcuState = DeviceConnectionState.connected;
      notifyListeners();

      _nodeMcuChannel!.stream.listen(
        (message) {
          handleHardwareButtonPress(message);
        },
        onDone: () {
          _nodeMcuState = DeviceConnectionState.disconnected;
          notifyListeners();
        },
        onError: (error) {
          _nodeMcuState = DeviceConnectionState.error;
          notifyListeners();
        },
      );
    } catch (e) {
      _nodeMcuState = DeviceConnectionState.error;
      notifyListeners();
    }
  }

  void _connectEsp32Cam() {
    _cameraState = CameraConnectionState.connecting;
    notifyListeners();
    startFrameProcessing();
  }

  void handleHardwareButtonPress(String message) {
    if (message.startsWith("BTN:")) {
      String command = message.substring(4);
      handleButtonCommand(command);
    }
  }

  void handleButtonCommand(String command) {
    switch (command) {
      case 'T':
        _isAiProcessingEnabled = !_isAiProcessingEnabled;
        _aiResult = _isAiProcessingEnabled
            ? "AI processing enabled."
            : "AI processing paused.";
        _ttsService.speak(_aiResult);
        break;
      case 'S':
        _triggerSOS();
        break;
      case 'R':
        setAiMode(AiMode.text);
        break;
    }
    notifyListeners();
  }

  Future<void> _triggerSOS() async {
    _isSosActive = true;
    _aiResult = "SOS Activated! Getting location and preparing message...";
    _ttsService.speak(_aiResult);
    notifyListeners();

    if (operatingMode == OperatingMode.hardware) {
      sendNodeMcuCommand('S');
    }

    String emergencyNumber = _profileData.emergencyContact;
    if (emergencyNumber.isEmpty) emergencyNumber = _profileData.guardianContact;
    if (emergencyNumber.isEmpty) emergencyNumber = _profileData.doctorContact;

    if (emergencyNumber.isNotEmpty) {
      try {
        Position position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high);
        final name = _profileData.name.isNotEmpty ? _profileData.name : "I";
        final locationLink =
            "https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}";
        final message =
            "hello $name here i need help. My current location is: $locationLink";
        final uri = Uri.parse(
            'sms:$emergencyNumber?body=${Uri.encodeComponent(message)}');
        await launchUrl(uri);
      } catch (e) {
        _aiResult =
            "SOS failed: Could not get location or open SMS app. Error: $e";
        _ttsService.speak(_aiResult);
      }
    } else {
      _aiResult = "SOS failed: No emergency contact number saved in profile.";
      _ttsService.speak(_aiResult);
    }

    notifyListeners();
    Future.delayed(const Duration(seconds: 10), () {
      _isSosActive = false;
      notifyListeners();
    });
  }

  void sendNodeMcuCommand(String command) {
    if (isNodeMcuConnected) {
      _nodeMcuChannel?.sink.add(command);
    }
  }

  void setAiMode(AiMode mode) {
    _currentAiMode = mode;
    _aiResult = "Switched to ${mode.name} mode.";
    _ttsService.speak(_aiResult);
    notifyListeners();
  }

  void startFrameProcessing() {
    if (operatingMode == OperatingMode.hardware) {
      _frameProcessorTimer?.cancel();
      _frameProcessorTimer = Timer.periodic(
          const Duration(seconds: 2), (_) => _processCameraFrame());
    }
  }

  Future<void> _processCameraFrame({CameraImage? phoneImage}) async {
    if (_isProcessingFrame ||
        !_isAiProcessingEnabled ||
        _currentAiMode == AiMode.none) return;

    _isProcessingFrame = true;

    try {
      InputImage? inputImage;
      if (operatingMode == OperatingMode.hardware) {
        inputImage = await _processHardwareCameraFrame();
      } else if (operatingMode == OperatingMode.phone && phoneImage != null) {
        inputImage = _processPhoneCameraFrame(phoneImage);
      }

      if (inputImage != null) {
        notifyListeners(); // Update UI with new image if needed
        _frameProcessingOperation =
            CancelableOperation.fromFuture(_runMlModel(inputImage));
        final String result = await _frameProcessingOperation!.value;
        if (_isAiProcessingEnabled) {
          _aiResult = result;
          _ttsService.speak(result);
        }
      } else if (operatingMode == OperatingMode.hardware) {
        _aiResult = "Failed to process image.";
      }
    } catch (e) {
      _aiResult = "Error processing frame: ${e.toString()}";
      if (operatingMode == OperatingMode.hardware &&
          _cameraState == CameraConnectionState.connected) {
        _cameraState = CameraConnectionState.error;
      }
    } finally {
      _isProcessingFrame = false;
      notifyListeners();
    }
  }

  Future<InputImage?> _processHardwareCameraFrame() async {
    try {
      final response = await http
          .get(Uri.parse(_esp32CamUrl))
          .timeout(const Duration(seconds: 2));
      if (response.statusCode == 200) {
        _latestImageBytes = response.bodyBytes;
        final image = img.decodeJpg(_latestImageBytes!);
        if (image != null) {
          final pngBytes = img.encodePng(image);
          if (_cameraState != CameraConnectionState.connected) {
            _cameraState = CameraConnectionState.connected;
          }
          return InputImage.fromBytes(
            bytes: pngBytes,
            metadata: InputImageMetadata(
              size: Size(image.width.toDouble(), image.height.toDouble()),
              rotation: InputImageRotation.rotation0deg,
              format: InputImageFormat.bgra8888,
              bytesPerRow: image.width * 4,
            ),
          );
        }
      }
    } on TimeoutException {
      _aiResult = "Camera connection timed out.";
      _cameraState = CameraConnectionState.error;
    } catch (e) {
      _aiResult = "Error fetching camera image: $e";
      _cameraState = CameraConnectionState.error;
    }
    return null;
  }

  InputImage _processPhoneCameraFrame(CameraImage phoneImage) {
    final allBytes = WriteBuffer();
    for (final Plane plane in phoneImage.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(phoneImage.width.toDouble(), phoneImage.height.toDouble()),
        rotation: InputImageRotation.rotation90deg,
        format: InputImageFormat.nv21,
        bytesPerRow: phoneImage.planes[0].bytesPerRow,
      ),
    );
  }

    Future<String> _runMlModel(InputImage inputImage) async {

       switch (_currentAiMode) {

          case AiMode.objects:

            final objects = await _mlService.detectObjects(inputImage);

            if (objects.isEmpty) return "No objects detected.";

            final objectStrings = objects.map((obj) {

              if (obj.labels.isNotEmpty) {

                final label = obj.labels.first;

                return '${label.text} (${(label.confidence * 100).toStringAsFixed(0)}%)';

              }

              return 'An unknown object';

            }).toList();

            return "I see: ${objectStrings.join(', ')}.";

          case AiMode.text: return _mlService.recognizeText(inputImage);

          case AiMode.faces: return _mlService.detectFaces(inputImage);

          case AiMode.currency:

            final textResult = await _mlService.recognizeText(inputImage);

            return _parseIndianCurrency(textResult);

          case AiMode.labeling: return _mlService.labelImage(inputImage);

          case AiMode.findExit:
            final objects = await _mlService.detectObjects(inputImage);

            // Log all detected labels for debugging
            for (final obj in objects) {
              for (final label in obj.labels) {
                print('Detected object: ${label.text} with confidence ${label.confidence}');
              }
            }

            if (objects.isEmpty) return "No exits detected.";

            final exitKeywords = ['door', 'doorway', 'entrance', 'exit', 'gate', 'stairs', 'stairway', 'staircase', 'escalator', 'opening', 'window', 'hallway', 'passage', 'passageway', 'steps', 'home good'];
            final detectedExits = [];

            for (final obj in objects) {
              for (final label in obj.labels) {
                if (exitKeywords.contains(label.text.toLowerCase()) && label.confidence > 0.7) {
                  final boundingBox = obj.boundingBox;
                  final centerX = boundingBox.left + boundingBox.width / 2;
                  final imageWidth = inputImage.metadata!.size.width;
                  final clockPosition = ((centerX / imageWidth) * 12).ceil();
                  detectedExits.add("${label.text} at ${clockPosition} o'clock");
                  break; // Move to the next object after finding a relevant label
                }
              }
            }

            if (detectedExits.isEmpty) return "No exits detected.";
            return "I found: ${detectedExits.join(', ')}.";

          case AiMode.none: return Future.value("AI is idle.");

        }

    }

  String _parseIndianCurrency(String text) {
    final denominations = ['2000', '500', '200', '100', '50', '20', '10'];
    for (final denomination in denominations) {
      if (text.contains(denomination)) {
        return 'I see a $denomination Rupee note.';
      }
    }
    return 'Could not identify the banknote.';
  }

  @override
  void dispose() {
    disconnectAll();
    super.dispose();
  }

  Future<void> disconnectAll() async {
    _frameProcessorTimer?.cancel();
    await _disposePhoneCamera();
    _nodeMcuChannel?.sink.close();
    _nodeMcuState = DeviceConnectionState.disconnected;
    _cameraState = CameraConnectionState.disconnected;
    _aiResult = "System disconnected.";
    _latestImageBytes = null;
    notifyListeners();
  }
}
