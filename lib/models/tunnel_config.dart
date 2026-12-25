import 'dart:convert';

/// إعداد نفق واحد اتستورد من ملف على الموبايل.
class TunnelConfig {
  const TunnelConfig({
    required this.id,
    required this.name,
    required this.server,
    required this.port,
    required this.protocol,
    required this.fileName,
    required this.sizeBytes,
    required this.importedAt,
  });

  final String id;
  final String name;
  final String server;
  final int? port;
  final String protocol;
  final String fileName;
  final int sizeBytes;
  final DateTime importedAt;

  bool get hasServer => server.trim().isNotEmpty && server.trim() != 'غير معروف';

  String get endpoint => port == null ? server : '$server:$port';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'server': server,
        'port': port,
        'protocol': protocol,
        'fileName': fileName,
        'sizeBytes': sizeBytes,
        'importedAt': importedAt.toIso8601String(),
      };

  static TunnelConfig fromJson(Map<String, dynamic> json) => TunnelConfig(
        id: (json['id'] as String?) ?? '',
        name: (json['name'] as String?) ?? 'إعداد',
        server: (json['server'] as String?) ?? '',
        port: (json['port'] as num?)?.toInt(),
        protocol: (json['protocol'] as String?) ?? 'ملف إعداد',
        fileName: (json['fileName'] as String?) ?? '',
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        importedAt: DateTime.tryParse((json['importedAt'] as String?) ?? '') ?? DateTime.now(),
      );
}

/// بيقرأ سيرفر/بورت/بروتوكول من ملفات .hc و .json و .ovpn و .conf
/// من غير أي مكتبة خارجية.
abstract final class ConfigParser {
  static const List<String> _hostKeys = <String>[
    'server', 'host', 'address', 'addr', 'ip', 'remote', 'hostname',
    'serveraddress', 'server_address', 'endpoint', 'domain',
  ];
  static const List<String> _portKeys = <String>[
    'port', 'serverport', 'server_port', 'remoteport', 'remote_port', 'sport', 'proxyport',
  ];
  static const List<String> _nameKeys = <String>[
    'name', 'remarks', 'remark', 'ps', 'title', 'tag', 'label', 'alias',
  ];
  static const List<String> _protoKeys = <String>[
    'protocol', 'proto', 'type', 'network', 'security',
  ];

  static TunnelConfig parse({required String fileName, required String content}) {
    final String text = content.trim();
    final String ext = _extension(fileName);
    String? host;
    int? port;
    String? label;
    String? protoHint;

    if (text.startsWith('{') || text.startsWith('[')) {
      try {
        final Object? decoded = jsonDecode(text);
        if (decoded is Map) {
          final Map<String, String> flat = _flatten(decoded);
          host = _first(flat, _hostKeys);
          port = _toPort(_first(flat, _portKeys));
          label = _first(flat, _nameKeys);
          protoHint = _first(flat, _protoKeys);
        }
      } catch (_) {
        // مش JSON سليم — بنكمل بالقراءة النصية.
      }
    }

    if (host == null || host.trim().isEmpty) {
      final RegExpMatch? remote =
          RegExp(r'^\s*remote\s+([^\s#]+)(?:\s+(\d+))?', multiLine: true).firstMatch(text);
      if (remote != null) {
        host = remote.group(1);
        port ??= int.tryParse(remote.group(2) ?? '');
      }
    }

    if (protoHint == null) {
      final RegExpMatch? proto = RegExp(r'^\s*proto\s+(\S+)', multiLine: true).firstMatch(text);
      protoHint = proto?.group(1);
    }

    if (host == null || host.trim().isEmpty) {
      final RegExpMatch? inline = RegExp(
        r'([a-zA-Z0-9][a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}|(?:\d{1,3}\.){3}\d{1,3}):(\d{2,5})',
      ).firstMatch(text);
      if (inline != null) {
        host = inline.group(1);
        port ??= int.tryParse(inline.group(2) ?? '');
      }
    }

    final String resolvedHost = (host ?? '').trim();
    final String resolvedLabel = (label ?? '').trim();

    return TunnelConfig(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: resolvedLabel.isNotEmpty ? resolvedLabel : _prettyName(fileName),
      server: resolvedHost.isEmpty ? 'غير معروف' : resolvedHost,
      port: port,
      protocol: _protocolLabel(ext: ext, hint: protoHint),
      fileName: fileName,
      sizeBytes: content.length,
      importedAt: DateTime.now(),
    );
  }

  static String _extension(String fileName) {
    final int dot = fileName.lastIndexOf('.');
    if (dot < 0 || dot == fileName.length - 1) return '';
    return fileName.substring(dot + 1).toLowerCase();
  }

  static String _prettyName(String fileName) {
    final int dot = fileName.lastIndexOf('.');
    final String base = dot > 0 ? fileName.substring(0, dot) : fileName;
    final String cleaned = base.replaceAll(RegExp(r'[_-]+'), ' ').trim();
    return cleaned.isEmpty ? 'إعداد' : cleaned;
  }

  static Map<String, String> _flatten(Object? value, [String prefix = '']) {
    final Map<String, String> out = <String, String>{};
    if (value is Map) {
      value.forEach((Object? key, Object? val) {
        final String k = key.toString().toLowerCase();
        if (val is Map || val is List) {
          out.addAll(_flatten(val, k));
        } else if (val != null) {
          out.putIfAbsent(k, () => val.toString());
          out.putIfAbsent('$prefix$k', () => val.toString());
        }
      });
    } else if (value is List) {
      for (final Object? item in value) {
        out.addAll(_flatten(item, prefix));
      }
    }
    return out;
  }

  static String? _first(Map<String, String> flat, List<String> keys) {
    for (final String key in keys) {
      final String? value = flat[key];
      if (value != null && value.trim().isNotEmpty && value.trim() != 'null') {
        return value.trim();
      }
    }
    return null;
  }

  static int? _toPort(String? raw) {
    if (raw == null) return null;
    final int? direct = int.tryParse(raw.trim());
    if (direct != null && direct > 0 && direct <= 65535) return direct;
    final RegExpMatch? digits = RegExp(r'(\d{2,5})').firstMatch(raw);
    if (digits == null) return null;
    final int? parsed = int.tryParse(digits.group(1) ?? '');
    if (parsed == null || parsed <= 0 || parsed > 65535) return null;
    return parsed;
  }

  static String _protocolLabel({required String ext, String? hint}) {
    final String h = (hint ?? '').toLowerCase();
    final bool v2ray = h.contains('vmess') ||
        h.contains('vless') ||
        h.contains('trojan') ||
        h.contains('shadowsocks') ||
        h.contains('ssr');
    switch (ext) {
      case 'hc':
        return 'HTTP Custom (.hc)';
      case 'ovpn':
        return 'OpenVPN (.ovpn)';
      case 'conf':
        return v2ray ? 'V2Ray / Xray (.conf)' : 'OpenVPN / WireGuard (.conf)';
      case 'json':
        if (v2ray) return 'V2Ray / Xray (JSON)';
        if (h.contains('wireguard')) return 'WireGuard (JSON)';
        return 'JSON';
      default:
        if (v2ray) return 'V2Ray / Xray';
        return 'ملف إعداد';
    }
  }
}
