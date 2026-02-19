import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../models/models.dart';
import '../services/firebase_service.dart';
import '../theme/app_theme.dart';
import 'monitoring/location_screen.dart';
import 'monitoring/sms_screen.dart';
import 'monitoring/calls_screen.dart';
import 'monitoring/contacts_screen.dart';
import 'monitoring/media_screen.dart';
import 'monitoring/browser_screen.dart';
import 'monitoring/apps_screen.dart';
import 'monitoring/keystrokes_screen.dart';
import 'monitoring/social_media_screen.dart';
import 'monitoring/calendar_screen.dart';
import 'monitoring/wifi_screen.dart';
import 'monitoring/screen_recordings_screen.dart';
import 'monitoring/remote_control_screen.dart';
import 'monitoring/email_screen.dart';
import 'monitoring/live_camera_screen.dart';

class DeviceDetailScreen extends StatefulWidget {
  final ChildDevice device;

  const DeviceDetailScreen({super.key, required this.device});

  @override
  State<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends State<DeviceDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const _tabs = <_TabItem>[
    _TabItem(Icons.location_on_rounded, 'Location'),
    _TabItem(Icons.message_rounded, 'SMS'),
    _TabItem(Icons.call_rounded, 'Calls'),
    _TabItem(Icons.contacts_rounded, 'Contacts'),
    _TabItem(Icons.photo_library_rounded, 'Media'),
    _TabItem(Icons.language_rounded, 'Browser'),
    _TabItem(Icons.apps_rounded, 'Apps'),
    _TabItem(Icons.keyboard_rounded, 'Keys'),
    _TabItem(Icons.chat_rounded, 'Social'),
    _TabItem(Icons.calendar_today_rounded, 'Calendar'),
    _TabItem(Icons.wifi_rounded, 'WiFi'),
    _TabItem(Icons.videocam_rounded, 'Screen'),
    _TabItem(Icons.email_rounded, 'Email'),
    _TabItem(Icons.camera_alt_rounded, 'Camera'),
    _TabItem(Icons.settings_remote_rounded, 'Remote'),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: AppTheme.clayRaised(radius: 12, isDark: isDark),
            child: Icon(Icons.arrow_back_rounded, size: 20, color: Theme.of(context).iconTheme.color),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          children: [
            Text(
              widget.device.name,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: widget.device.isOnline
                        ? AppTheme.success
                        : AppTheme.textSecondaryLight,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: 6.w),
                Text(
                  widget.device.isOnline
                      ? 'Online'
                      : 'Last seen ${widget.device.lastSeenFormatted}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: widget.device.isOnline
                        ? AppTheme.success
                        : AppTheme.textSecondaryLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          Container(
            margin: EdgeInsets.only(right: 8.w),
            decoration: AppTheme.clayRaised(radius: 12, isDark: isDark),
            child: PopupMenuButton<String>(
              icon: Icon(Icons.more_vert_rounded,
                  color: Theme.of(context).iconTheme.color, size: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              color: Theme.of(context).cardColor,
              onSelected: (value) {
                switch (value) {
                  case 'refresh':
                    _refreshData();
                    break;
                  case 'settings':
                    _showDeviceSettings();
                    break;
                  case 'unpair':
                    _showUnpairDialog();
                    break;
                }
              },
              itemBuilder: (context) => [
                _buildPopupItem('refresh', Icons.refresh_rounded, 'Refresh'),
                _buildPopupItem('settings', Icons.settings_rounded, 'Settings'),
                _buildPopupItem(
                    'unpair', Icons.link_off_rounded, 'Unpair Device',
                    color: AppTheme.error),
              ],
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(56.h),
          child: Container(
            margin: EdgeInsets.symmetric(horizontal: 8.w),
            decoration: AppTheme.claySunken(
              radius: 16, 
              color: Theme.of(context).cardColor,
              isDark: isDark
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.3),
                    offset: const Offset(0, 3),
                    blurRadius: 8,
                  ),
                ],
              ),
              labelColor: Colors.white,
              unselectedLabelColor: AppTheme.textSecondaryLight,
              labelStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: Theme.of(context).textTheme.bodySmall,
              padding: const EdgeInsets.all(3),
              tabs: _tabs
                  .map((t) => Tab(
                        height: 38,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 2.w),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(t.icon, size: 14),
                              SizedBox(width: 3.w),
                              Text(t.label),
                            ],
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          LocationScreen(deviceId: widget.device.id),
          SmsScreen(deviceId: widget.device.id),
          CallsScreen(deviceId: widget.device.id),
          ContactsScreen(deviceId: widget.device.id),
          MediaScreen(deviceId: widget.device.id),
          BrowserScreen(deviceId: widget.device.id),
          AppsScreen(deviceId: widget.device.id),
          KeystrokesScreen(deviceId: widget.device.id),
          SocialMediaScreen(deviceId: widget.device.id),
          CalendarScreen(deviceId: widget.device.id),
          WiFiScreen(deviceId: widget.device.id),
          ScreenRecordingsScreen(deviceId: widget.device.id),
          EmailScreen(deviceId: widget.device.id),
          LiveCameraScreen(deviceId: widget.device.id),
          RemoteControlScreen(deviceId: widget.device.id),
        ],
      ),
    );
  }

