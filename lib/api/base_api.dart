// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../util/channel.dart';
import '../util/global_config.dart';

part 'base_api.g.dart';

@JsonSerializable(fieldRename: .snake, createToJson: false)
class Session {
  late String sessionId;

  static Session fromJson(Map<String, dynamic> json) => _$SessionFromJson(json);
}

class NoSessionError implements Exception {}

abstract class BaseApi {
  String baseUrl = '';
  String authorization = '';
  Uri postBaseUrl = Uri();
  Uri wsBaseUrl = Uri();

  static const maxDepth = 5;
  Session? curSession;
  CancelToken cancelToken = CancelToken()..cancel();
  WebSocketChannel? curWsChannel;

  var dio = Dio(BaseOptions(
    receiveTimeout: const Duration(seconds: 15)
  ));

  static Uri normalizeBaseUrl(String newBaseUrl) {
    var url = Uri.parse(newBaseUrl);
    var isIP = false;
    if(url.host.isEmpty)
      url = Uri(host: newBaseUrl);
    if(!url.hasScheme) {
      try {
        Uri.parseIPv4Address(url.host);
        url = url.replace(scheme: 'http');
        isIP = true;
      } catch(e) {
        try {
          Uri.parseIPv6Address(url.host);
          url = url.replace(scheme: 'http');
          isIP = true;
        } catch(e) {
          url = url.replace(scheme: 'https');
        }
      }
    }
    if(!url.hasPort && isIP)
      url = url.replace(port: 7801);
    url = url.replace(path: url.path.replaceFirstMapped(RegExp(r'^(.*)/*$'), (m) => m.group(1)!));
    if(url.pathSegments.isNotEmpty && url.pathSegments.last == 'API')
      url = url.replace(pathSegments:url.pathSegments.toList()..removeLast());
    return url;
  }

  void setBaseUrl(String newBaseUrl) {
    baseUrl = normalizeBaseUrl(newBaseUrl).toString();
    postBaseUrl = .parse(baseUrl);
    postBaseUrl = postBaseUrl.replace(path: '${postBaseUrl.path}/API');
    if(postBaseUrl.isScheme('https'))
      wsBaseUrl = postBaseUrl.replace(scheme: 'wss');
    else
      wsBaseUrl = postBaseUrl.replace(scheme: 'ws');
  }

  Future<void> disconnect() async {
    cancelToken.cancel();
    await curWsChannel?.sink.close();
  }

  Uri methodToEndpoint(String method, bool isWebSocket) {
    var connTypeUrl = isWebSocket ? wsBaseUrl : postBaseUrl;
    var methodUrl = connTypeUrl.replace(path: '${connTypeUrl.path}/$method');
    return methodUrl;
  }

  void ensureNoError(Map<String, dynamic> json) {
    var errorId = (json['error_id'] as String?) ?? '';
    var error = (json['error'] as String?) ?? '';
    if(error.isNotEmpty || errorId.isNotEmpty) {
      if(errorId == 'invalid_session_id')
        throw NoSessionError();
      if(error == 'Generation session interrupted.')
        cancelToken.cancel();
      throw Exception('API Error [$errorId]: $error');
    }
  }

  Future<Map<String, dynamic>> postRaw(String method, Map<String, dynamic> payload) async {
    cancelToken = CancelToken();
    var endpoint = methodToEndpoint(method, false);
    try {
      var response = await dio.postUri<Map<String, dynamic>>(endpoint,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            ...headers()
          },
          responseType: .json
        ),
        data: payload,
        cancelToken: cancelToken
      );
      var json = response.data;
      if(json == null)
        throw Exception('Null response.');
      ensureNoError(json);
      return json;
    } catch(e) {
      print(e);
      rethrow;
    }
  }

  Stream<Map<String, dynamic>> wsRaw(String method, Map<String, dynamic> payload) async* {
    try {
      var endpoint = methodToEndpoint(method, true);
      final channel = IOWebSocketChannel.connect(
        endpoint,
        headers: headers()
      );
      curWsChannel = channel;
      await channel.ready;
      var jsonStr = jsonEncode(payload);
      channel.sink.add(jsonStr);
      await for(var msg in channel.stream) {
        var jsonStr = msg as String;
        var json = jsonDecode(jsonStr) as Map<String, dynamic>;
        ensureNoError(json);
        yield json;
      }
    } finally {
      curWsChannel = null;
    }
  }

  Future<Session> getNewSession() async {
    var json = await postRaw('GetNewSession', {});
    var session = Session.fromJson(json);
    return session;
  }

  Future<T> ensureSession<T>(Future<T> Function(String sessionId) f) async {
    try {
      var sessionId = curSession?.sessionId;
      if(sessionId == null)
        throw NoSessionError();
      var result = await f(sessionId);
      return result;
    } on NoSessionError {
      curSession = null;
      var session = await getNewSession();
      curSession = session;
      var result = await f(session.sessionId);
      return result;
    }
  }

  Future<Map<String, dynamic>> call(String method, Map<String, dynamic> payload) async {
    var json = ensureSession((sessionId) async {
      payload['session_id'] = sessionId;
      var json = await postRaw(method, payload);
      return json;
    });
    return json;
  }

  Stream<Map<String, dynamic>> wsCall(String method, Map<String, dynamic> payload) async* {
    var stream = await ensureSession((sessionId) async {
      payload['session_id'] = sessionId;
      var stream = wsRaw(method, payload);
      return stream;
    });
    yield* stream;
  }

  Map<String, String> headers() {
    var headersMap = <String, String>{};
    if(authorization.isNotEmpty)
      headersMap['Authorization'] = authorization;
    return headersMap;
  }

  Future<Uint8List> get(String url) async {
    cancelToken = CancelToken();
    try {
      var fullUrl = '$baseUrl/$url';
      var response = await dio.get<Uint8List>(fullUrl,
        options: Options(
          responseType: .bytes,
          headers: headers()
        ),
        cancelToken: cancelToken,
      );
      var bytes = response.data;
      if(bytes == null)
        throw Exception('Null response.');
      return bytes;
    } catch(e) {
      print(e);
      rethrow;
    }
  }

  Future<void> applyGlobalConfig() async {
    setBaseUrl(globalConfig.baseUrl);
    authorization = globalConfig.authorization;
    await Channel.setFlagSecure(globalConfig.flagSecure);
  }
}
