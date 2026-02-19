import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../services/firebase_service.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class AppsScreen extends StatefulWidget {
  final String deviceId;
  const AppsScreen({super.key, required this.deviceId});

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<InstalledApp> _apps = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  String _searchQuery = '';
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = _firebaseService.getInstalledAppsStream(widget.deviceId).listen((apps) {
      if (mounted) {
        setState(() {
          _apps = apps;
          _isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _syncNow() async {
    setState(() => _isSyncing = true);
    try {
      final command = RemoteCommand(
        id: '',
        type: CommandType.syncData,
        data: {'target': 'apps'},
        status: CommandStatus.pending,
        createdAt: DateTime.now(),
      );
      await _firebaseService.sendRemoteCommand(widget.deviceId, command);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Sync command sent!'),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (_) {}
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _isSyncing = false);
  }

  List<InstalledApp> get _filteredApps {
    final list = _searchQuery.isEmpty
        ? _apps
        : _apps
            .where((a) =>
                a.appName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                a.packageName.toLowerCase().contains(_searchQuery.toLowerCase()))
            .toList();
    list.sort((a, b) => a.appName.compareTo(b.appName));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSyncing ? null : _syncNow,
        icon: _isSyncing
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Icon(Icons.sync_rounded),
        label: Text(_isSyncing ? 'Syncing...' : 'Sync Now'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const ClayLoadingState();

    return Container(
      color: AppTheme.clayBackground,
      child: Column(
        children: [
          ClaySearchField(
            hint: 'Search apps...',
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          Expanded(
            child: _filteredApps.isEmpty
                ? const ClayEmptyState(
                    icon: Icons.apps_rounded,
                    title: 'No Apps Found',
                  )
                : ListView.builder(
                    padding: EdgeInsets.only(bottom: 8.h),
                    itemCount: _filteredApps.length,
                    itemBuilder: (context, index) =>
                        _buildAppItem(_filteredApps[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppItem(InstalledApp app) {
    final color = _getCategoryColor(app.category);

    return ClayListTile(
      leading: ClayAvatar(
        color: color,
        child: Text(
          app.appName.isNotEmpty ? app.appName[0].toUpperCase() : '?',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 16.sp,
          ),
        ),
      ),
      title: Text(
        app.appName,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15.sp,
          color: AppTheme.textPrimaryLight,
        ),
      ),
      subtitle: Text(
        '${app.version ?? 'Unknown version'} • ${app.formattedSize}',
        style: TextStyle(fontSize: 12.sp, color: AppTheme.textSecondaryLight),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (app.isSystemApp)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: AppTheme.textSecondaryLight.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'System',
                style: TextStyle(
                  fontSize: 10.sp,
                  color: AppTheme.textSecondaryLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          SizedBox(width: 6.w),
          GestureDetector(
            onTap: () => _showBlockDialog(app),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.block_rounded,
                  color: AppTheme.error, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'social':
        return AppTheme.info;
      case 'game':
        return AppTheme.accentColor;
      case 'productivity':
        return AppTheme.success;
      case 'entertainment':
        return AppTheme.warning;
      case 'education':
        return AppTheme.secondaryColor;
      default:
        return AppTheme.textSecondaryLight;
    }
  }

  void _showBlockDialog(InstalledApp app) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: AppTheme.clayBase,
        title: const Text('Block App?',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text(
          'Are you sure you want to block ${app.appName}?',
          style: TextStyle(color: AppTheme.textSecondaryLight),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final blockedApp = BlockedApp(
                id: '',
                packageName: app.packageName,
                appName: app.appName,
                reason: 'Blocked by parent',
                blockedAt: DateTime.now(),
                isActive: true,
              );
              await FirebaseService().blockApp(widget.deviceId, blockedApp);
              Navigator.pop(context);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${app.appName} has been blocked'),
                    backgroundColor: AppTheme.error,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Block'),
          ),
        ],
      ),
    );
  }
}
