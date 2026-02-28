import 'dart:ui';

import 'package:flutter/material.dart';

import 'models.dart';
import 'storage_scanner.dart';

void main() {
  runApp(const MacCleanerApp());
}

class MacCleanerApp extends StatelessWidget {
  const MacCleanerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mac Cleaner',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3B82F6),
          brightness: Brightness.light,
        ),
        textTheme: Theme.of(context).textTheme.apply(
              fontFamily: 'SF Pro Text',
            ),
      ),
      home: const CleanerHomePage(),
    );
  }
}

class CleanerHomePage extends StatefulWidget {
  const CleanerHomePage({super.key});

  @override
  State<CleanerHomePage> createState() => _CleanerHomePageState();
}

class _CleanerHomePageState extends State<CleanerHomePage> {
  List<CleanGroup> _groups = <CleanGroup>[];
  bool _isScanning = false;
  bool _isCleaning = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _runScan();
  }

  Future<void> _runScan() async {
    setState(() {
      _isScanning = true;
      _errorMessage = null;
    });
    try {
      final groups = await StorageScanner.scanAll();
      setState(() {
        _groups = groups;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Scan failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
    }
  }

  Future<void> _cleanSelected() async {
    setState(() {
      _isCleaning = true;
      _errorMessage = null;
    });
    try {
      await StorageScanner.cleanSelected(_groups);
      await _runScan();
    } catch (e) {
      setState(() {
        _errorMessage = 'Clean failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isCleaning = false;
        });
      }
    }
  }

  int _selectedBytes() {
    int total = 0;
    for (final group in _groups) {
      for (final item in group.items) {
        if (item.isSelected && item.sizeBytes != null) {
          total += item.sizeBytes!;
        }
      }
    }
    return total;
  }

  int _totalBytes() {
    int total = 0;
    for (final group in _groups) {
      total += group.totalSizeBytes;
    }
    return total;
  }

  void _toggleGroupSelection(CleanGroup group, bool value) {
    setState(() {
      group.isSelected = value;
      for (final item in group.items) {
        item.isSelected = value;
      }
    });
  }

  void _toggleItemSelection(CleanItem item, bool value) {
    setState(() {
      item.isSelected = value;
      final parentGroup = _groups.firstWhere(
        (group) => group.items.contains(item),
      );
      parentGroup.isSelected =
          parentGroup.items.every((element) => element.isSelected);
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalBytes = _totalBytes();
    final selectedBytes = _selectedBytes();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            _HeaderBar(
              isScanning: _isScanning,
              onRescan: _runScan,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: _SummarySection(
                totalBytes: totalBytes,
                selectedBytes: selectedBytes,
                isCleaning: _isCleaning,
                onCleanSelected:
                    selectedBytes > 0 && !_isCleaning ? _cleanSelected : null,
              ),
            ),
            if (_errorMessage != null)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: _ErrorBanner(message: _errorMessage!),
              ),
            Expanded(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: _isScanning
                      ? const Center(
                          child: CircularProgressIndicator(),
                        )
                      : _groups.isEmpty
                          ? const Center(
                              child: Text(
                                'No removable caches found.\n'
                                'You are all clean!',
                                textAlign: TextAlign.center,
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemBuilder: (context, index) {
                                final group = _groups[index];
                                return _GroupTile(
                                  group: group,
                                  onGroupSelectionChanged: (value) =>
                                      _toggleGroupSelection(group, value),
                                  onItemSelectionChanged: _toggleItemSelection,
                                );
                              },
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 8),
                              itemCount: _groups.length,
                            ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderBar extends StatelessWidget {
  const _HeaderBar({
    required this.isScanning,
    required this.onRescan,
  });

  final bool isScanning;
  final Future<void> Function() onRescan;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Color(0x11000000),
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.cleaning_services_rounded,
            color: Color(0xFF3B82F6),
            size: 28,
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Mac Cleaner',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Analyze and clean Flutter & system caches',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
          const Spacer(),
          FilledButton.icon(
            onPressed: isScanning ? null : onRescan,
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
            icon: isScanning
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded, size: 18),
            label: Text(isScanning ? 'Scanning…' : 'Rescan'),
          ),
        ],
      ),
    );
  }
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({
    required this.totalBytes,
    required this.selectedBytes,
    required this.isCleaning,
    required this.onCleanSelected,
  });

  final int totalBytes;
  final int selectedBytes;
  final bool isCleaning;
  final Future<void> Function()? onCleanSelected;

  String _formatBytes(int bytes) {
    if (bytes <= 0) {
      return '0 B';
    }
    const units = <String>['B', 'KB', 'MB', 'GB', 'TB'];
    double size = bytes.toDouble();
    int unitIndex = 0;

    while (size >= 1024 && unitIndex < units.length - 1) {
      size /= 1024;
      unitIndex++;
    }

    return '${size.toStringAsFixed(1)} ${units[unitIndex]}';
  }

  @override
  Widget build(BuildContext context) {
    final totalLabel = _formatBytes(totalBytes);
    final selectedLabel = _formatBytes(selectedBytes);

    return Row(
      children: <Widget>[
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: <Color>[
                        Color(0xFF3B82F6),
                        Color(0xFF6366F1),
                      ],
                    ),
                  ),
                  child: const Icon(
                    Icons.shield_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Potential cleanup',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        totalLabel,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        selectedBytes > 0
                            ? '$selectedLabel selected'
                            : 'Select items to clean',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          height: 64,
          child: FilledButton(
            onPressed: onCleanSelected,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: isCleaning
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const <Widget>[
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      SizedBox(width: 8),
                      Text('Cleaning…'),
                    ],
                  )
                : Text(
                    selectedBytes > 0 ? 'Clean selected' : 'Select items',
                  ),
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.error_outline_rounded,
            color: Colors.red.shade400,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                color: Colors.red.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({
    required this.group,
    required this.onGroupSelectionChanged,
    required this.onItemSelectionChanged,
  });

  final CleanGroup group;
  final void Function(bool value) onGroupSelectionChanged;
  final void Function(CleanItem item, bool value) onItemSelectionChanged;

  String _formatBytes(int bytes) {
    if (bytes <= 0) {
      return '0 B';
    }
    const units = <String>['B', 'KB', 'MB', 'GB', 'TB'];
    double size = bytes.toDouble();
    int unitIndex = 0;

    while (size >= 1024 && unitIndex < units.length - 1) {
      size /= 1024;
      unitIndex++;
    }

    return '${size.toStringAsFixed(1)} ${units[unitIndex]}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sizeLabel = _formatBytes(group.totalSizeBytes);
    final itemCount = group.items.length;

    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      childrenPadding: const EdgeInsets.only(
        left: 44,
        right: 12,
        bottom: 8,
      ),
      backgroundColor: Colors.grey.shade50,
      collapsedBackgroundColor: Colors.transparent,
      leading: Checkbox(
        value: group.isSelected,
        onChanged: (value) {
          if (value != null) {
            onGroupSelectionChanged(value);
          }
        },
      ),
      title: Row(
        children: <Widget>[
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: group.category.color.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              group.category.icon,
              size: 16,
              color: group.category.color,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  group.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$itemCount item${itemCount == 1 ? '' : 's'} • $sizeLabel',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      children: group.items.map((item) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: <Widget>[
              Checkbox(
                value: item.isSelected,
                onChanged: (value) {
                  if (value != null) {
                    onItemSelectionChanged(item, value);
                  }
                },
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.path,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _formatBytes(item.sizeBytes ?? 0),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
