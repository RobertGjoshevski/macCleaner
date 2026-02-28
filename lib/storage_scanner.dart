import 'dart:io';

import 'package:flutter/foundation.dart';

import 'cache_presets.dart';
import 'models.dart';

/// Result of a full scan: safe groups (main tab) and system cache groups (review tab).
class ScanResult {
  const ScanResult({
    required this.safeGroups,
    required this.systemCacheGroups,
  });

  final List<CleanGroup> safeGroups;
  final List<CleanGroup> systemCacheGroups;
}

class StorageScanner {
  const StorageScanner._();

  static Future<ScanResult> scanAll() async {
    final rawHome = Platform.environment['HOME'] ?? '';
    final home = _resolveHome(rawHome);
    final library = '$home/Library';

    debugPrint('StorageScanner: starting scan');
    debugPrint('StorageScanner: rawHome=$rawHome');
    debugPrint('StorageScanner: resolvedHome=$home');
    debugPrint('StorageScanner: library=$library');

    final projectRoots = await _discoverProjectRoots(home);
    debugPrint(
      'StorageScanner: discovered project roots (${projectRoots.length}):\n'
      '${projectRoots.join('\n')}',
    );

    final safeGroups = await _scanWithRiskLevel(
      home: home,
      library: library,
      projectRoots: projectRoots,
      riskLevel: RiskLevel.safe,
    );
    final systemCacheGroups = await _scanWithRiskLevel(
      home: home,
      library: library,
      projectRoots: projectRoots,
      riskLevel: RiskLevel.advanced,
    );

    return ScanResult(
      safeGroups: safeGroups,
      systemCacheGroups: systemCacheGroups,
    );
  }

  static Future<List<CleanGroup>> _scanWithRiskLevel({
    required String home,
    required String library,
    required List<String> projectRoots,
    required RiskLevel riskLevel,
  }) async {
    final allItems = <CleanItem>[];

    for (final preset in kAllPresets) {
      if (preset.riskLevel != riskLevel) {
        continue;
      }

      if (preset.isProjectScoped) {
        for (final root in projectRoots) {
          final resolvedPath = '$root/${preset.path}';
          final projectName = _projectNameFromPath(root);
          debugPrint(
            'StorageScanner: preset=${preset.id} (project) -> $resolvedPath',
          );
          allItems.add(
            CleanItem(
              name: '${preset.name} – $projectName',
              path: resolvedPath,
              category: preset.category,
              presetId: preset.id,
            ),
          );
        }
      } else {
        String basePath;
        switch (preset.base) {
          case 'home':
            basePath = home;
            break;
          case 'library':
            basePath = library;
            break;
          default:
            basePath = home;
        }
        final resolvedPath = '$basePath/${preset.path}';
        debugPrint(
          'StorageScanner: preset=${preset.id} (base=${preset.base}) -> $resolvedPath',
        );
        allItems.add(
          CleanItem(
            name: preset.name,
            path: resolvedPath,
            category: preset.category,
            presetId: preset.id,
          ),
        );
      }
    }

    final existingItems = <CleanItem>[];
    for (final item in allItems) {
      final directory = Directory(item.path);
      if (!await directory.exists()) {
        debugPrint('StorageScanner: missing ${item.path}');
        continue;
      }

      final preset = kAllPresets
          .where((element) => element.id == item.presetId)
          .cast<CleanPreset?>()
          .firstWhere((element) => element != null, orElse: () => null);

      final size = await _computeDirectorySize(
        directory,
        allowedExtensions: preset?.fileExtensions,
      );

      if (size == null || size <= 0) {
        debugPrint('StorageScanner: empty ${item.path}');
        continue;
      }

      final minThreshold = preset?.minBytesToShow ?? 0;
      if (size < minThreshold) {
        debugPrint(
          'StorageScanner: below threshold (${minThreshold} B) ${item.path} -> ${size} B',
        );
        continue;
      }

      item.sizeBytes = size;
      debugPrint(
        'StorageScanner: add item ${item.path} size=${item.sizeBytes} B preset=${item.presetId}',
      );
      existingItems.add(item);
    }

    final groupsMap = <CleanCategory, List<CleanItem>>{};
    for (final item in existingItems) {
      groupsMap.putIfAbsent(item.category, () => <CleanItem>[]).add(item);
    }

    final groups = <CleanGroup>[];
    groupsMap.forEach((category, items) {
      items.sort(
        (a, b) => (b.sizeBytes ?? 0).compareTo(a.sizeBytes ?? 0),
      );
      groups.add(
        CleanGroup(
          name: category.label,
          category: category,
          items: items,
        ),
      );
    });

    groups.sort(
      (a, b) => b.totalSizeBytes.compareTo(a.totalSizeBytes),
    );

    return groups;
  }

  static Future<void> cleanSelected(List<CleanGroup> groups) async {
    for (final group in groups) {
      for (final item in group.items) {
        if (!item.isSelected) {
          continue;
        }
        final directory = Directory(item.path);
        if (!await directory.exists()) {
          continue;
        }
        try {
          await directory.delete(recursive: true);
        } catch (_) {
          // If delete fails we just skip; UI will show updated sizes on rescan.
        }
      }
    }
  }

  static Future<List<String>> _discoverProjectRoots(String home) async {
    final candidates = <Directory>[
      Directory('$home/Flutter'),
      Directory('$home/Projects'),
      Directory('$home/Developer'),
      Directory('$home/Desktop'),
      Directory('$home/Documents'),
    ];

    final roots = <String>{};

    for (final root in candidates) {
      if (!await root.exists()) {
        continue;
      }
      try {
        await for (final entity in root.list(
          recursive: true,
          followLinks: false,
        )) {
          if (entity is! File) {
            continue;
          }
          final name = entity.path;
          if (name.endsWith('pubspec.yaml') ||
              name.endsWith('package.json') ||
              name.endsWith('android/app/build.gradle') ||
              name.endsWith('Podfile')) {
            final dir = entity.parent;
            roots.add(dir.path);
          }
        }
      } catch (e) {
        // Skip directories the OS denies access to (e.g. "Operation not permitted"
        // without Full Disk Access, or sandbox restrictions).
        debugPrint(
          'StorageScanner: cannot list ${root.path}: $e',
        );
      }
    }

    return roots.toList();
  }

  static String _resolveHome(String rawHome) {
    const containerMarker = '/Library/Containers/';
    final index = rawHome.indexOf(containerMarker);
    if (index == -1) {
      return rawHome;
    }
    return rawHome.substring(0, index);
  }

  static String _projectNameFromPath(String root) {
    final parts = root.split(Platform.pathSeparator)
      ..removeWhere((segment) => segment.isEmpty);
    if (parts.isEmpty) {
      return root;
    }
    return parts.last;
  }

  static Future<int?> _computeDirectorySize(
    Directory directory, {
    List<String>? allowedExtensions,
  }) async {
    int total = 0;
    try {
      await for (final entity in directory.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File) {
          if (allowedExtensions != null && allowedExtensions.isNotEmpty) {
            final path = entity.path.toLowerCase();
            final matches = allowedExtensions.any(
              (ext) => path.endsWith(ext.toLowerCase()),
            );
            if (!matches) {
              continue;
            }
          }
          try {
            final length = await entity.length();
            total += length;
          } catch (_) {
            // Ignore unreadable files.
          }
        }
      }
    } catch (_) {
      return null;
    }
    return total;
  }
}

