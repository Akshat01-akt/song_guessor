/// Keys used with [SecureStorageService] / [LocalStorageService]. Centralized
/// so a typo doesn't silently create a second key.
abstract final class StorageKeys {
  static const String accessToken = 'access_token';
  static const String refreshToken = 'refresh_token';
  static const String currentUser = 'current_user';
  static const String hasSeenOnboarding = 'has_seen_onboarding';
}
