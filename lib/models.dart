import 'package:flutter/material.dart';

enum CleanCategory {
  flutter,
  xcode,
  android,
  node,
  systemCache,
  other,
}

class CleanItem {
  CleanItem({
    required this.name,
    required this.path,
    required this.category,
    this.presetId,
    this.sizeBytes,
    this.isSelected = false,
  });

  final String name;
  final String path;
  final CleanCategory category;
  final String? presetId;
  int? sizeBytes;
  bool isSelected;
}

class CleanGroup {
  CleanGroup({
    required this.name,
    required this.category,
    required this.items,
  }) : isSelected = false;

  final String name;
  final CleanCategory category;
  final List<CleanItem> items;
  bool isSelected;

  int get totalSizeBytes {
    int total = 0;
    for (final item in items) {
      if (item.sizeBytes != null) {
        total += item.sizeBytes!;
      }
    }
    return total;
  }
}

extension CleanCategoryPresentation on CleanCategory {
  String get label {
    switch (this) {
      case CleanCategory.flutter:
        return 'Flutter & Dart';
      case CleanCategory.xcode:
        return 'Xcode & iOS';
      case CleanCategory.android:
        return 'Android & Gradle';
      case CleanCategory.node:
        return 'Node & Web';
      case CleanCategory.systemCache:
        return 'System caches';
      case CleanCategory.other:
        return 'Other';
    }
  }

  IconData get icon {
    switch (this) {
      case CleanCategory.flutter:
        return Icons.flutter_dash_rounded;
      case CleanCategory.xcode:
        return Icons.phone_iphone_rounded;
      case CleanCategory.android:
        return Icons.android_rounded;
      case CleanCategory.node:
        return Icons.web_asset_rounded;
      case CleanCategory.systemCache:
        return Icons.storage_rounded;
      case CleanCategory.other:
        return Icons.folder_rounded;
    }
  }

  Color get color {
    switch (this) {
      case CleanCategory.flutter:
        return const Color(0xFF3B82F6);
      case CleanCategory.xcode:
        return const Color(0xFF6366F1);
      case CleanCategory.android:
        return const Color(0xFF22C55E);
      case CleanCategory.node:
        return const Color(0xFFF97316);
      case CleanCategory.systemCache:
        return const Color(0xFF0EA5E9);
      case CleanCategory.other:
        return const Color(0xFF6B7280);
    }
  }
}

