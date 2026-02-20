import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../blocs/theme/theme_cubit.dart';
import '../services/firestore_seeder.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(24.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Preferences',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
              ),
            ).animate().fadeIn(delay: 100.ms),
            SizedBox(height: 16.h),
            
            // Theme Toggle
            BlocBuilder<ThemeCubit, ThemeMode>(
              builder: (context, themeMode) {
                final isCurrentlyDark = themeMode == ThemeMode.dark;
                return _buildSettingTile(
                  context: context,
                  icon: isCurrentlyDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  title: 'Dark Mode',
                  subtitle: 'Change app appearance',
                  trailing: Switch(
                    value: isCurrentlyDark,
                    onChanged: (value) {
                      context.read<ThemeCubit>().toggleTheme();
                    },
                    activeColor: AppTheme.primaryColor,
                  ),
                  delay: 200,
                );
              },
            ),

            SizedBox(height: 12.h),
            _buildSettingTile(
              context: context,
              icon: Icons.notifications_rounded,
              title: 'Notifications',
              subtitle: 'Alerts for device events',
              trailing: Switch(
                value: true,
                onChanged: (v) {},
                activeColor: AppTheme.primaryColor,
              ),
              delay: 300,
            ),
            
            SizedBox(height: 12.h),
            _buildSettingTile(
              context: context,
              icon: Icons.sync_rounded,
              title: 'Auto Sync',
              subtitle: 'Keep device data fresh',
              trailing: Switch(
                value: true,
                onChanged: (v) {},
                activeColor: AppTheme.primaryColor,
              ),
              delay: 400,
            ),

            SizedBox(height: 32.h),
            Text(
              'Development',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
              ),
            ).animate().fadeIn(delay: 500.ms),
            SizedBox(height: 16.h),

            _buildSettingTile(
              context: context,
              icon: Icons.cloud_upload_rounded,
              title: 'Seed Sample Data',
              subtitle: 'Inject mock devices',
              trailing: IconButton(
                icon: Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppTheme.primaryColor),
                onPressed: () {
                  FirestoreSeeder.seed();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Mock data planted! Pull to refresh dashboard.'),
                      backgroundColor: AppTheme.success,
                    ),
                  );
                },
              ),
              delay: 600,
            ),

            SizedBox(height: 12.h),
            _buildSettingTile(
              context: context,
              icon: Icons.info_outline_rounded,
              title: 'App Version',
              subtitle: 'v1.0.0 (Pro Max)',
              trailing: const SizedBox.shrink(),
              delay: 700,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget trailing,
    required int delay,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: AppTheme.claySunken(radius: 16, isDark: isDark),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: AppTheme.clayRaised(
            radius: 12,
            color: AppTheme.primaryColor.withOpacity(0.15),
            isDark: isDark,
          ),
          child: Icon(icon, color: AppTheme.primaryColor, size: 22),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w700,
            color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 12.sp,
            color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
          ),
        ),
        trailing: trailing,
      ),
    ).animate().fadeIn(delay: delay.ms, duration: 400.ms).slideX(begin: 0.1, end: 0);
  }
}
