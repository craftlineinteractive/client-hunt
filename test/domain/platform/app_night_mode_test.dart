import 'package:clienthunt/data/fake/fake_app_night_mode.dart';
import 'package:clienthunt/data/platform/method_channel_app_night_mode.dart';
import 'package:clienthunt/domain/platform/app_night_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each ThemeMode maps to the Android night mode', () {
    expect(AndroidNightMode.from(ThemeMode.dark), AndroidNightMode.dark);
    expect(AndroidNightMode.from(ThemeMode.light), AndroidNightMode.light);
    expect(AndroidNightMode.from(ThemeMode.system), AndroidNightMode.system);
  });

  test('the wire names are the ones the Kotlin side reads', () {
    expect(AndroidNightMode.dark.wireName, 'dark');
    expect(AndroidNightMode.light.wireName, 'light');
    expect(AndroidNightMode.system.wireName, 'system');
  });

  test(
    'the channel sends the mapped name and survives a missing plugin',
    () async {
      const MethodChannel channel = MethodChannel('clienthunt/app_night_mode');
      final List<MethodCall> calls = <MethodCall>[];
      TestWidgetsFlutterBinding.ensureInitialized();

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            calls.add(call);
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      const MethodChannelAppNightMode night = MethodChannelAppNightMode();
      await night.apply(ThemeMode.dark);
      await night.apply(ThemeMode.system);

      expect(calls.map((MethodCall call) => call.method), <String>[
        'apply',
        'apply',
      ]);
      expect(calls.map((MethodCall call) => call.arguments), <String>[
        'dark',
        'system',
      ]);

      // No handler at all is the test-host case: it must not throw.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await expectLater(night.apply(ThemeMode.light), completes);
    },
  );

  test('the fake records what it was asked for', () async {
    final FakeAppNightMode fake = FakeAppNightMode();
    await fake.apply(ThemeMode.dark);
    await fake.apply(ThemeMode.light);
    expect(fake.applied, <ThemeMode>[ThemeMode.dark, ThemeMode.light]);
  });
}
