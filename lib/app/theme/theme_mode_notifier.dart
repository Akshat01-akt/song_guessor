import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/core_providers.dart';

const _themeModeKey = 'theme_mode';

/// Persisted light/dark/system preference. Defaults to dark (the look the
/// app is designed around) until the user explicitly toggles it, then
/// remembers that choice across launches.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final saved = ref.watch(localStorageServiceProvider).getString(_themeModeKey);
    return switch (saved) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }

  /// Flips away from whatever is currently on screen. Takes the resolved
  /// [currentBrightness] (`Theme.of(context).brightness`) rather than
  /// reasoning about `state` directly, so this does the right thing even
  /// when `state` is still `ThemeMode.system`.
  Future<void> toggle(Brightness currentBrightness) {
    return setThemeMode(currentBrightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await ref.read(localStorageServiceProvider).setString(_themeModeKey, mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);
