import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../../services/firebase_service.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class CalendarScreen extends StatefulWidget {
  final String deviceId;
  const CalendarScreen({super.key, required this.deviceId});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<CalendarEvent> _events = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = _firebaseService.getCalendarEventsStream(widget.deviceId).listen((events) {
      if (mounted) {
        setState(() {
          _events = events;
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
        data: {'target': 'calendar'},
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
    if (_events.isEmpty) {
      return const ClayEmptyState(
        icon: Icons.calendar_today_rounded,
        title: 'No Calendar Events',
        subtitle: 'Events will appear here when synced',
      );
    }

    return Container(
      color: AppTheme.clayBackground,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        itemCount: _events.length,
        itemBuilder: (context, index) => _buildEventItem(_events[index]),
      ),
    );
  }

  Widget _buildEventItem(CalendarEvent event) {
    Color statusColor;
    if (event.isPast) {
      statusColor = AppTheme.textSecondaryLight;
    } else if (event.isCurrent) {
      statusColor = AppTheme.success;
    } else {
      statusColor = AppTheme.info;
    }

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 5.h),
      padding: EdgeInsets.all(14.w),
      decoration: AppTheme.clayFlat(radius: 16),
      child: Row(
        children: [
          Container(
            width: 4.w,
            height: 48.h,
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(2),
              boxShadow: [
                BoxShadow(
                  color: statusColor.withOpacity(0.4),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15.sp,
                    color: AppTheme.textPrimaryLight,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  _formatDateTime(event),
                  style: TextStyle(
                      fontSize: 12.sp, color: AppTheme.textSecondaryLight),
                ),
                if (event.location != null && event.location!.isNotEmpty) ...[
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded,
                          size: 14, color: AppTheme.textSecondaryLight),
                      SizedBox(width: 4.w),
                      Text(
                        event.location!,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: AppTheme.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (event.isAllDay)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: AppTheme.info.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'All Day',
                style: TextStyle(
                  fontSize: 11.sp,
                  color: AppTheme.info,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatDateTime(CalendarEvent event) {
    if (event.isAllDay) {
      return DateFormat('EEEE, MMM d').format(event.startTime);
    }
    final start = DateFormat('h:mm a').format(event.startTime);
    final end = DateFormat('h:mm a').format(event.endTime);
    final date = DateFormat('EEEE, MMM d').format(event.startTime);
    return '$date • $start - $end';
  }
}
