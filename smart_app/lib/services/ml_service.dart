import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';

class MlService {
  final ObjectDetector _objectDetector;
  final TextRecognizer _textRecognizer;
  final FaceDetector _faceDetector;
  final ImageLabeler _imageLabeler;

  MlService() : 
      _objectDetector = ObjectDetector(options: ObjectDetectorOptions(mode: DetectionMode.single, classifyObjects: true, multipleObjects: true)),
      _textRecognizer = TextRecognizer(),
      _faceDetector = FaceDetector(options: FaceDetectorOptions()),
      _imageLabeler = ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.6));

  void dispose() {
    _objectDetector.close();
    _textRecognizer.close();
    _faceDetector.close();
    _imageLabeler.close();
  }

  Future<List<DetectedObject>> detectObjects(InputImage inputImage) async {
    try {
      final List<DetectedObject> objects = await _objectDetector.processImage(inputImage);
      return objects;
    } catch (e) {
      print("Error detecting objects: ${e.toString()}");
      return [];
    }
  }

  Future<String> recognizeText(InputImage inputImage) async {
    try {
      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
      if (recognizedText.text.isEmpty) return "No text found.";
      return "The text says: ${recognizedText.text}";
    } catch (e) {
      return "Error reading text: ${e.toString()}";
    }
  }

  Future<String> detectFaces(InputImage inputImage) async {
    try {
      final List<Face> faces = await _faceDetector.processImage(inputImage);
      if (faces.isEmpty) return "No faces found.";
      if (faces.length == 1) return "I see 1 person.";
      return "I see ${faces.length} people.";
    } catch (e) {
      return "Error detecting faces: ${e.toString()}";
    }
  }

  Future<String> labelImage(InputImage inputImage) async {
    try {
      final List<ImageLabel> labels = await _imageLabeler.processImage(inputImage);
      if (labels.isEmpty) return "I'm not sure what I'm looking at.";

      final labelStrings = labels.map((label) => label.label).toList();
      return "This might be: ${labelStrings.join(', ')}.";
    } catch (e) {
      return "Error labeling image: ${e.toString()}";
    }
  }
}