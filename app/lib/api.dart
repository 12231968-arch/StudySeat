import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

typedef Data = Map<String, dynamic>;
List<Data> items(dynamic value) => List<Data>.from(value ?? []);

class Api {
  static const preset = String.fromEnvironment('API_URL');
  final storage = const FlutterSecureStorage();
  String url = preset;
  String? token;
  void Function()? onExpired;

  Future<void> restore() async {
    url = preset.isEmpty ? await storage.read(key: 'host') ?? '' : preset;
    if (url.isNotEmpty) token = await storage.read(key: 'token:$url');
  }

  Future<void> connect(String address) async {
    url = address.trim();
    final data = await call('health');
    if (data['app'] != 'StudySeat' || data['status'] != 'online') {
      throw 'This address is not a StudySeat API.';
    }
    await storage.write(key: 'host', value: url);
  }

  Future<void> remember(String value) async {
    await storage.write(key: 'token:$url', value: value);
    token = value;
  }

  Future<void> clearSession() async {
    token = null;
    await storage.delete(key: 'token:$url');
  }

  Future<Data> call(String action, [Data? body]) async {
    final base = Uri.tryParse(url);
    if (base == null ||
        base.scheme != 'https' ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment ||
        base.host == 'localhost' ||
        base.host == '127.0.0.1') {
      throw 'Enter the full HTTPS address of the hosted PHP file.';
    }
    final uri = base.replace(queryParameters: {'action': action});
    final request = http.Request(body == null ? 'GET' : 'POST', uri);
    request.followRedirects = false;
    request.headers['Accept'] = 'application/json';
    final sentToken = token;
    if (sentToken != null) request.headers['X-Session-Token'] = sentToken;
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    try {
      const timeout = Duration(seconds: 20);
      final stream = await request.send().timeout(timeout);
      final response = await http.Response.fromStream(stream).timeout(timeout);
      if (response.statusCode == 401 &&
          sentToken != null &&
          sentToken == token) {
        await clearSession();
        onExpired?.call();
        throw 'Session expired. Please sign in again.';
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Data) throw const FormatException();
      if (response.statusCode != 200 || data.containsKey('error')) {
        throw data['error'] ?? 'Server error. Please try again.';
      }
      return data;
    } on TimeoutException {
      throw 'The server took too long. Refresh before trying again.';
    } on http.ClientException {
      throw 'Could not reach the server. Check your internet connection and API address.';
    } on FormatException {
      throw 'Expected JSON from the PHP file. Check your API address and hosting setup.';
    }
  }
}

String explain(Object error) => error is String
    ? error
    : 'Something went wrong. Check your setup and try again.';
