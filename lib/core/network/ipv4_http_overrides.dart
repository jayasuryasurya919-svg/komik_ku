import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Overrides how [HttpClient] (including Dio's) connects, to work around
/// ISPs that return poisoned/unreachable DNS answers for MangaDex domains
/// (the phone's system DNS resolved `api.mangadex.org` to an IP that cannot
/// be reached, while browsers succeed because they use DNS-over-HTTPS).
///
/// For any `*.mangadex.org` host we resolve the real address via
/// DNS-over-HTTPS (Cloudflare's `1.1.1.1` resolver, contacted directly by IP
/// so the lookup itself never touches the system/ISP DNS) and cache it
/// briefly. A short hardcoded fallback list is only used if the DoH lookup
/// itself fails outright. We connect to the resolved IP but keep the
/// original hostname for the TLS handshake (SNI + cert validation). Other
/// hosts use the normal system DNS, preferring IPv4.
///
/// IMPORTANT: once a custom [HttpClient.connectionFactory] is set, Dart's
/// HttpClient stops automatically upgrading the connection to TLS for
/// `https://` requests - that only happens in its default (no factory) path.
/// So every socket this class hands back for an https:// request MUST be
/// manually wrapped with [SecureSocket.secure] using the *original* hostname
/// (for SNI + certificate validation), even though the TCP connection itself
/// was made to a resolved IP. Skipping this sends a plaintext HTTP request
/// to a TLS port, which Cloudflare (and most servers) reject outright.
class DnsOverrideHttpOverrides extends HttpOverrides {
  // Last-resort only: used if the DoH lookup below can't complete at all.
  // Cloudflare rotates the edge IPs behind MangaDex, so this list is not
  // guaranteed to stay valid - it exists purely to avoid a hard failure.
  static const List<String> _fallbackIps = [
    '104.21.235.45',
    '172.67.187.20',
  ];

  static const _cacheTtl = Duration(minutes: 10);
  static final Map<String, _CachedIps> _cache = {};

  static bool _isMangaDexHost(String host) {
    // Covers both the API (api.mangadex.org / *.mangadex.org) and the image
    // CDN, which is served from rotating subdomains of *.mangadex.network.
    return host == 'mangadex.org' ||
        host.endsWith('.mangadex.org') ||
        host == 'mangadex.network' ||
        host.endsWith('.mangadex.network');
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.findProxy = (_) => 'DIRECT';
    client.connectionFactory = (uri, proxyHost, proxyPort) =>
        _connect(uri, context);
    return client;
  }

  Future<ConnectionTask<Socket>> _connect(
    Uri uri,
    SecurityContext? context,
  ) async {
    final host = uri.host;
    final port = uri.hasPort
        ? uri.port
        : (uri.isScheme('https') ? 443 : 80);
    final isSecure = uri.isScheme('https');

    final candidates = <String>[];
    if (_isMangaDexHost(host)) {
      candidates.addAll(await _resolveViaDoh(host));
    } else {
      try {
        final addresses = await InternetAddress.lookup(
          host,
          type: InternetAddressType.IPv4,
        );
        candidates.addAll(addresses.map((a) => a.address));
      } catch (_) {}
    }

    if (candidates.isEmpty) {
      throw SocketException('Tidak ada alamat untuk $host');
    }

    Object? lastError;
    for (final ip in candidates) {
      try {
        final rawSocket = await Socket.connect(
          InternetAddress(ip),
          port,
          timeout: const Duration(seconds: 10),
        );

        if (!isSecure) {
          final f = Future<Socket>.value(rawSocket);
          return ConnectionTask.fromSocket(f, () => rawSocket.destroy());
        }

        // Upgrade to TLS ourselves - see class doc for why this is
        // required whenever a custom connectionFactory is in play. We use
        // the *original* hostname (not the IP) so SNI and certificate
        // hostname validation both work correctly against the real cert.
        final secureSocket = await SecureSocket.secure(
          rawSocket,
          host: host,
          context: context,
        );
        final f = Future<Socket>.value(secureSocket);
        return ConnectionTask.fromSocket(f, () => secureSocket.destroy());
      } catch (e) {
        lastError = e;
      }
    }

    throw SocketException(
      'Gagal menghubungi $host',
      osError: lastError is SocketException ? lastError.osError : null,
    );
  }

  /// Resolves [host] using Cloudflare's DNS-over-HTTPS endpoint, connecting
  /// to `1.1.1.1` by raw IP so the DoH request itself never depends on
  /// (potentially poisoned) system DNS.
  Future<List<String>> _resolveViaDoh(String host) async {
    final cached = _cache[host];
    if (cached != null && DateTime.now().isBefore(cached.expiresAt)) {
      return cached.ips;
    }

    try {
      // Plain TCP connect to Cloudflare's DoH edge, then manually TLS-wrap
      // it (same reasoning as _connect above: a custom connectionFactory
      // disables HttpClient's automatic TLS upgrade).
      final rawSocket = await Socket.connect(
        InternetAddress('1.1.1.1'),
        443,
        timeout: const Duration(seconds: 6),
      );
      final secureSocket = await SecureSocket.secure(
        rawSocket,
        host: 'cloudflare-dns.com',
      );

      final dohClient = HttpClient();
      dohClient.connectionFactory = (uri, proxyHost, proxyPort) async {
        final f = Future<Socket>.value(secureSocket);
        return ConnectionTask.fromSocket(f, () => secureSocket.destroy());
      };

      final request = await dohClient.getUrl(
        Uri.parse('https://cloudflare-dns.com/dns-query?name=$host&type=A'),
      );
      request.headers.set('accept', 'application/dns-json');
      final response =
          await request.close().timeout(const Duration(seconds: 6));
      final body = await response.transform(utf8.decoder).join();
      dohClient.close(force: true);

      final json = jsonDecode(body) as Map<String, dynamic>;
      final answers = (json['Answer'] as List<dynamic>? ?? [])
          .where((a) => a['type'] == 1) // A record
          .map((a) => a['data'] as String)
          .toList();

      if (answers.isNotEmpty) {
        _cache[host] = _CachedIps(answers, DateTime.now().add(_cacheTtl));
        return answers;
      }
    } catch (_) {
      // Fall through to the hardcoded fallback below.
    }

    return _fallbackIps;
  }
}

class _CachedIps {
  _CachedIps(this.ips, this.expiresAt);

  final List<String> ips;
  final DateTime expiresAt;
}