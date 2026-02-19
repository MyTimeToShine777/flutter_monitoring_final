import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../../services/firebase_service.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class WiFiScreen extends StatefulWidget {
  final String deviceId;
  const WiFiScreen({super.key, required this.deviceId});

  @override
  State<WiFiScreen> createState() => _WiFiScreenState();
}

class _WiFiScreenState extends State<WiFiScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<WiFiNetwork> _networks = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = _firebaseService.getWiFiNetworksStream(widget.deviceId).listen((networks) {
      if (mounted) {
        setState(() {
          _networks = networks;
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
        data: {'target': 'wifi'},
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
    if (_networks.isEmpty) {
      return const ClayEmptyState(
        icon: Icons.wifi_rounded,
        title: 'No WiFi Networks',
        subtitle: 'WiFi networks will appear here when synced',
      );
    }

    return Container(
      color: AppTheme.clayBackground,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        itemCount: _networks.length,
        itemBuilder: (context, index) =>
            _buildNetworkItem(_networks[index]),
      ),
    );
  }

  Widget _buildNetworkItem(WiFiNetwork network) {
    final color = network.isSecure ? AppTheme.success : AppTheme.warning;

    return ClayListTile(
      isThreeLine: true,
      leading: ClayAvatar(
        color: color,
        child: Icon(
          network.isSecure ? Icons.wifi_lock_rounded : Icons.wifi_rounded,
          color: color,
          size: 20,
        ),
      ),
      title: Text(
        network.ssid,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15.sp,
          color: AppTheme.textPrimaryLight,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Security: ${network.securityType}',
            style: TextStyle(fontSize: 12.sp, color: AppTheme.textSecondaryLight),
          ),
          Text(
            'Last connected: ${DateFormat('MMM d, h:mm a').format(network.lastConnected)}',
            style: TextStyle(fontSize: 12.sp, color: AppTheme.textSecondaryLight),
          ),
        ],
      ),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            network.signalBars,
            style: TextStyle(fontSize: 14.sp),
          ),
          SizedBox(height: 2.h),
          Text(
            '${network.connectionCount}x',
            style: TextStyle(fontSize: 11.sp, color: AppTheme.textSecondaryLight),
          ),
        ],
      ),
    );
  }
}
