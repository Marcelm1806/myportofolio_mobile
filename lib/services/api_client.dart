import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:myportofolio_mobile/config.dart';
import 'package:myportofolio_mobile/models/project.dart';
import 'package:myportofolio_mobile/models/education.dart';

class ApiException implements Exception {
  const ApiException(this.message, [this.statusCode]);
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client, String baseUrl = apiBaseUrl})
    : _client = client ?? http.Client(),
      _base = Uri.parse(baseUrl);
  final http.Client _client;
  final Uri _base;
  void close() => _client.close();

  Future<http.Response> _send(
    String path,
    int expected, {
    bool post = false,
    Map<String, dynamic>? body,
    String? token,
  }) async {
    const localHosts = {'localhost', '127.0.0.1', '10.0.2.2', '::1'};
    final localHttp = _base.scheme == 'http' && localHosts.contains(_base.host);
    if (_base.host.isEmpty ||
        _base.userInfo.isNotEmpty ||
        (_base.scheme != 'https' && !localHttp)) {
      throw const ApiException(
        'Use an HTTPS backend URL, or HTTP on the local emulator or localhost.',
      );
    }
    final uri = _base.resolve('/api/v1/$path/');
    final headers = {
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Token $token',
    };
    try {
      final response =
          await (post
                  ? _client.post(
                      uri,
                      headers: headers,
                      body: body == null ? null : jsonEncode(body),
                    )
                  : _client.get(uri, headers: headers))
              .timeout(const Duration(seconds: 15));
      if (response.statusCode == expected) return response;
      final message = switch (response.statusCode) {
        400 when path == 'auth/token' => 'Username or password is incorrect.',
        400 when path == 'education' => _educationValidation(response),
        403 when path == 'education' =>
          'Only the portfolio owner can add education records.',
        400 => 'Check the project fields and URLs, then try again.',
        401 => 'Your session is no longer valid. Please log in again.',
        403 => 'Only the portfolio owner can add projects.',
        _ =>
          'The server returned HTTP ${response.statusCode}. Please try again.',
      };
      throw ApiException(message, response.statusCode);
    } on TimeoutException {
      throw const ApiException('The server did not respond in time.');
    } on http.ClientException {
      throw const ApiException('Could not connect to the portfolio server.');
    }
  }

  T _decode<T>(http.Response response, T Function(dynamic) read) {
    try {
      return read(jsonDecode(utf8.decode(response.bodyBytes)));
    } on FormatException {
      throw const ApiException('The server returned invalid JSON.');
    } on TypeError {
      throw const ApiException(
        'The response does not match the portfolio API.',
      );
    }
  }

  String _educationValidation(http.Response response) {
    try {
      final errors = jsonDecode(utf8.decode(response.bodyBytes));
      if (errors is Map<String, dynamic>) {
        final messages = <String>[
          for (final entry in errors.entries)
            if (entry.value is List && (entry.value as List).isNotEmpty)
              '${entry.key.replaceAll('_', ' ')}: ${(entry.value as List).join(' ')}',
        ];
        if (messages.isNotEmpty) return messages.join('\n');
      }
    } on FormatException {
      /* Some proxies return an HTML error page. */
    }
    return 'Check the education fields and try again.';
  }

  Future<List<Education>> getEducation() async => _decode(
    await _send('education', 200),
    (data) => (data as List)
        .map((row) => Education.fromJson(row as Map<String, dynamic>))
        .toList(),
  );

  Future<Education> createEducation(
    Education entry, {
    required String token,
  }) async => _decode(
    await _send(
      'education',
      201,
      post: true,
      body: entry.toJson(),
      token: token,
    ),
    (data) => Education.fromJson(data as Map<String, dynamic>),
  );

  Future<List<Project>> getProjects() async => _decode(
    await _send('projects', 200),
    (data) => (data as List)
        .map((row) => Project.fromJson(row as Map<String, dynamic>))
        .toList(),
  );

  Future<Project> createProject(
    Project project, {
    required String token,
  }) async => _decode(
    await _send(
      'projects',
      201,
      post: true,
      body: project.toJson(),
      token: token,
    ),
    (data) => Project.fromJson(data as Map<String, dynamic>),
  );

  Future<String> obtainToken(String username, String password) async {
    final response = await _send(
      'auth/token',
      200,
      post: true,
      body: {'username': username, 'password': password},
    );
    final token = _decode(response, (data) => data['token'] as String);
    if (token.isEmpty) throw const ApiException('No token was returned.');
    return token;
  }

  Future<void> logout({required String token}) async {
    await _send('auth/logout', 204, post: true, token: token);
  }
}
