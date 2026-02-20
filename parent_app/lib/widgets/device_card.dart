import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../models/child_device.dart';
import '../theme/app_theme.dart';
import '../widgets/clay_container.dart';

class DeviceCard extends StatelessWidget {
  final ChildDevice device;
  final VoidCallback onTap;

  const DeviceCard({
    super.key,
    required this.device,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 16.h),
        decoration: AppTheme.clayRaised(radius: 24, isDark: isDark),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24.r),
          child: Column(
            children: [
              // Header with gradient
              Container(
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                ),
                child: Row(
                  children: [
                    // Device Avatar
                    Container(
                      width: 56.w,
                      height: 56.w,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(18.r),
                        border: Border.all(color: Colors.white.withOpacity(0.3)),
                      ),
                      child: Center(
                        child: const Icon(
                          Icons.smartphone_rounded,
                          size: 28,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(width: 14.w),

                    // Device Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            device.name,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            device.deviceModel,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Online Status — Clay chip
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: device.isOnline
                            ? AppTheme.success.withOpacity(0.2)
                            : Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26,
                            offset: const Offset(2, 2),
                            blurRadius: 4,
                          ),
                          BoxShadow(
                            color: Colors.white12,
                            offset: const Offset(-2, -2),
                            blurRadius: 4,
                          ),
                        ],
                        border: Border.all(
                          color: device.isOnline
                              ? AppTheme.success.withOpacity(0.4)
                              : Colors.white.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8.w,
                            height: 8.w,
                            decoration: BoxDecoration(
                              color: device.isOnline
                                  ? AppTheme.success
                                  : Colors.white54,
                              shape: BoxShape.circle,
                              boxShadow: device.isOnline
                                  ? [
                                      BoxShadow(
                                        color:
                                            AppTheme.success.withOpacity(0.5),
                                        blurRadius: 6,
                                        spreadRadius: 1,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                          SizedBox(width: 6.w),
                          Text(
                            device.isOnline ? 'Online' : 'Offline',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Stats Row — Clay bottom section
              Container(
                padding: EdgeInsets.all(20.w),
                decoration: AppTheme.claySunken(
                  radius: 24,
                  isDark: isDark,
                ).copyWith(
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(24.r),
                    bottomRight: Radius.circular(24.r),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStat(
                      context,
                      Icons.battery_full_rounded,
                      '${device.batteryStatus?.level ?? '--'}%',
                      'Battery',
                      _getBatteryColor(device.batteryStatus?.level ?? 50),
                    ),
                    _buildDivider(context),
                    _buildStat(
                      context,
                      Icons.location_on_rounded,
                      device.lastLocation != null ? 'Active' : 'Unknown',
                      'Location',
                      device.lastLocation != null
                          ? AppTheme.success
                          : Colors.grey,
                    ),
                    _buildDivider(context),
                    _buildStat(
                      context,
                      Icons.schedule_rounded,
                      _formatScreenTime(
                          device.screenTime?.totalMinutesToday ?? 0),
                      'Screen Time',
                      AppTheme.warning,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStat(BuildContext context, IconData icon, String value, String label, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        // Clay icon container
        Container(
          padding: EdgeInsets.all(10.w),
          decoration: AppTheme.claySunken(
            radius: 12.r,
            color: color.withOpacity(0.1),
            isDark: isDark,
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        SizedBox(height: 8.h),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontSize: 15.sp,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
        SizedBox(height: 3.h),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider(BuildContext context) {
    return Container(
      width: 1,
      height: 48.h,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Theme.of(context).dividerColor.withOpacity(0.5),
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  Color _getBatteryColor(int level) {
    if (level > 60) return AppTheme.success;
    if (level > 20) return AppTheme.warning;
    return AppTheme.error;
  }

  String _formatScreenTime(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
  }
}
