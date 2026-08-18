import 'dart:io';

import 'ipv4_http_overrides.dart';

/// Native implementation - installs the DoH-based DNS workaround.
void installDnsOverride() {
  HttpOverrides.global = DnsOverrideHttpOverrides();
}
