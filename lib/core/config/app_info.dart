/// Static application metadata (spec §8.8 About page, §15 App information).
class AppInfo {
  AppInfo._();

  static const String name = 'Mirza Shop';
  static const String nameFa = 'میرزا شاپ';
  static const String version = '1.0.1';
  static const int build = 1;
  static const String developer = 'Ali Reza';
  static const String credit = 'Designed & Developed by Ali Reza';
  static const String copyright = 'Copyright © 2026 Ali Reza';

  /// Backup file format identifier & version (spec §7, §27).
  static const String backupFormat = 'mirzashop-backup';
  static const int backupFormatVersion = 1;
  static const String backupExtension = 'msbak';

  /// Phone <-> PC link protocol (spec §5.6, §6.7, §11.5).
  static const int linkProtocolVersion = 1;
  static const int linkDefaultPort = 47800;
  static const int linkDiscoveryPort = 47801;
}
