/// Conditional entry point for installing the MangaDex DNS workaround.
///
/// On native (dart:io) platforms this installs [DnsOverrideHttpOverrides]
/// globally so `*.mangadex.org` is resolved via DoH even when the ISP poisons
/// DNS. On web there is no `dart:io` and the browser handles DNS itself, so
/// the call is a no-op.
library;

export 'dns_override_stub.dart' if (dart.library.io) 'dns_override_io.dart';
