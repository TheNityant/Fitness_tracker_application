import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiFailure implements Exception {
  final String message;
  final int? status;
  const ApiFailure(this.message, [this.status]);
  @override
  String toString() => message;
}

class FitnessApi {
  static const configuredBase = String.fromEnvironment('API_BASE_URL');
  final String base;
  final http.Client client;
  String? token;
  FitnessApi({String? base, http.Client? client})
    : base = (base ?? configuredBase).replaceAll(RegExp(r'/+$'), ''),
      client = client ?? http.Client();
  bool get enabled => base.isNotEmpty;
  Future<dynamic> request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    try {
      final request = http.Request(method, Uri.parse('$base$path'))
        ..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final replyTimeout =
          method == 'POST' &&
              ['/companion', '/crew/messages'].contains(path.split('?').first)
          ? const Duration(seconds: 35)
          : method == 'GET'
          ? const Duration(seconds: 65)
          : const Duration(seconds: 15);
      final response = await http.Response.fromStream(
        await client.send(request).timeout(replyTimeout),
      ).timeout(replyTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        String message =
            'Request failed (${response.statusCode}). Your saved progress is unchanged.';
        try {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          message = (data['detail'] ?? data['message'] ?? message).toString();
        } catch (_) {
          /* A proxy can return HTML instead of JSON. */
        }
        throw ApiFailure(message, response.statusCode);
      }
      return response.body.isEmpty ? null : jsonDecode(response.body);
    } on ApiFailure {
      rethrow;
    } catch (_) {
      throw const ApiFailure(
        'Could not reach the server. Check your connection and retry.',
      );
    }
  }

  void close() => client.close();
}
