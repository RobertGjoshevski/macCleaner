import 'models.dart';

/// Risk levels for cleanup presets. Currently only [safe] is used by the UI.
enum RiskLevel {
  safe,
  advanced,
}

/// Describes a known cache / build artifact location pattern.
class CleanPreset {
  const CleanPreset({
    required this.id,
    required this.name,
    required this.category,
    required this.riskLevel,
    required this.base,
    required this.path,
    this.globPattern,
    this.fileExtensions,
    this.minBytesToShow,
    this.isProjectScoped = false,
  });

  /// Unique identifier for this preset.
  final String id;

  /// Human readable name, e.g. "Flutter pub cache".
  final String name;

  /// Group / category used in the UI.
  final CleanCategory category;

  /// Risk level for deletion.
  final RiskLevel riskLevel;

  /// Base location this preset is relative to.
  ///
  /// - `home`: user home directory.
  /// - `library`: `~/Library`.
  /// - `projects`: project roots discovered under common dev folders.
  final String base;

  /// Relative path from [base], without wildcards.
  ///
  /// For project-scoped presets this is relative to an individual project root.
  final String path;

  /// Optional simple glob pattern segment (e.g. "AndroidStudio*").
  final String? globPattern;

  /// Optional file extensions to narrow what counts inside this folder.
  /// Example: [".xcarchive", ".ipa", ".dSYM", ".log"].
  final List<String>? fileExtensions;

  /// Optional minimum size threshold for this preset to be shown.
  final int? minBytesToShow;

  /// Whether this preset is applied per project root rather than globally.
  final bool isProjectScoped;
}

