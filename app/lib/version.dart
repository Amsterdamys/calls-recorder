/// The version of this app, as it knows it of itself. The same two values stand in
/// `pubspec.yaml` (`version: 1.8.0+21`); a test holds them equal. A build made only to try the
/// updater can be given others (`--dart-define`); `tool/release.sh` never does that.
library;

/// The version as people read it.
const String kAppVersion = String.fromEnvironment('CR_VERSION', defaultValue: '1.8.0');

/// The number that grows with every release: a version is newer when its number is higher.
const int kAppBuild = int.fromEnvironment('CR_BUILD', defaultValue: 21);
