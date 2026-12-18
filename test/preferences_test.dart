import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_courier/services/device_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'theme and JSON survive reinitializing the preferences bridge',
    () async {
      final disk = <String, dynamic>{};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(DevicePreferences.channel, (call) async {
            if (call.method == 'readAll') {
              return Map<String, dynamic>.from(disk);
            }
            if (call.method == 'write') {
              final args = call.arguments as Map;
              disk[args['key'] as String] = args['value'];
              return true;
            }
            throw PlatformException(code: 'unsupported');
          });
      final first = await DevicePreferences.getInstance();
      expect(await first.setBool('dark', true), true);
      expect(await first.setString('rows', '[1,2]'), true);
      final restarted = await DevicePreferences.getInstance();
      expect(restarted.get('dark'), true);
      expect(restarted.getString('rows'), '[1,2]');
    },
  );
}