  PopupMenuItem<String> _buildPopupItem(
      String value, IconData icon, String label,
      {Color? color}) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: color ?? AppTheme.textSecondaryLight, size: 20),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: color ?? AppTheme.textPrimaryLight,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _refreshData() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Refreshing device data...'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.primaryColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showDeviceSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Theme.of(context).cardColor,
        title: Text('Device Settings',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSettingOption(
              icon: Icons.visibility_off_rounded,
              label: 'Hide App on Device',
              subtitle: 'Hide monitoring app icon from launcher',
              onTap: () {
                Navigator.pop(context);
                final command = RemoteCommand(
                  id: '',
                  type: CommandType.hideApp,
                  data: {},
                  status: CommandStatus.pending,
                  createdAt: DateTime.now(),
                );
                FirebaseService().sendRemoteCommand(widget.device.id, command);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Hide app command sent'),
                    backgroundColor: AppTheme.primaryColor,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                );
              },
            ),
            const Divider(height: 1),
            _buildSettingOption(
              icon: Icons.lock_rounded,
              label: 'Lock Device',
              subtitle: 'Remotely lock the child device',
              onTap: () {
                Navigator.pop(context);
                final command = RemoteCommand(
                  id: '',
                  type: CommandType.lockDevice,
                  data: {},
                  status: CommandStatus.pending,
                  createdAt: DateTime.now(),
                );
                FirebaseService().sendRemoteCommand(widget.device.id, command);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Lock command sent'),
                    backgroundColor: AppTheme.primaryColor,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                );
              },
            ),
            const Divider(height: 1),
            _buildSettingOption(
              icon: Icons.location_on_rounded,
              label: 'Force Location Update',
              subtitle: 'Request immediate location from device',
              onTap: () {
                Navigator.pop(context);
                final command = RemoteCommand(
                  id: '',
                  type: CommandType.updateLocation,
                  data: {},
                  status: CommandStatus.pending,
                  createdAt: DateTime.now(),
                );
                FirebaseService().sendRemoteCommand(widget.device.id, command);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Location update requested'),
                    backgroundColor: AppTheme.primaryColor,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                );
              },
            ),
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

  Widget _buildSettingOption({
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppTheme.primaryColor, size: 20),
      ),
      title: Text(label, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      onTap: onTap,
    );
  }

  void _showUnpairDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Theme.of(context).cardColor,
        title: Text('Unpair Device?',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        content: Text(
          'Are you sure you want to unpair ${widget.device.name}? This will stop all monitoring.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.4, color: AppTheme.textSecondaryLight),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await FirebaseService().unpairDevice(widget.device.id);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Device unpaired successfully'),
                      backgroundColor: AppTheme.success,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                  Navigator.pop(context);
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to unpair: $e'),
                      backgroundColor: AppTheme.error,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Unpair'),
          ),
        ],
      ),
    );
  }
}

class _TabItem {
  final IconData icon;
  final String label;
  const _TabItem(this.icon, this.label);
}
