import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'mock/mock_server.dart';

class ApiException implements Exception {
  ApiException(this.status, this.message, {this.code, this.errors});

  /// HTTP status; 0 means the server could not be reached.
  final int status;
  final String message;
  final String? code;
  final Map<String, dynamic>? errors;

  bool get offline => status == 0;

  /// First validation message if any, else the general message.
  String get display {
    final first = errors?.values.whereType<List>().expand((l) => l).firstOrNull;
    return first?.toString() ?? message;
  }

  @override
  String toString() => display;
}

/// Response envelope: `{data, meta}` exactly like the Laravel API.
class ApiResponse {
  ApiResponse(this.body);
  final Map<String, dynamic> body;
  dynamic get data => body['data'];
  Map<String, dynamic> get meta => (body['meta'] as Map<String, dynamic>?) ?? const {};
  List<Map<String, dynamic>> get list => ((data as List?) ?? const []).cast<Map<String, dynamic>>();
  Map<String, dynamic> get map => (data as Map<String, dynamic>?) ?? const {};
}

/// A picked photo or document, already in memory (works on every platform).
class UploadFile {
  const UploadFile(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

/// Thin HTTP client for /api/v1. The address comes from [AppConfig.apiUrl]; demo builds have none and use the
/// in-app [MockServer], so every screen works offline with realistic Libyan sample data.
class ApiClient {
  ApiClient({required this.app, String? baseUrl}) : baseUrl = baseUrl ?? AppConfig.apiUrl;

  /// 'customer' | 'store' | 'driver' — selects the mock persona & token app.
  final String app;

  /// Only demo builds may change it at runtime (see ServerDialog).
  String baseUrl;
  String? token;
  String locale = 'ar';

  /// Called when the server rejects the token (signed out elsewhere, account suspended or deleted).
  void Function()? onUnauthorized;

  bool get isMock => baseUrl.isEmpty;

  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) => _send('GET', path, query: query);
  Future<ApiResponse> post(String path, [Map<String, dynamic>? body]) => _send('POST', path, body: body);
  Future<ApiResponse> put(String path, [Map<String, dynamic>? body]) => _send('PUT', path, body: body);
  Future<ApiResponse> delete(String path) => _send('DELETE', path);

  /// POST with files. `files` maps a form field to its files; a field ending in `[]` is sent as a list.
  Future<ApiResponse> upload(String path, {Map<String, dynamic> fields = const {}, Map<String, List<UploadFile>> files = const {}}) async {
    if (isMock) {
      return ApiResponse(await MockServer.instance.handle(app, 'POST', path, const {}, {
        ...fields,
        for (final e in files.entries) e.key.replaceAll('[]', ''): e.value,
      }));
    }
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl$path'))..headers.addAll(_headers);
    fields.forEach((k, v) {
      if (v == null || v == '') return;
      if (v is List) {
        for (var i = 0; i < v.length; i++) {
          req.fields['$k[$i]'] = '${v[i]}';
        }
      } else if (v is Map) {
        v.forEach((k2, v2) => req.fields['$k[$k2]'] = v2 is bool ? (v2 ? '1' : '0') : '$v2');
      } else {
        req.fields[k] = v is bool ? (v ? '1' : '0') : '$v';
      }
    });
    files.forEach((field, list) {
      for (final f in list) {
        req.files.add(http.MultipartFile.fromBytes(field, f.bytes, filename: f.name));
      }
    });
    return _read(() async => http.Response.fromStream(await req.send()), const Duration(seconds: 90));
  }

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Accept-Language': locale,
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<ApiResponse> _send(String method, String path, {Map<String, dynamic>? query, Map<String, dynamic>? body}) async {
    final q = <String, String>{
      for (final e in (query ?? const <String, dynamic>{}).entries)
        if (e.value != null && '${e.value}'.isNotEmpty) e.key: e.value is List ? (e.value as List).join(',') : '${e.value}',
    };

    if (isMock) {
      final res = await MockServer.instance.handle(app, method, path, q, body ?? const {});
      return ApiResponse(res);
    }

    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: q.isEmpty ? null : q);
    final headers = {..._headers, 'Content-Type': 'application/json'};
    return _read(
      () => switch (method) {
        'GET' => http.get(uri, headers: headers),
        'POST' => http.post(uri, headers: headers, body: jsonEncode(body ?? {})),
        'PUT' => http.put(uri, headers: headers, body: jsonEncode(body ?? {})),
        _ => http.delete(uri, headers: headers),
      },
      const Duration(seconds: 20),
    );
  }

  Future<ApiResponse> _read(Future<http.Response> Function() send, Duration timeout) async {
    final http.Response r;
    try {
      r = await send().timeout(timeout);
    } catch (_) {
      throw ApiException(0, locale == 'ar' ? 'تعذر الاتصال بالخادم. تحقق من الإنترنت وحاول مجدداً.' : 'Could not reach the server. Check your connection and try again.');
    }
    Map<String, dynamic> json;
    try {
      json = r.bodyBytes.isEmpty ? {} : jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      // A proxy or hosting error page instead of JSON.
      throw ApiException(r.statusCode, locale == 'ar' ? 'الخدمة غير متاحة حالياً (${r.statusCode})' : 'Service unavailable (${r.statusCode})');
    }
    if (r.statusCode >= 400) {
      if (r.statusCode == 401 && token != null) onUnauthorized?.call();
      throw ApiException(r.statusCode, (json['message'] ?? 'Error ${r.statusCode}').toString(),
          code: json['code'] as String?, errors: json['errors'] is Map<String, dynamic> ? json['errors'] as Map<String, dynamic> : null);
    }
    return ApiResponse(json);
  }
}
