import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/network_drive/data/drive_credentials.dart';
import 'package:mobilevault/features/network_drive/data/network_address.dart';

({String name, InternetAddress address}) c(String name, String ip) =>
    (name: name, address: InternetAddress(ip));

void main() {
  test('prefers the Wi-Fi interface', () {
    final picked = pickWifiAddress([
      c('pdp_ip0', '10.20.30.40'),
      c('bridge100', '172.20.10.1'),
      c('en0', '192.168.1.23'),
    ]);
    expect(picked!.address, '192.168.1.23');
  });

  test('works with Android names', () {
    expect(
      pickWifiAddress([c('rmnet0', '10.0.0.5'), c('wlan0', '192.168.0.7')])!
          .address,
      '192.168.0.7',
    );
  });

  test('never uses cellular, VPN, public or loopback addresses', () {
    expect(
      pickWifiAddress([
        c('pdp_ip0', '10.1.1.1'),
        c('utun3', '10.8.0.2'),
        c('en0', '85.1.2.3'),
        c('lo0', '127.0.0.1'),
      ]),
      isNull,
    );
  });

  test('session passwords are random and easy to type', () {
    final a = DriveCredentials.random();
    final b = DriveCredentials.random();
    expect(
      a.password,
      matches(RegExp(r'^[a-z2-9]{4}-[a-z2-9]{4}-[a-z2-9]{4}$')),
    );
    expect(a.password, isNot(b.password));
    expect(a.password, isNot(contains(RegExp('[01lio]'))));
  });
}
