import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _secureStorageChannel = MethodChannel(
  'plugins.it_nomads.com/flutter_secure_storage',
);

void installSecureStorageMock([Map<String, String> initialValues = const {}]) {
  final values = Map<String, String>.of(initialValues);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_secureStorageChannel, (call) async {
        final arguments = call.arguments as Map<Object?, Object?>;
        final key = arguments['key'] as String?;
        switch (call.method) {
          case 'write':
            values[key!] = arguments['value'] as String;
            return null;
          case 'read':
            return values[key];
          case 'delete':
            values.remove(key);
            return null;
          case 'deleteAll':
            values.clear();
            return null;
          case 'containsKey':
            return values.containsKey(key);
          case 'readAll':
            return values;
          default:
            throw MissingPluginException(
              'Unsupported secure storage method: ${call.method}',
            );
        }
      });
}

void removeSecureStorageMock() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_secureStorageChannel, null);
}
