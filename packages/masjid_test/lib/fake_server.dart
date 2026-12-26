import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Real server answers, copied from the API collection.
Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/fixtures/$name.json').readAsStringSync())
        as Map<String, dynamic>;

/// Answers requests from a function instead of the network.
class FakeServer implements HttpClientAdapter {
  FakeServer(this.answer);

  Future<ResponseBody> Function(RequestOptions request) answer;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return answer(options);
  }

  @override
  void close({bool force = false}) {}

  static ResponseBody json(
    int status,
    Object? body, {
    Map<String, List<String>> headers = const {},
  }) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      ...headers,
    },
  );

  static ResponseBody error(
    int status,
    String message, {
    String? code,
    Object? data,
  }) => json(status, {
    'data': data,
    'status': false,
    'message': message,
    'code': status,
    'meta': [],
    'error_code': ?code,
  });
}
