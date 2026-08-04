import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';
import 'auth_service.dart';

class AiChatMessage {
  final String role;
  final String content;

  AiChatMessage({required this.role, required this.content});

  Map<String, dynamic> toJson() => {'role': role, 'content': content};
}

class AiAgentResponse {
  final String message;
  final bool readyToBook;
  final Map<String, dynamic>? booking;

  AiAgentResponse({
    required this.message,
    required this.readyToBook,
    this.booking,
  });

  factory AiAgentResponse.fromJson(Map<String, dynamic> json) {
    return AiAgentResponse(
      message: json['message'] ?? "Sorry, I didn't understand that.",
      readyToBook: json['ready_to_book'] ?? false,
      booking: json['booking'],
    );
  }
}

class AiService {
 
  static Future<AiAgentResponse> sendMessage(
    String message,
    List<AiChatMessage> history,
  ) async {
    final token = await AuthService.getToken();
    final userId = await AuthService.getUserId();
    if (token == null || userId == null) throw Exception('Not logged in');

    final url = Uri.parse('${ApiConfig.aiServiceBaseUrl}/assistant/agent-chat');

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'user_id': userId,
        'message': message,
        'chat_history': history.map((m) => m.toJson()).toList(),
      }),
    ).timeout(const Duration(seconds: 30));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return AiAgentResponse.fromJson(data);
    } else {
      throw Exception('AI assistant is unavailable right now');
    }
  }
}