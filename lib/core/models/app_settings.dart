import 'dart:convert';

/// Theme brightness modes (spec §12.3 dark/light/automatic + Pro §10 reading mode).
enum AppThemeMode { dark, light, system, reading }

/// Product list display modes (spec §8.2, §12.8).
enum ProductViewMode { list, largeCard, smallCard }

/// Automatic backup schedule (spec §27.2).
enum AutoBackupMode { off, daily, weekly }

/// Phone <-> PC transport chosen in the Connection Manager (Pro §7).
enum LinkTransport { wifi, lan, wifiDirect, hotspot, usb, bluetooth }

/// A saved custom theme (spec §12.6 "My store theme").
class CustomTheme {
  final String name;
  final int primary;
  final int neon;
  final int button;
  final int searchBar;
  final int card;
  final int background;
  final String fontFamily;
  final String? backgroundImage;
  final double backgroundOpacity;

  const CustomTheme({
    required this.name,
    required this.primary,
    required this.neon,
    required this.button,
    required this.searchBar,
    required this.card,
    required this.background,
    required this.fontFamily,
    this.backgroundImage,
    this.backgroundOpacity = 0.25,
  });

  Map<String, Object?> toJson() => {
        'name': name,
        'primary': primary,
        'neon': neon,
        'button': button,
        'searchBar': searchBar,
        'card': card,
        'background': background,
        'fontFamily': fontFamily,
        'backgroundImage': backgroundImage,
        'backgroundOpacity': backgroundOpacity,
      };

  factory CustomTheme.fromJson(Map<String, Object?> j) => CustomTheme(
        name: j['name'] as String,
        primary: j['primary'] as int,
        neon: j['neon'] as int,
        button: j['button'] as int,
        searchBar: j['searchBar'] as int,
        card: j['card'] as int,
        background: j['background'] as int,
        fontFamily: (j['fontFamily'] as String?) ?? 'Vazirmatn',
        backgroundImage: j['backgroundImage'] as String?,
        backgroundOpacity: ((j['backgroundOpacity'] as num?) ?? 0.25).toDouble(),
      );
}

/// Every user preference (spec §3.4 Settings table, §12, Pro §8–§10).
/// Persisted as key/value rows in the `settings` table.
class AppSettings {
  // ---- Appearance (§5, §12.3–12.6) ----
  final AppThemeMode themeMode;
  final String presetId;
  final int primaryColor;
  final int neonColor;
  final int buttonColor;
  final int searchBarColor;
  final int cardColor;

  /// 0 = automatic (derived from theme mode).
  final int backgroundColor;
  final int successColor;
  final int warningColor;
  final int errorColor;
  final String? backgroundImage;
  final double backgroundOpacity;
  final String fontFamily;
  final double fontScale;

  /// 300..900
  final int fontWeight;
  final List<CustomTheme> customThemes;

  // ---- Effects (§12.7) ----
  final bool animationsEnabled;
  final bool neonGlowEnabled;
  final bool cardMotionEnabled;
  final bool hapticsEnabled;

  // ---- Product display (§12.8, §25.11) ----
  final ProductViewMode viewMode;
  final bool showImages;
  final bool showBarcode;
  final bool showDashboard;
  final bool showQuickActions;
  final bool showFrequent;
  final bool swipeActionsEnabled;
  final bool longPressMenuEnabled;
  final bool storeMode;
  final bool oneHandMode;

  // ---- Scanner (§12.9) ----
  final bool scannerQuickOpen;
  final bool scannerTorchOnStart;
  final bool scannerContinuous;
  final bool scanSound;
  final bool scanVibrate;

  // ---- Sound & notifications (§12.10) ----
  final bool soundMuted;

  /// 0 = subtle, 1 = normal, 2 = strong
  final int notificationIntensity;

  // ---- Language (§12.11, Pro §8) ----
  final String language;
  final bool persianDigits;
  final String currency;

  // ---- Security (§7.7, §27) ----
  final bool lockEnabled;
  final bool lockOnStart;

  /// 'pin' | 'password'
  final String lockType;
  final String? lockHash;
  final String? lockSalt;
  final bool biometricEnabled;
  final String? managerHash;
  final String? managerSalt;
  final bool storeProtectionMode;

