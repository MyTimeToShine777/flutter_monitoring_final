import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../../services/firebase_service.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class SmsScreen extends StatefulWidget {
  final String deviceId;
  const SmsScreen({super.key, required this.deviceId});

  @override
  State<SmsScreen> createState() => _SmsScreenState();
}

class _SmsScreenState extends State<SmsScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<SmsMessage> _messages = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = _firebaseService.getSmsStream(widget.deviceId).listen((messages) {
      if (mounted) {
        setState(() {
          _messages = messages;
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
        data: {'target': 'sms'},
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

  /// Group messages by address/contact for a thread-like view
  Map<String, List<SmsMessage>> get _groupedMessages {
    final groups = <String, List<SmsMessage>>{};
    for (final msg in _messages) {
      final key = msg.contactName ?? msg.address;
      groups.putIfAbsent(key, () => []).add(msg);
    }
    // Sort each group by date descending
    for (final key in groups.keys) {
      groups[key]!.sort((a, b) => b.date.compareTo(a.date));
    }
    return groups;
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
    if (_messages.isEmpty) {
      return const ClayEmptyState(
        icon: Icons.message_rounded,
        title: 'No SMS Messages',
        subtitle: 'Messages will appear here when synced',
      );
    }

    final grouped = _groupedMessages;
    final contactKeys = grouped.keys.toList();

    return Container(
      color: AppTheme.clayBackground,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        itemCount: contactKeys.length,
        itemBuilder: (context, index) {
          final contact = contactKeys[index];
          final msgs = grouped[contact]!;
          final latestMsg = msgs.first;
          return _buildThreadItem(contact, latestMsg, msgs.length, msgs);
        },
      ),
    );
  }

  Widget _buildThreadItem(
      String contact, SmsMessage latestMsg, int count, List<SmsMessage> allMsgs) {
    return GestureDetector(
      onTap: () => _openThread(contact, allMsgs),
      child: ClayListTile(
        leading: ClayAvatar(
          color: AppTheme.primaryColor,
          child: Text(
            contact.isNotEmpty ? contact[0].toUpperCase() : '?',
            style: TextStyle(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.w700,
              fontSize: 16.sp,
            ),
          ),
        ),
        title: Text(
          contact,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15.sp,
            color: AppTheme.textPrimaryLight,
          ),
        ),
        subtitle: Text(
          latestMsg.body,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.sp,
            color: AppTheme.textSecondaryLight,
          ),
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              DateFormat('h:mm a').format(latestMsg.date),
              style: TextStyle(fontSize: 11.sp, color: AppTheme.textSecondaryLight),
            ),
            if (count > 1) ...[
              SizedBox(height: 4.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openThread(String contact, List<SmsMessage> messages) {
    // Sort oldest first for chat view
    final sorted = List<SmsMessage>.from(messages)
      ..sort((a, b) => a.date.compareTo(b.date));

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _SmsThreadDetailScreen(
          contact: contact,
          messages: sorted,
        ),
      ),
    );
  }
}

/// ─── SMS Thread Detail ───────────────────────────────────────
class _SmsThreadDetailScreen extends StatelessWidget {
  final String contact;
  final List<SmsMessage> messages;

  const _SmsThreadDetailScreen({
    required this.contact,
    required this.messages,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.clayBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.clayBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: AppTheme.clayRaised(radius: 12),
            child: const Icon(Icons.arrow_back_rounded, size: 20),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppTheme.primaryColor.withOpacity(0.15),
              child: Text(
                contact.isNotEmpty ? contact[0].toUpperCase() : '?',
                style: TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 16.sp,
                ),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    contact,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimaryLight,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${messages.length} messages',
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: AppTheme.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        itemCount: messages.length,
        itemBuilder: (context, index) {
          final msg = messages[index];
          final isSent = msg.type == SmsType.sent;
          final showDate = index == 0 ||
              !_sameDay(messages[index - 1].date, msg.date);

          return Column(
            children: [
              if (showDate)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  child: Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      DateFormat('MMM d, yyyy').format(msg.date),
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: AppTheme.textSecondaryLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              Align(
                alignment: isSent ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  constraints:
                      BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                  margin: EdgeInsets.only(bottom: 6.h),
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                  decoration: BoxDecoration(
                    gradient: isSent ? AppTheme.primaryGradient : null,
                    color: isSent ? null : AppTheme.clayBase,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isSent ? 16 : 4),
                      bottomRight: Radius.circular(isSent ? 4 : 16),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        msg.body,
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: isSent ? Colors.white : AppTheme.textPrimaryLight,
                          height: 1.4,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        DateFormat('h:mm a').format(msg.date),
                        style: TextStyle(
                          fontSize: 10.sp,
                          color: isSent
                              ? Colors.white.withOpacity(0.7)
                              : AppTheme.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
