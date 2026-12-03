import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../config/session.dart';

class ApiException implements Exception {
  ApiException(this.message, this.statusCode);

  final String message;
  final int statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient(this._ref);

  final Ref _ref;

  static const _timeout = Duration(seconds: 15);

  Uri _uri(String path) => Uri.parse('$kApiHost$path');

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    late http.Response res;
    try {
      res = await call().timeout(_timeout);
    } catch (e) {
      throw ApiException('Tidak dapat sambung ke pelayan. Semak sambungan anda.', 0);
    }
    if (res.statusCode >= 400) {
      String message = 'Ralat pelayan (${res.statusCode}).';
      try {
        final body = jsonDecode(utf8.decode(res.bodyBytes));
        if (body is Map && body['message'] is String) {
          message = body['message'] as String;
        } else if (body is Map && body['errors'] is Map) {
          final errors = body['errors'] as Map;
          final first = errors.values.first;
          if (first is List && first.isNotEmpty) message = first.first as String;
        }
      } catch (_) {}
      throw ApiException(message, res.statusCode);
    }
    return res;
  }

  Map<String, String> _headers({bool auth = true}) {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final token = _ref.read(authTokenProvider);
    if (auth && token != null) headers['Authorization'] = 'Bearer $token';
    return headers;
  }

  Future<Map<String, dynamic>> get(String path) async {
    final res = await _send(
      () => http.get(_uri(path), headers: _headers()),
    );
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    final res = await _send(
      () => http.post(_uri(path), headers: _headers(), body: jsonEncode(body)),
    );
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) async {
    final res = await _send(
      () => http.patch(_uri(path), headers: _headers(), body: jsonEncode(body)),
    );
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref));
