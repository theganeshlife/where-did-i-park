/// Values baked into the APK at build time (see .github/workflows/build.yml).
class AppConfig {
  static const appName = 'Where Did I Park?';
  static const version = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');

  /// Build stamp: hour, minute, day, month, year of the build (Melbourne time),
  /// e.g. 060005122026 = 06:00 on 5 Dec 2026.
  static const build = String.fromEnvironment('BUILD_STAMP', defaultValue: 'dev');

  /// Android versionCode of this build; newer builds have a larger number.
  static const buildCode = int.fromEnvironment('BUILD_CODE', defaultValue: 0);

  /// Where new versions are published.
  static const releasesApi = 'https://api.github.com/repos/theganeshlife/where-did-i-park/releases/latest';
  static const releasesPage = 'https://github.com/theganeshlife/where-did-i-park/releases/latest';

  static const androidPackage = 'com.gacharya.wheredidipark';

  static const authorName = 'Ganesh Acharya';
  static const githubUrl = 'https://github.com/theganeshlife/where-did-i-park';
  static const websiteUrl = 'https://gacharya.com';
  static const momoUrl = 'https://buymemomo.com/gacharya';

  /// Distance that counts as "at the vehicle", in metres.
  static const nearRadius = 15.0;
}
