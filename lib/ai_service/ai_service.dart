import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/goal_model.dart';

class AIService {
  // 1. Double check: No spaces inside these quotes!
  final String _apiKey = "AIzaSyDO74SOWVV6LccscTESIl40o7VinSqo01k"; 

  Future<String> getPigletAdvice(double allowance, List<Goal> goals) async {
    try {
      final model = GenerativeModel(model: 'gemini-1.5-flash-001', apiKey: _apiKey);      // Simple test prompt
      final content = [Content.text("Hello, say 'API is working' if you can hear me.")];
      final response = await model.generateContent(content);
      
      return response.text ?? "No response from AI.";
    } catch (e) {
      // THIS IS THE IMPORTANT PART: It returns the ACTUAL error to the screen
      return "DEBUG ERROR: ${e.toString()}"; 
    }
  }
}