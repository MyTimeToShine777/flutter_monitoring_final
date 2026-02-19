import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../../services/firebase_service.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class CallsScreen extends StatefulWidget {
  final String deviceId;
  const CallsScreen({super.key, required this.deviceId});

  @override
  State<CallsScreen> createState() => _CallsScreenState();
}

class _CallsScreenState extends State<CallsScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<CallLogEntry> _calls = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = _firebaseService.getCallLogsStreamLive(widget.deviceId).listen((calls) {
      if (mounted) {
        setState(() {
          _calls = calls;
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
        data: {'target': 'calls'},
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
    if (_isLoading) return const ClayLoadingState();
    if (_calls.isEmpty) {
      return const ClayEmptyState(
        icon: Icons.call_rounded,
        title: 'No Call Logs',
        subtitle: 'Call history will appear here when synced',
      );
    }

    return Container(
      color: AppTheme.clayBackground,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        itemCount: _calls.length,
        itemBuilder: (context, index) => _buildCallItem(_calls[index]),
      ),
    );
  }

  Widget _buildCallItem(CallLogEntry call) {
    IconData icon;
    Color color;

    switch (call.type) {
      case CallType.incoming:
        icon = Icons.call_received_rounded;
        color = AppTheme.success;
        break;
      case CallType.outgoing:
        icon = Icons.call_made_rounded;
        color = AppTheme.info;
        break;
      case CallType.missed:
        icon = Icons.call_missed_rounded;
        color = AppTheme.error;
        break;
      case CallType.rejected:
        icon = Icons.call_end_rounded;
        color = AppTheme.warning;
        break;
      default:
        icon = Icons.call_rounded;
        color = AppTheme.textSecondaryLight;
    }

    return ClayListTile(
      leading: ClayAvatar(
        color: color,
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        call.displayName,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15.sp,
          color: AppTheme.textPrimaryLight,
        ),
      ),
      subtitle: Row(
        children: [
          Text(
            call.typeLabel,
            style: TextStyle(
              fontSize: 12.sp,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (call.duration > 0) ...[
            SizedBox(width: 8.w),
            Text(
              '• ${call.formattedDuration}',
              style: TextStyle(fontSize: 12.sp, color: AppTheme.textSecondaryLight),
            ),
          ],
        ],
      ),
      trailing: Text(
        DateFormat('MMM d, h:mm a').format(call.timestamp),
        style: TextStyle(fontSize: 11.sp, color: AppTheme.textSecondaryLight),
      ),
    );
  }
}
