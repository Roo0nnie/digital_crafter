/// A release version, `major.minor.patch`, ordered numerically: 1.10.0 is
/// newer than 1.9.0, which a string comparison gets wrong.
///
/// Only the plain form is accepted. The backend validates the same form, and
/// the `+build` suffix of a pubspec version is dropped by [tryParse], since
/// two builds of one version are the same release to the store.
final class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  /// The version in [value], or `null` when it is not `X.Y.Z` (optionally
  /// followed by `+build`).
  static AppVersion? tryParse(String? value) {
    if (value == null) return null;
    final parts = value.trim().split('+').first.split('.');
    if (parts.length != 3) return null;
    final numbers = <int>[];
    for (final part in parts) {
      if (part.isEmpty || part.codeUnits.any((c) => c < 48 || c > 57)) {
        return null;
      }
      numbers.add(int.parse(part));
    }
    return AppVersion(numbers[0], numbers[1], numbers[2]);
  }

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator <(AppVersion other) => compareTo(other) < 0;

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}
