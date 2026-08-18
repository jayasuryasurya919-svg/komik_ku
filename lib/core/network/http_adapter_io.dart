import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// Returns the Dio [HttpClientAdapter] for the current platform.
///
/// Always uses the `dart:io` based [IOHttpClientAdapter] so that the global
/// [DnsOverrideHttpOverrides] (installed in `main.dart`) actually takes
/// effect. Cronet was previously used on Android because it mimics the
/// phone's browser, but its own stock does its own DNS resolution and
/// therefore *bypasses* our DNS override. That let the ISP's poisoned DNS
/// resolve `*.mangadex.org` to the government block page, making every API
/// call hang and time out. `dart:io` respects `HttpOverrides.global`, so the
/// direct-to-real-IP workaround applies here.
HttpClientAdapter createPlatformAdapter() {
  return IOHttpClientAdapter();
}
