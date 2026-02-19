import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../../services/firebase_service.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class KeystrokesScreen extends StatefulWidget {
  final String deviceId;
  const KeystrokesScreen({super.key, required this.deviceId});

  @override
  State<KeystrokesScreen> createState() => _KeystrokesScreenState();
}

class _KeystrokesScreenState extends State<KeystrokesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirebaseService _firebaseService = FirebaseService();
  List<KeystrokeLog> _keystrokes = [];
  List<KeywordAlert> _alerts = [];
  List<AlertTrigger> _triggers = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  StreamSubscription? _keystrokeSub;
  StreamSubscription? _alertsSub;
  StreamSubscription? _triggersSub;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _keystrokeSub = _firebaseService.getKeystrokeLogsStream(widget.deviceId).listen((keystrokes) {
      if (mounted) setState(() { _keystrokes = keystrokes; _isLoading = false; });
    });
    _alertsSub = _firebaseService.getKeywordAlertsStream(widget.deviceId).listen((alerts) {
      if (mounted) setState(() => _alerts = alerts);
    });
    _triggersSub = _firebaseService.getAlertTriggersStream(widget.deviceId).listen((triggers) {
      if (mounted) setState(() => _triggers = triggers);
    });
  }

  @override
  void dispose() {
    _keystrokeSub?.cancel();
    _alertsSub?.cancel();
    _triggersSub?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _syncNow() async {
    setState(() => _isSyncing = true);
    try {
      final command = RemoteCommand(
        id: '',
        type: CommandType.syncData,
        data: {'target': 'keystrokes'},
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
    return Container(
      color: AppTheme.clayBackground,
      child: Column(
        children: [
          Container(
            margin: EdgeInsets.all(12.w),
            decoration: AppTheme.claySunken(radius: 14),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              labelColor: Colors.white,
              unselectedLabelColor: AppTheme.textSecondaryLight,
              dividerColor: Colors.transparent,
              padding: const EdgeInsets.all(4),
              tabs: const [
                Tab(text: 'Keystrokes'),
                Tab(text: 'Alerts'),
                Tab(text: 'Triggers'),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const ClayLoadingState()
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildKeystrokesTab(),
                      _buildAlertsTab(),
                      _buildTriggersTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeystrokesTab() {
    if (_keystrokes.isEmpty) {
      return const ClayEmptyState(
        icon: Icons.keyboard_rounded,
        title: 'No Keystroke Data',
      );
    }
    return ListView.builder(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      itemCount: _keystrokes.length,
      itemBuilder: (context, index) {
        final log = _keystrokes[index];
        return ClayListTile(
          leading: ClayAvatar(
            color: AppTheme.primaryColor,
            size: 40,
            child: const Icon(Icons.keyboard_rounded,
                color: Colors.white, size: 18),
          ),
          title: Text(
            log.text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.sp,
              color: AppTheme.textPrimaryLight,
            ),
          ),
          subtitle: Text(
            '${log.appName} • ${log.windowTitle ?? ''}',
            style: TextStyle(
                fontSize: 12.sp, color: AppTheme.textSecondaryLight),
          ),
          trailing: Text(
            DateFormat('h:mm a').format(log.timestamp),
            style: TextStyle(
                fontSize: 11.sp, color: AppTheme.textSecondaryLight),
          ),
        );
      },
    );
  }

  Widget _buildAlertsTab() {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.all(12.w),
          child: GestureDetector(
            onTap: _showAddAlertDialog,
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 14.h),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.3),
                    offset: const Offset(0, 4),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                  SizedBox(width: 8.w),
                  Text(
                    'Add Keyword Alert',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: _alerts.isEmpty
              ? const ClayEmptyState(
                  icon: Icons.notifications_active_rounded,
                  title: 'No Keyword Alerts Set',
                )
              : ListView.builder(
                  padding: EdgeInsets.only(bottom: 8.h),
                  itemCount: _alerts.length,
                  itemBuilder: (context, index) {
                    final alert = _alerts[index];
                    return ClayListTile(
                      leading: ClayAvatar(
                        color: AppTheme.warning,
                        size: 40,
                        child: const Icon(Icons.notifications_active_rounded,
                            color: Colors.white, size: 18),
                      ),
                      title: Text(
                        alert.keyword,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15.sp,
                          color: AppTheme.textPrimaryLight,
                        ),
                      ),
                      subtitle: alert.category != null
                          ? Text(
                              'Category: ${alert.category}',
                              style: TextStyle(
                                  fontSize: 12.sp,
                                  color: AppTheme.textSecondaryLight),
                            )
                          : null,
                      trailing: IconButton(
                        icon: Icon(Icons.delete_rounded,
                            color: AppTheme.error, size: 20),
                        onPressed: () async {
                          await _firebaseService.removeKeywordAlert(
                            widget.deviceId,
                            alert.id,
                          );
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildTriggersTab() {
    if (_triggers.isEmpty) {
      return const ClayEmptyState(
        icon: Icons.warning_rounded,
        title: 'No Alerts Triggered',
        subtitle: 'Triggered alerts will appear here',
      );
    }
    return ListView.builder(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      itemCount: _triggers.length,
      itemBuilder: (context, index) {
        final trigger = _triggers[index];
        return Container(
          margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 5.h),
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: trigger.isRead
                ? AppTheme.clayBase
                : AppTheme.error.withOpacity(0.08),
            borderRadius: BorderRadius.circular(16),
            border: trigger.isRead
                ? null
                : Border.all(color: AppTheme.error.withOpacity(0.2)),
            boxShadow: AppTheme.clayFlat(radius: 16).boxShadow,
          ),
          child: Row(
            children: [
              ClayAvatar(
                color: AppTheme.error,
                size: 40,
                child: const Icon(Icons.warning_rounded,
                    color: Colors.white, size: 18),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Keyword: ${trigger.keyword}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.sp,
                        color: AppTheme.textPrimaryLight,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Matched: ${trigger.matchedText}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppTheme.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                DateFormat('MMM d, h:mm a').format(trigger.triggeredAt),
                style: TextStyle(
                    fontSize: 11.sp, color: AppTheme.textSecondaryLight),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddAlertDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: AppTheme.clayBase,
        title: const Text('Add Keyword Alert',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: Container(
          decoration: AppTheme.claySunken(radius: 14),
          child: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'Enter keyword to monitor',
              border: InputBorder.none,
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                final alert = KeywordAlert(
                  id: '',
                  keyword: controller.text.trim(),
                  category: null,
                  isActive: true,
                  createdAt: DateTime.now(),
                );
                await _firebaseService.addKeywordAlert(
                  widget.deviceId,
                  alert,
                );
                Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
