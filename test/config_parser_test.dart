import 'package:flutter_test/flutter_test.dart';
import 'package:nafaq/models/tunnel_config.dart';

void main() {
  test('بيقرأ السيرفر والبورت من ملف OpenVPN', () {
    const String content = '''
client
dev tun
proto udp
remote vpn.example.com 1194
''';
    final TunnelConfig config = ConfigParser.parse(fileName: 'my_vpn.ovpn', content: content);
    expect(config.server, 'vpn.example.com');
    expect(config.port, 1194);
    expect(config.protocol, contains('OpenVPN'));
    expect(config.hasServer, isTrue);
  });

  test('بيقرأ الاسم والسيرفر من ملف JSON', () {
    const String content =
        '{"remarks":"سيرفر مصر","server":"1.2.3.4","port":"8080","protocol":"vmess"}';
    final TunnelConfig config = ConfigParser.parse(fileName: 'cfg.json', content: content);
    expect(config.server, '1.2.3.4');
    expect(config.port, 8080);
    expect(config.name, 'سيرفر مصر');
    expect(config.protocol, contains('V2Ray'));
  });

  test('ملف مش مفهوم ميرجعش سيرفر غلط', () {
    final TunnelConfig config =
        ConfigParser.parse(fileName: 'weird_file.hc', content: 'nothing useful here');
    expect(config.server, 'غير معروف');
    expect(config.hasServer, isFalse);
    expect(config.name, 'weird file');
  });
}