  // ---- Backup (§7, §27.2–27.3) ----
  final AutoBackupMode autoBackupMode;
  final bool backupOnExit;
  final bool backupBeforeUpdate;
  final int? lastAutoBackupAt;

  // ---- Business modules ----
  final bool priceHistoryEnabled;

  /// Pro features: POS, purchase registration, stock, reports.
  final bool salesModuleEnabled;
  final bool lowStockWarnings;

  // ---- Connection manager (Pro §7) ----
  final bool linkAutoConnect;
  final LinkTransport linkTransport;
  final String? linkLastHost;
  final int? linkLastPort;
  final String? linkLastToken;
  final String? linkLastName;
  final int linkServerPort;
  final String? linkLastDeviceId;

  /// Pairing code of this device when it hosts (kept stable for auto connect).
  final String? linkHostCode;

  /// Start accepting phones automatically when the app opens (computer).
  final bool linkHostOnStart;

  /// Random id identifying this installation on the local network.
  final String? deviceId;

  // ---- App state ----
  final bool onboardingDone;
  final String? lastVersion;
  final List<String> recentSearches;

  const AppSettings({
    this.themeMode = AppThemeMode.dark,
    this.presetId = 'neon_blue',
    this.primaryColor = 0xFF00E5FF,
    this.neonColor = 0xFF00E5FF,
    this.buttonColor = 0xFF00B8D4,
    this.searchBarColor = 0xFF1E1E24,
    this.cardColor = 0xFF1E1E24,
    this.backgroundColor = 0,
    this.successColor = 0xFF00E676,
    this.warningColor = 0xFFFF9100,
    this.errorColor = 0xFFFF1744,
    this.backgroundImage,
    this.backgroundOpacity = 0.25,
    this.fontFamily = 'Vazirmatn',
    this.fontScale = 1.0,
    this.fontWeight = 400,
    this.customThemes = const [],
    this.animationsEnabled = true,
    this.neonGlowEnabled = true,
    this.cardMotionEnabled = true,
    this.hapticsEnabled = true,
    this.viewMode = ProductViewMode.list,
    this.showImages = true,
    this.showBarcode = true,
    this.showDashboard = true,
    this.showQuickActions = true,
    this.showFrequent = true,
    this.swipeActionsEnabled = true,
    this.longPressMenuEnabled = true,
    this.storeMode = false,
    this.oneHandMode = false,
    this.scannerQuickOpen = true,
    this.scannerTorchOnStart = false,
    this.scannerContinuous = false,
    this.scanSound = true,
    this.scanVibrate = true,
    this.soundMuted = false,
    this.notificationIntensity = 1,
    this.language = 'fa',
    this.persianDigits = true,
    this.currency = 'تومان',
    this.lockEnabled = false,
    this.lockOnStart = true,
    this.lockType = 'pin',
    this.lockHash,
    this.lockSalt,
    this.biometricEnabled = false,
    this.managerHash,
    this.managerSalt,
    this.storeProtectionMode = false,
    this.autoBackupMode = AutoBackupMode.daily,
    this.backupOnExit = false,
    this.backupBeforeUpdate = true,
    this.lastAutoBackupAt,
    this.priceHistoryEnabled = true,
    this.salesModuleEnabled = true,
    this.lowStockWarnings = true,
    this.linkAutoConnect = true,
    this.linkTransport = LinkTransport.wifi,
    this.linkLastHost,
    this.linkLastPort,
    this.linkLastToken,
    this.linkLastName,
    this.linkServerPort = 47800,
    this.linkLastDeviceId,
    this.linkHostCode,
    this.linkHostOnStart = false,
    this.deviceId,
    this.onboardingDone = false,
    this.lastVersion,
    this.recentSearches = const [],
  });

  bool get hasManagerPassword => managerHash != null && managerHash!.isNotEmpty;
  bool get hasLockSecret => lockHash != null && lockHash!.isNotEmpty;

  // -------------------------------------------------------------------------
  // Serialisation (one row per key).
  // -------------------------------------------------------------------------

