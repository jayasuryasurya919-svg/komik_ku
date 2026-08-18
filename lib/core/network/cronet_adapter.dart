import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cronet_http/cronet_http.dart' as cronet;
import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;

/// Bridges [cronet_http]'s `CronetClient` (Chromium network stack, the same
/// one used by Chrome on Android) into Dio, so that API calls behave exactly
/// like the phone's browser.
class CronetDioAdapter implements HttpClientAdapter {
  final http.Client _client;

  CronetDioAdapter(this._client);

  factory CronetDioAdapter.withEngine() {
    final engine = cronet.CronetEngine.build(
      cacheMode: cronet.CacheMode.memory,
      cacheMaxSize: 4 * 1024 * 1024,
      userAgent: 'KomikKu/1.0 (Flutter app)',
      enableHttp2: true,
      enableQuic: true,
      enableBrotli: true,
    );
    final client =
        cronet.CronetClient.fromCronetEngine(engine, closeEngine: true);
    return CronetDioAdapter(client);
  }

  @override
  void close({bool force = false}) {
    _client.close();
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final request = http.Request(options.method, options.uri);
    request.headers.addAll(
      options.headers.map((key, value) => MapEntry(key, value.toString())),
    );

    if (requestStream != null) {
      final builder = BytesBuilder();
      await requestStream.forEach(builder.add);
      request.bodyBytes = builder.takeBytes();
    } else if (options.data != null) {
      final data = options.data;
      if (data is String) {
        request.body = data;
      } else if (data is List<int>) {
        request.bodyBytes = data;
      } else {
        request.headers.putIfAbsent('content-type', () => 'application/json');
        request.bodyBytes = utf8.encode(jsonEncode(data));
      }
    }

    final timeout = options.receiveTimeout ?? options.sendTimeout;
    final response = await _client
        .send(request)
        .timeout(timeout ?? const Duration(seconds: 45));

    final headers = <String, List<String>>{};
    response.headers.forEach((key, value) => headers[key] = [value]);

    return ResponseBody(
      response.stream.map((chunk) => chunk is Uint8List
          ? chunk
          : Uint8List.fromList(chunk)),
      response.statusCode,
      statusMessage: response.reasonPhrase,
      headers: headers,
    );
  }
}