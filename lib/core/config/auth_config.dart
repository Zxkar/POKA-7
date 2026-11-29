/// Externalized auth configuration mapping researcher username to Firebase Auth email.
///
/// Credentials (passwords) are NEVER stored in client code — authentication is
/// verified exclusively by Firebase Authentication.
///
/// Configure externally at build/run time using `--dart-define` or
/// `--dart-define-from-file=config/auth.json`:
/// - `POKA7_RESEARCHER_USERNAME` (default: `POKA7`)
/// - `POKA7_RESEARCHER_EMAIL` (default: `poka7@poka7.lab.local`)
/// - `POKA7_AUTH_DOMAIN` (fallback domain if custom username is entered)
class AuthConfig {
  AuthConfig._();

  static const String researcherUsername = String.fromEnvironment(
    'POKA7_RESEARCHER_USERNAME',
    defaultValue: 'POKA7',
  );

  static const String researcherEmail = String.fromEnvironment(
    'POKA7_RESEARCHER_EMAIL',
    defaultValue: 'poka7@poka7.lab.local',
  );

  static const String authEmailDomain = String.fromEnvironment(
    'POKA7_AUTH_DOMAIN',
    defaultValue: 'poka7.lab.local',
  );

  /// Maps the entered [username] to a Firebase Auth email address.
  ///
  /// - Single-account username (`POKA7`) maps to [researcherEmail].
  /// - If the input already contains `@`, it is normalized directly.
  /// - Otherwise falls back to `<username>@<authEmailDomain>`.
  static String resolveEmail(String username) {
    final trimmed = username.trim();
    if (trimmed.contains('@')) {
      return trimmed.toLowerCase();
    }
    if (trimmed.toUpperCase() == researcherUsername.toUpperCase()) {
      return researcherEmail.toLowerCase();
    }
    return '${trimmed.toLowerCase()}@$authEmailDomain';
  }
}