  Map<String, String> toMap() {
    final m = <String, Object?>{
      'themeMode': themeMode.name,
      'presetId': presetId,
      'primaryColor': primaryColor,
      'neonColor': neonColor,
      'buttonColor': buttonColor,
      'searchBarColor': searchBarColor,
      'cardColor': cardColor,
      'backgroundColor': backgroundColor,
      'successColor': successColor,
      'warningColor': warningColor,
      'errorColor': errorColor,
      'backgroundImage': backgroundImage,
      'backgroundOpacity': backgroundOpacity,
      'fontFamily': fontFamily,
      'fontScale': fontScale,
      'fontWeight': fontWeight,
      'customThemes': customThemes.map((e) => e.toJson()).toList(),
      'animationsEnabled': animationsEnabled,
      'neonGlowEnabled': neonGlowEnabled,
      'cardMotionEnabled': cardMotionEnabled,
      'hapticsEnabled': hapticsEnabled,
      'viewMode': viewMode.name,
      'showImages': showImages,
      'showBarcode': showBarcode,
      'showDashboard': showDashboard,
      'showQuickActions': showQuickActions,
      'showFrequent': showFrequent,
      'swipeActionsEnabled': swipeActionsEnabled,
      'longPressMenuEnabled': longPressMenuEnabled,
      'storeMode': storeMode,
      'oneHandMode': oneHandMode,
      'scannerQuickOpen': scannerQuickOpen,
      'scannerTorchOnStart': scannerTorchOnStart,
      'scannerContinuous': scannerContinuous,
      'scanSound': scanSound,
      'scanVibrate': scanVibrate,
      'soundMuted': soundMuted,
      'notificationIntensity': notificationIntensity,
      'language': language,
      'persianDigits': persianDigits,
      'currency': currency,
      'lockEnabled': lockEnabled,
      'lockOnStart': lockOnStart,
      'lockType': lockType,
      'lockHash': lockHash,
      'lockSalt': lockSalt,
      'biometricEnabled': biometricEnabled,
      'managerHash': managerHash,
      'managerSalt': managerSalt,
      'storeProtectionMode': storeProtectionMode,
      'autoBackupMode': autoBackupMode.name,
      'backupOnExit': backupOnExit,
      'backupBeforeUpdate': backupBeforeUpdate,
      'lastAutoBackupAt': lastAutoBackupAt,
      'priceHistoryEnabled': priceHistoryEnabled,
      'salesModuleEnabled': salesModuleEnabled,
      'lowStockWarnings': lowStockWarnings,
      'linkAutoConnect': linkAutoConnect,
      'linkTransport': linkTransport.name,
      'linkLastHost': linkLastHost,
      'linkLastPort': linkLastPort,
      'linkLastToken': linkLastToken,
      'linkLastName': linkLastName,
      'linkServerPort': linkServerPort,
      'linkLastDeviceId': linkLastDeviceId,
      'linkHostCode': linkHostCode,
      'linkHostOnStart': linkHostOnStart,
      'deviceId': deviceId,
      'onboardingDone': onboardingDone,
      'lastVersion': lastVersion,
      'recentSearches': recentSearches,
    };
    return m.map((k, v) => MapEntry(k, jsonEncode(v)));
  }

  /// Keys that belong to "appearance" – exported in backups (spec §7.2).
  static const appearanceKeys = {
    'themeMode',
    'presetId',
    'primaryColor',
    'neonColor',
    'buttonColor',
    'searchBarColor',
    'cardColor',
    'backgroundColor',
    'successColor',
    'warningColor',
    'errorColor',
    'backgroundOpacity',
    'fontFamily',
    'fontScale',
    'fontWeight',
    'customThemes',
    'animationsEnabled',
    'neonGlowEnabled',
    'cardMotionEnabled',
    'hapticsEnabled',
    'viewMode',
    'showImages',
    'showBarcode',
    'showDashboard',
    'showQuickActions',
    'showFrequent',
    'storeMode',
    'language',
    'persianDigits',
    'currency',
    'priceHistoryEnabled',
    'salesModuleEnabled',
  };

