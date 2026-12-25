import 'package:flutter/services.dart';

class PickedConfigFile {
  const PickedConfigFile({required this.name, required this.content, required this.size});

  final String name;
  final String content;
  final int size;
}

class VpnBridgeException implements Exception {
  VpnBridgeException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// كل الكلام مع أندرويد بيعدي من هنا (إذن الـVPN، الخدمة، منتقي الملفات).
class VpnBridge {
  static const MethodChannel _channel = MethodChannel('nafaq/vpn');

  static Future<bool> requestPermission() async {
    try {
      final bool? granted = await _channel.invokeMethod<bool>('prepare');
      return granted ?? false;
    } on MissingPluginException {
      throw VpnBridgeException('إذن الـVPN بيشتغل على أندرويد بس');
    } on PlatformException catch (e) {
      throw VpnBridgeException(e.message ?? 'مش قادر أطلب إذن الـVPN');
    }
  }

  static Future<void> start() async {
    try {
      await _channel.invokeMethod<bool>('start');
    } on MissingPluginException {
      throw VpnBridgeException('خدمة الـVPN بتشتغل على أندرويد بس');
    } on PlatformException catch (e) {
      throw VpnBridgeException(e.message ?? 'مش قادر أشغّل خدمة الـVPN');
    }
  }

  static Future<void> stop() async {
    try {
      await _channel.invokeMethod<bool>('stop');
    } on MissingPluginException {
      return;
    } on PlatformException catch (e) {
      throw VpnBridgeException(e.message ?? 'مش قادر أوقف خدمة الـVPN');
    }
  }

  static Future<bool> isRunning() async {
    try {
      final bool? running = await _channel.invokeMethod<bool>('status');
      return running ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<PickedConfigFile?> pickConfigFile() async {
    try {
      final Map<String, dynamic>? result =
          await _channel.invokeMapMethod<String, dynamic>('pickFile');
      if (result == null) return null;
      final String name = (result['name'] as String?) ?? 'config';
      final String content = (result['content'] as String?) ?? '';
      final int size = (result['size'] as num?)?.toInt() ?? content.length;
      if (content.trim().isEmpty) {
        throw VpnBridgeException('الملف فاضي أو مش مقروء');
      }
      return PickedConfigFile(name: name, content: content, size: size);
    } on MissingPluginException {
      throw VpnBridgeException('استيراد الملفات بيشتغل على أندرويد بس');
    } on PlatformException catch (e) {
      throw VpnBridgeException(e.message ?? 'مش قادر أقرأ الملف');
    }
  }
}
