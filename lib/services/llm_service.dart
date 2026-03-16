import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../utils/app_state.dart';

/// Service to communicate with the user-configured LLM API endpoint.
/// Used by both Chatbot (free-text chat) and Crops (get suggestions).
class LlmService {
  static final LlmService instance = LlmService._();
  LlmService._();

  /// Send a message to the LLM endpoint and get a response.
  /// Returns the response text, or an error message.
  Future<String> sendMessage(String userMessage) async {
    final endpoint = AppState.instance.apiEndpoint;

    if (endpoint.isEmpty) {
      return 'API endpoint not configured. Please go to Settings and paste your LLM API endpoint.';
    }

    try {
      debugPrint('🔗 LLM Endpoint: $endpoint');
      debugPrint('📩 Sending: $userMessage');

      final response = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',  // Skip ngrok's interstitial page
        },
        body: jsonEncode({
          'message': userMessage,
        }),
      ).timeout(const Duration(seconds: 120));  // LLM needs 10-20s to generate

      debugPrint('📬 Status: ${response.statusCode}');
      debugPrint('📬 Body: ${response.body.substring(0, response.body.length > 200 ? 200 : response.body.length)}');

      if (response.statusCode == 200) {
        // Try to parse JSON response
        try {
          final Map<String, dynamic> jsonResponse = jsonDecode(response.body);
          // Common response formats: {response: "..."}, {message: "..."}, {text: "..."}, {reply: "..."}
          return jsonResponse['response'] ??
              jsonResponse['message'] ??
              jsonResponse['text'] ??
              jsonResponse['reply'] ??
              jsonResponse['answer'] ??
              jsonResponse['output'] ??
              response.body;
        } catch (_) {
          // If not JSON, return raw text
          return response.body;
        }
      } else {
        return 'Server error (${response.statusCode}). Please check your API endpoint.';
      }
    } on SocketException catch (e) {
      debugPrint('❌ SocketException: $e');
      return '⚠️ Network connectivity issue. Please check your internet connection and try again.';
    } on HttpException catch (e) {
      debugPrint('❌ HttpException: $e');
      return '⚠️ Network connectivity issue. Could not reach the server.';
    } catch (e) {
      debugPrint('❌ Error: $e');
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused') ||
          e.toString().contains('Network is unreachable') ||
          e.toString().contains('timeout')) {
        return '⚠️ Network connectivity issue. Please check your internet connection and try again.';
      }
      return 'Error: ${e.toString()}';
    }
  }

  /// Send a crop suggestion request to the LLM endpoint.
  /// Returns raw response text (expected to be JSON array).
  Future<String> getCropSuggestions(String prompt) async {
    return await sendMessage(prompt);
  }
}