  factory AppSettings.fromMap(Map<String, String> raw) {
    const d = AppSettings();
    Object? v(String k) {
      final s = raw[k];
      if (s == null) return null;
      try {
        return jsonDecode(s);
      } catch (_) {
        return null;
      }
    }

    T pick<T>(String k, T def) {
      final x = v(k);
      if (x is T) return x;
      return def;
    }

    int pickInt(String k, int def) {
      final x = v(k);
      return x is num ? x.toInt() : def;
    }

    int? pickIntN(String k, int? def) {
      final x = v(k);
      return x is num ? x.toInt() : def;
    }

    double pickD(String k, double def) {
      final x = v(k);
      return x is num ? x.toDouble() : def;
    }

    E pickEnum<E extends Enum>(String k, List<E> values, E def) {
      final x = v(k);
      for (final e in values) {
        if (e.name == x) return e;
      }
      return def;
    }

    final themesRaw = v('customThemes');
    final themes = <CustomTheme>[];
    if (themesRaw is List) {
      for (final t in themesRaw) {
        if (t is Map) {
          try {
            themes.add(CustomTheme.fromJson(t.cast<String, Object?>()));
          } catch (_) {}
        }
      }
    }
    final recentRaw = v('recentSearches');

    return AppSettings(
      themeMode: pickEnum('themeMode', AppThemeMode.values, d.themeMode),
      presetId: pick<String>('presetId', d.presetId),
      primaryColor: pickInt('primaryColor', d.primaryColor),
      neonColor: pickInt('neonColor', d.neonColor),
      buttonColor: pickInt('buttonColor', d.buttonColor),
      searchBarColor: pickInt('searchBarColor', d.searchBarColor),
      cardColor: pickInt('cardColor', d.cardColor),
      backgroundColor: pickInt('backgroundColor', d.backgroundColor),
      successColor: pickInt('successColor', d.successColor),
      warningColor: pickInt('warningColor', d.warningColor),
      errorColor: pickInt('errorColor', d.errorColor),
      backgroundImage: v('backgroundImage') as String?,
      backgroundOpacity: pickD('backgroundOpacity', d.backgroundOpacity),
      fontFamily: pick<String>('fontFamily', d.fontFamily),
      fontScale: pickD('fontScale', d.fontScale),
      fontWeight: pickInt('fontWeight', d.fontWeight),
      customThemes: themes,
      animationsEnabled: pick<bool>('animationsEnabled', d.animationsEnabled),
      neonGlowEnabled: pick<bool>('neonGlowEnabled', d.neonGlowEnabled),
      cardMotionEnabled: pick<bool>('cardMotionEnabled', d.cardMotionEnabled),
      hapticsEnabled: pick<bool>('hapticsEnabled', d.hapticsEnabled),
      viewMode: pickEnum('viewMode', ProductViewMode.values, d.viewMode),
      showImages: pick<bool>('showImages', d.showImages),
      showBarcode: pick<bool>('showBarcode', d.showBarcode),
      showDashboard: pick<bool>('showDashboard', d.showDashboard),
      showQuickActions: pick<bool>('showQuickActions', d.showQuickActions),
      showFrequent: pick<bool>('showFrequent', d.showFrequent),
      swipeActionsEnabled: pick<bool>('swipeActionsEnabled', d.swipeActionsEnabled),
      longPressMenuEnabled: pick<bool>('longPressMenuEnabled', d.longPressMenuEnabled),
      storeMode: pick<bool>('storeMode', d.storeMode),
      oneHandMode: pick<bool>('oneHandMode', d.oneHandMode),
      scannerQuickOpen: pick<bool>('scannerQuickOpen', d.scannerQuickOpen),
      scannerTorchOnStart: pick<bool>('scannerTorchOnStart', d.scannerTorchOnStart),
      scannerContinuous: pick<bool>('scannerContinuous', d.scannerContinuous),
      scanSound: pick<bool>('scanSound', d.scanSound),
      scanVibrate: pick<bool>('scanVibrate', d.scanVibrate),
      soundMuted: pick<bool>('soundMuted', d.soundMuted),
      notificationIntensity: pickInt('notificationIntensity', d.notificationIntensity),
      language: pick<String>('language', d.language),
      persianDigits: pick<bool>('persianDigits', d.persianDigits),
      currency: pick<String>('currency', d.currency),
      lockEnabled: pick<bool>('lockEnabled', d.lockEnabled),
      lockOnStart: pick<bool>('lockOnStart', d.lockOnStart),
      lockType: pick<String>('lockType', d.lockType),
      lockHash: v('lockHash') as String?,
      lockSalt: v('lockSalt') as String?,
      biometricEnabled: pick<bool>('biometricEnabled', d.biometricEnabled),
      managerHash: v('managerHash') as String?,
      managerSalt: v('managerSalt') as String?,
      storeProtectionMode: pick<bool>('storeProtectionMode', d.storeProtectionMode),
      autoBackupMode: pickEnum('autoBackupMode', AutoBackupMode.values, d.autoBackupMode),
      backupOnExit: pick<bool>('backupOnExit', d.backupOnExit),
      backupBeforeUpdate: pick<bool>('backupBeforeUpdate', d.backupBeforeUpdate),
      lastAutoBackupAt: pickIntN('lastAutoBackupAt', null),
      priceHistoryEnabled: pick<bool>('priceHistoryEnabled', d.priceHistoryEnabled),
      salesModuleEnabled: pick<bool>('salesModuleEnabled', d.salesModuleEnabled),
      lowStockWarnings: pick<bool>('lowStockWarnings', d.lowStockWarnings),
      linkAutoConnect: pick<bool>('linkAutoConnect', d.linkAutoConnect),
      linkTransport: pickEnum('linkTransport', LinkTransport.values, d.linkTransport),
      linkLastHost: v('linkLastHost') as String?,
      linkLastPort: pickIntN('linkLastPort', null),
      linkLastToken: v('linkLastToken') as String?,
      linkLastName: v('linkLastName') as String?,
      linkServerPort: pickInt('linkServerPort', d.linkServerPort),
      linkLastDeviceId: v('linkLastDeviceId') as String?,
      linkHostCode: v('linkHostCode') as String?,
      linkHostOnStart: pick<bool>('linkHostOnStart', d.linkHostOnStart),
      deviceId: v('deviceId') as String?,
      onboardingDone: pick<bool>('onboardingDone', d.onboardingDone),
      lastVersion: v('lastVersion') as String?,
      recentSearches: recentRaw is List ? recentRaw.whereType<String>().toList() : const [],
    );
  }

