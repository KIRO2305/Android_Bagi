import 'package:flutter/services.dart';

/// Uses the OS's own persistent preferences without third-party native plugins.
class DevicePreferences {
  DevicePreferences._(this._values, this._persistent);
  DevicePreferences.inMemory() : this._({}, false);
  static const channel = MethodChannel('campus/device');
  final Map<String, dynamic> _values;
  final bool _persistent;

  static Future<DevicePreferences> getInstance() async {
    final values = await channel.invokeMapMethod<String, dynamic>('readAll');
    return DevicePreferences._(values ?? {}, true);
  }

  Object? get(String key) => _values[key];
  String? getString(String key) => _values[key] as String?;
  Future<bool> _write(String key, Object value) async {
    _values[key] = value;
    if (!_persistent) return false;
    return await channel.invokeMethod<bool>('write', {
          'key': key,
          'value': value,
        }) ??
        false;
  }

  Future<bool> setString(String key, String value) => _write(key, value);
  Future<bool> setBool(String key, bool value) => _write(key, value);
  Future<bool> setInt(String key, int value) => _write(key, value);
}
