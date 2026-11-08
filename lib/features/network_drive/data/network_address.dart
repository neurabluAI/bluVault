import 'dart:io';

/// Finds the IPv4 address of the Wi-Fi interface, so the server listens on
/// the local network only (never on mobile data).
Future<InternetAddress?> findWifiAddress() async {
  final interfaces = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
  );
  return pickWifiAddress([
    for (final i in interfaces)
      for (final a in i.addresses) (name: i.name, address: a),
  ]);
}

/// Picks the best local-network address from [candidates]: Wi-Fi first
/// (`en0` on iOS, `wlan*` on Android), then other private addresses.
/// Cellular and VPN interfaces are never used.
InternetAddress? pickWifiAddress(
  List<({String name, InternetAddress address})> candidates,
) {
  const excluded = ['pdp_ip', 'rmnet', 'ccmni', 'utun', 'ipsec', 'tun', 'ppp'];
  int score(({String name, InternetAddress address}) c) {
    if (c.address.isLoopback || !_isPrivate(c.address)) return -1;
    if (excluded.any(c.name.startsWith)) return -1;
    if (c.name == 'en0' || c.name.startsWith('wlan')) return 3;
    if (c.name.startsWith('en') || c.name.startsWith('eth')) return 2;
    return 1;
  }

  final ranked = candidates.where((c) => score(c) > 0).toList()
    ..sort((a, b) => score(b).compareTo(score(a)));
  return ranked.isEmpty ? null : ranked.first.address;
}

bool _isPrivate(InternetAddress address) {
  final b = address.rawAddress;
  if (b.length != 4) return false;
  return b[0] == 10 ||
      (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
      (b[0] == 192 && b[1] == 168);
}