  AppSettings merge(Map<String, Object?> changes) {
    final m = toMap();
    changes.forEach((k, val) => m[k] = jsonEncode(val));
    return AppSettings.fromMap(m);
  }

  /// Convenience typed copy for the most common edits.
  AppSettings copyWith({
    AppThemeMode? themeMode,
    String? presetId,
    int? primaryColor,
    int? neonColor,
    int? buttonColor,
    int? searchBarColor,
    int? cardColor,
    int? backgroundColor,
    String? fontFamily,
    double? fontScale,
    int? fontWeight,
    ProductViewMode? viewMode,
    String? language,
    List<String>? recentSearches,
    List<CustomTheme>? customThemes,
  }) {
    final changes = <String, Object?>{};
    if (themeMode != null) changes['themeMode'] = themeMode.name;
    if (presetId != null) changes['presetId'] = presetId;
    if (primaryColor != null) changes['primaryColor'] = primaryColor;
    if (neonColor != null) changes['neonColor'] = neonColor;
    if (buttonColor != null) changes['buttonColor'] = buttonColor;
    if (searchBarColor != null) changes['searchBarColor'] = searchBarColor;
    if (cardColor != null) changes['cardColor'] = cardColor;
    if (backgroundColor != null) changes['backgroundColor'] = backgroundColor;
    if (fontFamily != null) changes['fontFamily'] = fontFamily;
    if (fontScale != null) changes['fontScale'] = fontScale;
    if (fontWeight != null) changes['fontWeight'] = fontWeight;
    if (viewMode != null) changes['viewMode'] = viewMode.name;
    if (language != null) changes['language'] = language;
    if (recentSearches != null) changes['recentSearches'] = recentSearches;
    if (customThemes != null) changes['customThemes'] = customThemes.map((e) => e.toJson()).toList();
    return merge(changes);
  }
}