/// All built-in cleanup presets within the user space.
///
/// Only [RiskLevel.safe] presets are surfaced by the current UI and scanner.
const List<CleanPreset> kAllPresets = <CleanPreset>[
  // Flutter & Dart - global caches.
  CleanPreset(
    id: 'flutter_pub_cache_temp',
    name: 'Flutter pub cache (temp)',
    category: CleanCategory.flutter,
    riskLevel: RiskLevel.safe,
    base: 'home',
    path: '.pub-cache/_temp',
    minBytesToShow: 5 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'flutter_pub_cache_hosted',
    name: 'Flutter pub cache (hosted packages)',
    category: CleanCategory.flutter,
    riskLevel: RiskLevel.safe,
    base: 'home',
    path: '.pub-cache/hosted',
    minBytesToShow: 50 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'dart_analysis_cache',
    name: 'Dart analysis cache',
    category: CleanCategory.flutter,
    riskLevel: RiskLevel.safe,
    base: 'home',
    path: '.dartServer',
    minBytesToShow: 10 * 1024 * 1024,
  ),

  // Flutter & Dart - per project.
  CleanPreset(
    id: 'project_flutter_build',
    name: 'Flutter project build directory',
    category: CleanCategory.flutter,
    riskLevel: RiskLevel.safe,
    base: 'projects',
    path: 'build',
    isProjectScoped: true,
    minBytesToShow: 20 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'project_dart_tool',
    name: 'Flutter project .dart_tool',
    category: CleanCategory.flutter,
    riskLevel: RiskLevel.safe,
    base: 'projects',
    path: '.dart_tool',
    isProjectScoped: true,
    minBytesToShow: 20 * 1024 * 1024,
  ),

  // Xcode & iOS.
  CleanPreset(
    id: 'xcode_derived_data',
    name: 'Xcode DerivedData',
    category: CleanCategory.xcode,
    riskLevel: RiskLevel.safe,
    base: 'library',
    path: 'Developer/Xcode/DerivedData',
    minBytesToShow: 50 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'xcode_archives',
    name: 'Xcode Archives (.xcarchive)',
    category: CleanCategory.xcode,
    riskLevel: RiskLevel.safe,
    base: 'library',
    path: 'Developer/Xcode/Archives',
    fileExtensions: <String>['.xcarchive'],
    minBytesToShow: 50 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'xcode_products',
    name: 'Xcode build products',
    category: CleanCategory.xcode,
    riskLevel: RiskLevel.safe,
    base: 'library',
    path: 'Developer/Xcode/Products',
    minBytesToShow: 50 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'xcode_simulator',
    name: 'CoreSimulator caches',
    category: CleanCategory.xcode,
    riskLevel: RiskLevel.safe,
    base: 'library',
    path: 'Developer/CoreSimulator/Caches',
    minBytesToShow: 50 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'xcode_logs',
    name: 'Xcode & system diagnostic logs',
    category: CleanCategory.xcode,
    riskLevel: RiskLevel.safe,
    base: 'library',
    path: 'Logs/DiagnosticReports',
    fileExtensions: <String>['.crash', '.diag', '.ips', '.log'],
    minBytesToShow: 10 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'xcode_cache',
    name: 'Xcode cache',
    category: CleanCategory.xcode,
    riskLevel: RiskLevel.safe,
    base: 'library',
    path: 'Caches/com.apple.dt.Xcode',
    minBytesToShow: 50 * 1024 * 1024,
  ),

  // Android / Gradle.
  CleanPreset(
    id: 'gradle_caches',
    name: 'Gradle caches',
    category: CleanCategory.android,
    riskLevel: RiskLevel.safe,
    base: 'home',
    path: '.gradle/caches',
    minBytesToShow: 50 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'gradle_daemon',
    name: 'Gradle daemon data',
    category: CleanCategory.android,
    riskLevel: RiskLevel.safe,
    base: 'home',
    path: '.gradle/daemon',
    minBytesToShow: 10 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'gradle_native',
    name: 'Gradle native caches',
    category: CleanCategory.android,
    riskLevel: RiskLevel.safe,
    base: 'home',
    path: '.gradle/native',
    minBytesToShow: 10 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'android_build_cache',
    name: 'Android build-cache',
    category: CleanCategory.android,
    riskLevel: RiskLevel.safe,
    base: 'home',
    path: '.android/build-cache',
    minBytesToShow: 20 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'project_android_build',
    name: 'Android app build directory',
    category: CleanCategory.android,
    riskLevel: RiskLevel.safe,
    base: 'projects',
    path: 'android/app/build',
    isProjectScoped: true,
    minBytesToShow: 20 * 1024 * 1024,
  ),

  // Node / web tooling.
  CleanPreset(
    id: 'npm_cache',
    name: 'NPM cache',
    category: CleanCategory.node,
    riskLevel: RiskLevel.safe,
    base: 'home',
    path: '.npm/_cacache',
    minBytesToShow: 50 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'pnpm_cache',
    name: 'pnpm cache',
    category: CleanCategory.node,
    riskLevel: RiskLevel.safe,
    base: 'home',
    path: '.cache/pnpm',
    minBytesToShow: 20 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'yarn_cache',
    name: 'Yarn cache',
    category: CleanCategory.node,
    riskLevel: RiskLevel.safe,
    base: 'home',
    path: '.cache/yarn',
    minBytesToShow: 20 * 1024 * 1024,
  ),

  // Package managers & IDEs.
  CleanPreset(
    id: 'cocoapods_cache',
    name: 'CocoaPods cache',
    category: CleanCategory.other,
    riskLevel: RiskLevel.safe,
    base: 'library',
    path: 'Caches/CocoaPods',
    minBytesToShow: 20 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'homebrew_cache',
    name: 'Homebrew cache',
    category: CleanCategory.other,
    riskLevel: RiskLevel.safe,
    base: 'library',
    path: 'Caches/Homebrew',
    minBytesToShow: 50 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'jetbrains_caches',
    name: 'JetBrains IDE caches',
    category: CleanCategory.other,
    riskLevel: RiskLevel.safe,
    base: 'library',
    path: 'Caches/JetBrains',
    minBytesToShow: 50 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'vscode_cache',
    name: 'VS Code cache',
    category: CleanCategory.other,
    riskLevel: RiskLevel.safe,
    base: 'library',
    path: 'Caches/com.microsoft.VSCode',
    minBytesToShow: 20 * 1024 * 1024,
  ),

  // General system/user caches under Library (safe, shown in main tab).
  // None here; moved to advanced below for System cache tab.

  // --- System cache tab (RiskLevel.advanced): review before cleaning ---
  CleanPreset(
    id: 'library_caches_root',
    name: 'User Library caches',
    category: CleanCategory.systemCache,
    riskLevel: RiskLevel.advanced,
    base: 'library',
    path: 'Caches',
    minBytesToShow: 50 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'library_logs',
    name: 'User Library logs',
    category: CleanCategory.systemCache,
    riskLevel: RiskLevel.advanced,
    base: 'library',
    path: 'Logs',
    minBytesToShow: 20 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'user_trash',
    name: 'User Trash',
    category: CleanCategory.systemCache,
    riskLevel: RiskLevel.advanced,
    base: 'home',
    path: '.Trash',
    minBytesToShow: 50 * 1024 * 1024,
  ),
  CleanPreset(
    id: 'library_saved_state',
    name: 'Saved Application State',
    category: CleanCategory.systemCache,
    riskLevel: RiskLevel.advanced,
    base: 'library',
    path: 'Saved Application State',
    minBytesToShow: 20 * 1024 * 1024,
  ),
];

