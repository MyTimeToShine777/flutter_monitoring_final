import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/tracking/tracking_bloc.dart';
import '../blocs/tracking/tracking_event.dart';
import '../blocs/tracking/tracking_state.dart';
import '../services/native_data_service.dart'; // Import this
import '../services/tracking_service.dart';

class StatusScreen extends StatelessWidget {
  const StatusScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TrackingBloc(),
      child: const StatusScreenContent(),
    );
  }
}

class StatusScreenContent extends StatefulWidget {
  const StatusScreenContent({Key? key}) : super(key: key);

  @override
  State<StatusScreenContent> createState() => _StatusScreenContentState();
}

class _StatusScreenContentState extends State<StatusScreenContent>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  Timer? _statusTimer;
  bool _isProtectionActive = true;
  Map<String, dynamic> _deviceInfo = {};

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _loadDeviceInfo();
    _startTracking();
    _startStatusUpdates();
  }

  Future<void> _loadDeviceInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _deviceInfo = {
        'deviceName': prefs.getString('device_name') ?? 'Unknown Device',
        'deviceModel': prefs.getString('device_model') ?? 'Android',
        'deviceId': prefs.getString('device_id') ?? '',
        'parentId': prefs.getString('parent_id') ?? '',
      };
    });
  }

  void _startTracking() {
    final authState = context.read<ChildAuthBloc>().state;
    if (authState.deviceId != null) {
      // ** FIX: The service now handles its own initialization. **
      // We just need to ensure the foreground service is started.
      TrackingService().startBackgroundTracking();

      context.read<TrackingBloc>().add(TrackingStarted(
            deviceId: authState.deviceId!,
            parentId: _deviceInfo['parentId'] ?? '',
          ));
    }
  }

  void _startStatusUpdates() {
    _statusTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _updateStatus();
    });
  }

  Future<void> _updateStatus() async {
    // Update device status in background
    final trackingService = TrackingService();
    await trackingService.updateStatus();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _statusTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF667eea),
              const Color(0xFF764ba2),
              Colors.deepPurple.shade900,
            ],
          ),
        ),
        child: SafeArea(
          child: BlocBuilder<TrackingBloc, TrackingState>(
            builder: (context, state) {
              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: _buildHeader(),
                  ),
                  SliverToBoxAdapter(
                    child: _buildStatusCard(state),
                  ),
                  SliverToBoxAdapter(
                    child: _buildFeaturesGrid(),
                  ),
                  SliverToBoxAdapter(
                    child: _buildActivityLog(),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.all(24.w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SafeGuard',
                style: TextStyle(
                  fontSize: 24.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                _deviceInfo['deviceName'] ?? 'Device',
                style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.white.withOpacity(0.7),
                ),
              ),
            ],
          ),
          GestureDetector(
            onTap: () => _showSettingsMenu(),
            child: Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                Icons.settings,
                color: Colors.white,
                size: 24.w,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(TrackingState state) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Container(
        padding: EdgeInsets.all(24.w),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white.withOpacity(0.15),
              Colors.white.withOpacity(0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
          ),
        ),
        child: Column(
          children: [
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                return Container(
                  width: 100.w,
                  height: 100.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: _isProtectionActive
                          ? [Colors.green.shade400, Colors.green.shade600]
                          : [Colors.red.shade400, Colors.red.shade600],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (_isProtectionActive ? Colors.green : Colors.red)
                            .withOpacity(0.3 + (_pulseController.value * 0.3)),
                        blurRadius: 30,
                        spreadRadius: 5 + (_pulseController.value * 5),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isProtectionActive ? Icons.shield : Icons.shield_outlined,
                    color: Colors.white,
                    size: 50.w,
                  ),
                );
              },
            ),
            SizedBox(height: 20.h),
            Text(
              _isProtectionActive ? 'Protection Active' : 'Protection Paused',
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Your device is being monitored for safety',
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.white.withOpacity(0.7),
              ),
            ),
            SizedBox(height: 24.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatusIndicator(
                  Icons.location_on,
                  'Location',
                  state.lastLocation != null,
                ),
                _buildStatusIndicator(
                  Icons.battery_full,
                  'Battery',
                  state.batteryLevel != null,
                ),
                _buildStatusIndicator(
                  Icons.apps,
                  'Apps',
                  state.appUsage.isNotEmpty,
                ),
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildStatusIndicator(IconData icon, String label, bool isActive) {
    return Column(
      children: [
        Container(
          width: 50.w,
          height: 50.w,
          decoration: BoxDecoration(
            color: isActive
                ? Colors.green.withOpacity(0.2)
                : Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Icon(
            icon,
            color: isActive
                ? Colors.green.shade400
                : Colors.white.withOpacity(0.5),
            size: 24.w,
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.sp,
            color: Colors.white.withOpacity(0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturesGrid() {
    final features = [
      {
        'icon': Icons.location_on,
        'label': 'GPS Tracking',
        'color': Colors.blue
      },
      {'icon': Icons.message, 'label': 'SMS Monitor', 'color': Colors.green},
      {'icon': Icons.call, 'label': 'Call Logs', 'color': Colors.orange},
      {'icon': Icons.apps, 'label': 'App Usage', 'color': Colors.purple},
      {'icon': Icons.keyboard, 'label': 'Keylogger', 'color': Colors.red},
      {'icon': Icons.wifi, 'label': 'WiFi History', 'color': Colors.cyan},
    ];

    return Padding(
      padding: EdgeInsets.all(24.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Active Features',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 16.h),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12.w,
              mainAxisSpacing: 12.w,
              childAspectRatio: 0.85,
            ),
            itemCount: features.length,
            itemBuilder: (context, index) {
              final feature = features[index];
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 50.w,
                      height: 50.w,
                      decoration: BoxDecoration(
                        color: (feature['color'] as Color).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(
                        feature['icon'] as IconData,
                        color: feature['color'] as Color,
                        size: 28.w,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      feature['label'] as String,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.white.withOpacity(0.8),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
                  .animate()
                  .fadeIn(delay: (index * 100).ms, duration: 400.ms)
                  .scale(
                      begin: const Offset(0.8, 0.8), end: const Offset(1, 1));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActivityLog() {
    final activities = [
      {'time': '2 min ago', 'activity': 'Location updated'},
      {'time': '5 min ago', 'activity': 'Battery status synced'},
      {'time': '10 min ago', 'activity': 'App usage data sent'},
      {'time': '15 min ago', 'activity': 'Device status: Online'},
    ];

    return Padding(
      padding: EdgeInsets.all(24.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Activity',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 16.h),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: activities.length,
            itemBuilder: (context, index) {
              final activity = activities[index];
              return Container(
                margin: EdgeInsets.only(bottom: 12.h),
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 8.w,
                      height: 8.w,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.green,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(
                        activity['activity'] as String,
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ),
                    Text(
                      activity['time'] as String,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.white.withOpacity(0.5),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    ).animate().fadeIn(delay: 1000.ms);
  }

  void _showSettingsMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          margin: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: const Color(0xFF2c2f3d),
            borderRadius: BorderRadius.circular(24.r),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildMenuTile(
                'Permissions',
                Icons.security,
                () {
                  Navigator.of(context).pop();
                  showDialog(
                    context: this.context,
                    builder: (_) => const _PermissionStatusDialog(),
                  );
                },
              ),
              const Divider(color: Colors.white12, height: 1),
              _buildMenuTile(
                'Hide App from Launcher',
                Icons.visibility_off,
                () {
                  Navigator.of(context).pop();
                  NativeDataService.hideFromLauncher();
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(
                      content: Text('App hidden. Dial *#7378# to reopen.'),
                    ),
                  );
                },
              ),
              const Divider(color: Colors.white12, height: 1),
              _buildMenuTile(
                'Unpair Device',
                Icons.link_off,
                () {
                  context.read<ChildAuthBloc>().add(const ChildAuthSignedOut());
                },
                isDestructive: true,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMenuTile(
    String title,
    IconData icon,
    VoidCallback? onPressed, {
    bool isDestructive = false,
  }) {
    return ListTile(
      leading: Icon(icon,
          color: isDestructive
              ? Colors.red.shade400
              : Colors.white.withOpacity(0.8)),
      title: Text(
        title,
        style: TextStyle(
          color: isDestructive ? Colors.red.shade400 : Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onPressed,
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.sp,
              color: Colors.white.withOpacity(0.6),
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            value,
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeviceInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        title: const Text(
          'Device Information',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow(
                'Device Name', _deviceInfo['deviceName'] ?? 'Unknown'),
            _buildInfoRow(
                'Device Model', _deviceInfo['deviceModel'] ?? 'Unknown'),
            _buildInfoRow('Device ID', _deviceInfo['deviceId'] ?? 'Unknown'),
            _buildInfoRow(
                'Status', _isProtectionActive ? 'Active' : 'Inactive'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showUnpairConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        title: const Text(
          'Unpair Device?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'This will stop all monitoring and remove this device from the parent app. Are you sure?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<ChildAuthBloc>().add(const ChildAuthSignedOut());
              // Restart app
              SystemNavigator.pop();
            },
            child: const Text(
              'Unpair',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionStatusDialog extends StatefulWidget {
  const _PermissionStatusDialog();

  @override
  State<_PermissionStatusDialog> createState() =>
      _PermissionStatusDialogState();
}

class _PermissionStatusDialogState extends State<_PermissionStatusDialog>
    with WidgetsBindingObserver {
  Map<String, bool> _permissions = {};
  bool _isLoading = true;
  bool _isGranting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Auto-recheck when coming back from system settings
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  Future<void> _checkPermissions() async {
    final perms = await NativeDataService.checkPermissions();
    if (mounted) {
      setState(() {
        _permissions = perms.map((key, value) => MapEntry(key, value as bool));
        _isLoading = false;
      });
    }
  }

  Future<void> _grantAll() async {
    setState(() => _isGranting = true);

    // 1. Request all standard runtime permissions first
    await NativeDataService.requestAllPermissions();

    // 2. Short delay to allow system dialog to process
    await Future.delayed(const Duration(milliseconds: 500));

    // 3. Re-check to see what's still missing
    await _checkPermissions();

    // 4. If storage management is not granted, open settings
    if (_permissions['storageManagement'] == false) {
      await NativeDataService.openStorageManagementSettings();
      // User will come back via didChangeAppLifecycleState
    }

    // 5. If accessibility is not granted, open settings
    if (_permissions['accessibility'] == false) {
      await NativeDataService.openAccessibilitySettings();
    }

    // 6. If usage access is not granted, open settings
    if (_permissions['usageAccess'] == false) {
      await NativeDataService.openUsageAccessSettings();
    }

    if (mounted) setState(() => _isGranting = false);
  }

  @override
  Widget build(BuildContext context) {
    final grantedCount = _permissions.values.where((v) => v).length;
    final totalCount = _permissions.length;

    return AlertDialog(
      backgroundColor: const Color(0xFF353849),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Text('Permission Status',
              style: TextStyle(color: Colors.white)),
          const Spacer(),
          if (!_isLoading)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: grantedCount == totalCount
                    ? Colors.greenAccent.withOpacity(0.2)
                    : Colors.orangeAccent.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$grantedCount/$totalCount',
                style: TextStyle(
                  color: grantedCount == totalCount
                      ? Colors.greenAccent
                      : Colors.orangeAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      content: _isLoading
          ? const SizedBox(
              height: 100,
              child: Center(child: CircularProgressIndicator()))
          : SizedBox(
              width: double.maxFinite,
              child: ListView(
                shrinkWrap: true,
                children: _permissions.entries.map((entry) {
                  return _buildPermissionTile(
                    entry.key,
                    entry.value,
                  );
                }).toList(),
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        IconButton(
          onPressed: _isLoading ? null : _checkPermissions,
          icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
          tooltip: 'Refresh',
        ),
        ElevatedButton.icon(
          onPressed: _isGranting ? null : _grantAll,
          icon: _isGranting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.security_rounded, size: 18),
          label: Text(_isGranting ? 'Granting...' : 'Grant All'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF667EEA),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  Widget _buildPermissionTile(String name, bool isGranted) {
    VoidCallback? onPressed;
    String hint = 'Tap to enable';

    if (!isGranted) {
      if (name == 'accessibility') {
        hint = 'Opens Accessibility settings';
        onPressed = () async {
          await NativeDataService.openAccessibilitySettings();
          // Auto-recheck happens via didChangeAppLifecycleState
        };
      } else if (name == 'usageAccess') {
        hint = 'Opens Usage Access settings';
        onPressed = () async {
          await NativeDataService.openUsageAccessSettings();
        };
      } else if (name == 'storageManagement') {
        hint = 'Opens File Access settings';
        onPressed = () async {
          await NativeDataService.openStorageManagementSettings();
        };
      } else {
        onPressed = () async {
          await NativeDataService.requestAllPermissions();
          await Future.delayed(const Duration(milliseconds: 500));
          _checkPermissions();
        };
      }
    }

    // Prettify the name
    final displayName = name
        .replaceAllMapped(RegExp(r'[A-Z]'), (match) => ' ${match.group(0)}')
        .trim();
    final capitalizedName = displayName.isNotEmpty
        ? '${displayName[0].toUpperCase()}${displayName.substring(1)}'
        : displayName;

    return ListTile(
      leading: Icon(
        _getPermissionIcon(name),
        color: isGranted ? Colors.greenAccent : Colors.redAccent,
        size: 22,
      ),
      title: Text(
        capitalizedName,
        style: const TextStyle(color: Colors.white, fontSize: 14),
      ),
      trailing: Icon(
        isGranted ? Icons.check_circle : Icons.cancel,
        color: isGranted ? Colors.greenAccent : Colors.redAccent,
      ),
      onTap: onPressed,
      subtitle: !isGranted && onPressed != null
          ? Text(hint,
              style: const TextStyle(color: Colors.white70, fontSize: 12))
          : null,
    );
  }

  IconData _getPermissionIcon(String name) {
    switch (name) {
      case 'sms': return Icons.message_rounded;
      case 'callLog': return Icons.call_rounded;
      case 'contacts': return Icons.contacts_rounded;
      case 'location': return Icons.location_on_rounded;
      case 'camera': return Icons.camera_alt_rounded;
      case 'microphone': return Icons.mic_rounded;
      case 'storage': return Icons.folder_rounded;
      case 'storageManagement': return Icons.sd_storage_rounded;
      case 'phone': return Icons.phone_rounded;
      case 'accessibility': return Icons.accessibility_rounded;
      case 'usageAccess': return Icons.data_usage_rounded;
      case 'calendar': return Icons.calendar_today_rounded;
      default: return Icons.security_rounded;
    }
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}

