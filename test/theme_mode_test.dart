import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:song_guessor/app/theme/theme_mode_notifier.dart';
import 'package:song_guessor/core/providers/core_providers.dart';

Future<ThemeMode> modeWith(Map<String, Object> saved) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
  addTearDown(container.dispose);
  return container.read(themeModeProvider);
}

void main() {
  test('dark by default, saved choices still win', () async {
    expect(await modeWith({}), ThemeMode.dark);
    expect(await modeWith({'theme_mode': 'light'}), ThemeMode.light);
    expect(await modeWith({'theme_mode': 'system'}), ThemeMode.system);
  });
}
