import 'package:dio/dio.dart';

/// Fallback stub used on web (no dart:io / cronet).
HttpClientAdapter createPlatformAdapter() {
  return HttpClientAdapter();
}