import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:animate_do/animate_do.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/children/children_bloc.dart';
import '../models/child_device.dart';
import '../theme/app_theme.dart';
import '../widgets/device_card.dart';
import '../widgets/clay_container.dart';
import '../widgets/animated_button.dart';
import 'device_detail_screen.dart';
import 'add_device_screen.dart';
import '../services/firestore_seeder.dart'; // Add this import

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    final authState = context.read<AuthBloc>().state;
    if (authState is Authenticated) {
      context.read<ChildrenBloc>().add(LoadChildren(authState.userId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Clay App Bar
          SliverAppBar(
            expandedHeight: 200.h,
            floating: false,
            pinned: true,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryColor.withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SafeGuard',
                                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                                    color: Colors.white,
                                    fontSize: 28.sp,
                                    shadows: const [
                                      Shadow(
                                        color: Colors.black26,
                                        offset: Offset(1, 1),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 4.h),
                                Text(
                                  'Monitor connected devices',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                            _buildProfileButton(isDark),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: BlocBuilder<ChildrenBloc, ChildrenState>(
              builder: (context, state) {
                if (state is ChildrenLoading) {
                  return _buildLoadingState();
                } else if (state is ChildrenLoaded) {
                  if (state.children.isEmpty) {
                    return _buildEmptyState();
                  }
                  return _buildChildrenList(state.children);
                } else if (state is ChildrenError) {
                  return _buildErrorState(state.message);
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: AppTheme.clayRaised(
          radius: 18,
          color: AppTheme.primaryColor,
          isDark: isDark,
        ),
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddDeviceScreen()),
            );
          },
          backgroundColor: AppTheme.primaryColor,
          elevation: 0,
          icon: const Icon(Icons.add_rounded),
          label: const Text(
            'Add Device',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ).animate().scale(delay: 500.ms, duration: 400.ms),
    );
  }

  Widget _buildProfileButton(bool isDark) {
    return Container(
      width: 48.w,
      height: 48.w,
      decoration: AppTheme.clayRaised(
        radius: 14.r,
        color: Colors.white.withOpacity(0.2),
        isDark: isDark,
      ).copyWith(
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: PopupMenuButton<String>(
        icon: const Icon(Icons.person_rounded, color: Colors.white, size: 22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        color: Theme.of(context).cardColor,
        onSelected: (value) {
          if (value == 'logout') {
            context.read<AuthBloc>().add(LoggedOut());
          } else if (value == 'profile') {
            _showProfileDialog();
          } else if (value == 'settings') {
            _showSettingsDialog();
          } else if (value == 'seed') {
            FirestoreSeeder.seed();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Seeding Firestore... Check console logs.'),
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
        itemBuilder: (context) => [
          _buildPopupItem('profile', Icons.person_outline_rounded, 'Profile'),
          _buildPopupItem('settings', Icons.settings_rounded, 'Settings'),
          const PopupMenuItem(
            value: 'seed',
            child: Row(
              children: [
                Icon(Icons.cloud_upload_outlined, color: Colors.blue, size: 20),
                SizedBox(width: 10),
                Text('Seed Data',
                    style: TextStyle(
                        color: Colors.blue, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          _buildPopupItem('logout', Icons.logout_rounded, 'Logout',
              color: AppTheme.error),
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

  void _showProfileDialog() {
    final authState = context.read<AuthBloc>().state;
    String name = 'User';
    String email = '';
    if (authState is Authenticated) {
      name = authState.name;
      email = authState.email;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: AppTheme.clayBase,
        title: const Text('My Profile', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: AppTheme.primaryColor.withOpacity(0.15),
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: TextStyle(fontSize: 32.sp, fontWeight: FontWeight.w700, color: AppTheme.primaryColor),
              ),
            ),
            SizedBox(height: 16.h),
            Text(name, style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w700, color: AppTheme.textPrimaryLight)),
            SizedBox(height: 4.h),
            Text(email, style: TextStyle(fontSize: 14.sp, color: AppTheme.textSecondaryLight)),
            SizedBox(height: 20.h),
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: AppTheme.claySunken(radius: 12),
              child: Row(
                children: [
                  Icon(Icons.shield_rounded, color: AppTheme.success, size: 20),
                  SizedBox(width: 8.w),
                  Text('Parent Account', style: TextStyle(fontSize: 13.sp, color: AppTheme.textSecondaryLight, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AuthBloc>().add(LoggedOut());
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: AppTheme.clayBase,
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _settingsTile(Icons.notifications_rounded, 'Notifications', 'Get alerts for device events', true),
            const Divider(height: 1),
            _settingsTile(Icons.dark_mode_rounded, 'Dark Mode', 'Use dark theme', false),
            const Divider(height: 1),
            _settingsTile(Icons.sync_rounded, 'Auto Sync', 'Automatically sync device data', true),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.cloud_upload_outlined, color: Colors.blue, size: 20),
              ),
              title: Text('Seed Sample Data', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
              subtitle: Text('Add test data to Firestore', style: TextStyle(fontSize: 11.sp, color: AppTheme.textSecondaryLight)),
              onTap: () {
                Navigator.pop(ctx);
                FirestoreSeeder.seed();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: const Text('Seeding Firestore...'), backgroundColor: AppTheme.primaryColor, behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                );
              },
            ),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: AppTheme.error.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.info_outline_rounded, color: AppTheme.error, size: 20),
              ),
              title: Text('App Version', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
              subtitle: Text('v1.0.0', style: TextStyle(fontSize: 11.sp, color: AppTheme.textSecondaryLight)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _settingsTile(IconData icon, String title, String subtitle, bool defaultValue) {
    return StatefulBuilder(
      builder: (context, setTileState) {
        bool value = defaultValue;
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: AppTheme.primaryColor, size: 20),
          ),
          title: Text(title, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle, style: TextStyle(fontSize: 11.sp, color: AppTheme.textSecondaryLight)),
          value: value,
          onChanged: (v) => setTileState(() => value = v),
          activeColor: AppTheme.primaryColor,
        );
      },
    );
  }

  Widget _buildLoadingState() {
    return Padding(
      padding: EdgeInsets.all(20.w),
      child: Column(
        children: List.generate(
          3,
          (index) => Container(
            margin: EdgeInsets.only(bottom: 16.h),
            height: 180.h,
            decoration: AppTheme.clayRaised(),
            child: Center(
              child: CircularProgressIndicator(
                color: AppTheme.primaryColor,
                strokeWidth: 3,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: EdgeInsets.all(40.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(height: 40.h),
          // Empty state icon
          ClayContainer(
            variant: ClayVariant.raised,
            borderRadius: 40,
            padding: EdgeInsets.all(32.w),
            child: ShaderMask(
              shaderCallback: (bounds) =>
                  AppTheme.primaryGradient.createShader(bounds),
              child: Icon(
                Icons.devices_other_rounded,
                size: 60,
                color: Colors.white,
              ),
            ),
          ).animate().fadeIn(duration: 600.ms).scale(
                begin: const Offset(0.8, 0.8),
                end: const Offset(1, 1),
              ),
          SizedBox(height: 30.h),
          Text(
            'No Devices Added',
            style: TextStyle(
              fontSize: 24.sp,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimaryLight,
            ),
          )
              .animate()
              .fadeIn(delay: 200.ms, duration: 500.ms)
              .slideY(begin: 0.2, end: 0),
          SizedBox(height: 12.h),
          Text(
            'Add a device to start monitoring.\nThe device owner must install the companion app.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.sp,
              color: AppTheme.textSecondaryLight,
              height: 1.5,
            ),
          ).animate().fadeIn(delay: 300.ms, duration: 500.ms),
          SizedBox(height: 40.h),
          AnimatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddDeviceScreen()),
              );
            },
            text: 'Add First Device',
            icon: Icons.add_rounded,
          ).animate().fadeIn(delay: 400.ms, duration: 500.ms).scale(
                begin: const Offset(0.9, 0.9),
                end: const Offset(1, 1),
              ),
          SizedBox(height: 30.h),

          // Seed Data Button (Visible & Prominent)
          Container(
            margin: EdgeInsets.symmetric(horizontal: 40.w),
            child: ElevatedButton.icon(
              onPressed: () async {
                // Manual seed trigger
                await FirestoreSeeder.seed();

                // Trigger reload
                if (mounted) {
                  final authState = context.read<AuthBloc>().state;
                  if (authState is Authenticated) {
                    context
                        .read<ChildrenBloc>()
                        .add(LoadChildren(authState.userId));
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                          'Sample data seeded! Pull to refresh if needed.'),
                      backgroundColor: AppTheme.success,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.primaryColor,
                elevation: 0,
                padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 20.w),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side:
                      BorderSide(color: AppTheme.primaryColor.withOpacity(0.3)),
                ),
              ),
              icon: const Icon(Icons.cloud_upload_outlined, size: 20),
              label: const Text('Seed Sample Data'),
            ),
          ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.2, end: 0),

          SizedBox(height: 20.h),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Padding(
      padding: EdgeInsets.all(40.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(height: 40.h),
          ClayContainer(
            variant: ClayVariant.raised,
            borderRadius: 30,
            padding: EdgeInsets.all(24.w),
            child: Icon(
              Icons.error_outline_rounded,
              size: 60,
              color: AppTheme.error,
            ),
          ),
          SizedBox(height: 20.h),
          Text(
            'Something went wrong',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.sp,
              color: AppTheme.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChildrenList(List<ChildDevice> children) {
    return Padding(
      padding: EdgeInsets.all(20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stats Summary — Clay card
          ClayContainer(
            variant: ClayVariant.raised,
            gradient: AppTheme.oceanGradient,
            padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 16.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryStat(
                  '${children.length}',
                  'Devices',
                  Icons.devices_rounded,
                ),
                Container(width: 1, height: 40.h, color: Colors.white30),
                _buildSummaryStat(
                  '${children.where((d) => d.isOnline).length}',
                  'Online',
                  Icons.wifi_rounded,
                ),
                Container(width: 1, height: 40.h, color: Colors.white30),
                _buildSummaryStat(
                  '${children.where((d) => (d.batteryStatus?.level ?? 0) < 20).length}',
                  'Low Battery',
                  Icons.battery_alert_rounded,
                ),
              ],
            ),
          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.2, end: 0),

          SizedBox(height: 24.h),

          // Section title
          Text(
            'Connected Devices',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimaryLight,
            ),
          ).animate().fadeIn(delay: 200.ms, duration: 400.ms),

          SizedBox(height: 16.h),

          ...children.asMap().entries.map((entry) {
            final index = entry.key;
            final device = entry.value;
            return DeviceCard(
              device: device,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DeviceDetailScreen(device: device),
                  ),
                );
              },
            )
                .animate()
                .fadeIn(delay: (300 + index * 100).ms, duration: 400.ms)
                .slideY(begin: 0.15, end: 0);
          }),
        ],
      ),
    );
  }

  Widget _buildSummaryStat(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 24),
        SizedBox(height: 8.h),
        Text(
          value,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
            color: Colors.white,
            fontSize: 24.sp,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.white70,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
