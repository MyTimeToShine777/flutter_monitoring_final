import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../../services/firebase_service.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class EmailScreen extends StatefulWidget {
  final String deviceId;
  const EmailScreen({super.key, required this.deviceId});

  @override
  State<EmailScreen> createState() => _EmailScreenState();
}

class _EmailScreenState extends State<EmailScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<Email> _emails = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  String? _selectedAccount;
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = _firebaseService.getEmailsStream(widget.deviceId).listen((emails) {
      if (mounted) {
        setState(() {
          _emails = emails;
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
        data: {'target': 'emails'},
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

  List<String> get _accounts {
    final accounts = _emails.map((e) => e.account).toSet().toList();
    accounts.sort();
    return accounts;
  }

  List<Email> get _filteredEmails {
    if (_selectedAccount == null) return _emails;
    return _emails.where((e) => e.account == _selectedAccount).toList();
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
    if (_emails.isEmpty) {
      return const ClayEmptyState(
        icon: Icons.email_rounded,
        title: 'No Emails Captured',
        subtitle: 'Email notifications will appear here\nwhen detected on the child device',
      );
    }

    return Container(
      color: AppTheme.clayBackground,
      child: Column(
        children: [
          if (_accounts.length > 1)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.all(12.w),
              child: Row(
                children: [
                  _buildFilterChip('All', _selectedAccount == null, () {
                    setState(() => _selectedAccount = null);
                  }),
                  SizedBox(width: 8.w),
                  ..._accounts.map((account) => Padding(
                        padding: EdgeInsets.only(right: 8.w),
                        child: _buildFilterChip(
                          account,
                          _selectedAccount == account,
                          () => setState(() => _selectedAccount = account),
                        ),
                      )),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.only(bottom: 8.h),
              itemCount: _filteredEmails.length,
              itemBuilder: (context, index) =>
                  _buildEmailTile(_filteredEmails[index]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: selected
            ? BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              )
            : AppTheme.clayFlat(radius: 20),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppTheme.textSecondaryLight,
          ),
        ),
      ),
    );
  }

  Widget _buildEmailTile(Email email) {
    final color = _getAccountColor(email.account);

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 5.h),
      decoration: AppTheme.clayFlat(radius: 16),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
          leading: ClayAvatar(
            color: color,
            child: Icon(
              _getAccountIcon(email.account),
              color: color,
              size: 18,
            ),
          ),
          title: Text(
            email.from,
            style: TextStyle(
              fontWeight: email.isRead ? FontWeight.w500 : FontWeight.w700,
              fontSize: 14.sp,
              color: AppTheme.textPrimaryLight,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                email.shortSubject,
                style: TextStyle(fontSize: 13.sp, color: AppTheme.textPrimaryLight),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 2.h),
              Text(
                '${email.account} • ${DateFormat('MMM d, h:mm a').format(email.timestamp)}',
                style: TextStyle(fontSize: 11.sp, color: AppTheme.textSecondaryLight),
              ),
            ],
          ),
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Divider(color: AppTheme.textSecondaryLight.withOpacity(0.2)),
                  SizedBox(height: 8.h),
                  Text('From: ${email.from}',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.sp)),
                  if (email.to.isNotEmpty) ...[
                    SizedBox(height: 4.h),
                    Text('To: ${email.to.join(", ")}',
                        style: TextStyle(
                            color: AppTheme.textSecondaryLight, fontSize: 13.sp)),
                  ],
                  SizedBox(height: 4.h),
                  Text('Subject: ${email.subject}',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.sp)),
                  if (email.body.isNotEmpty) ...[
                    SizedBox(height: 8.h),
                    Text(
                      email.shortBody,
                      style: TextStyle(
                          color: AppTheme.textSecondaryLight, fontSize: 13.sp),
                    ),
                  ],
                  if (email.hasAttachments) ...[
                    SizedBox(height: 8.h),
                    Wrap(
                      spacing: 8,
                      children: email.attachments!
                          .map((a) => Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 10.w, vertical: 4.h),
                                decoration: AppTheme.claySunken(radius: 8),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.attach_file_rounded,
                                        size: 14,
                                        color: AppTheme.textSecondaryLight),
                                    SizedBox(width: 4.w),
                                    Text(a.fileName,
                                        style: TextStyle(fontSize: 11.sp)),
                                  ],
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getAccountColor(String account) {
    switch (account.toLowerCase()) {
      case 'gmail':
        return AppTheme.error;
      case 'outlook':
        return AppTheme.info;
      case 'yahoo mail':
        return AppTheme.accentColor;
      default:
        return AppTheme.secondaryColor;
    }
  }

  IconData _getAccountIcon(String account) {
    switch (account.toLowerCase()) {
      case 'gmail':
        return Icons.mail_rounded;
      case 'outlook':
        return Icons.email_rounded;
      case 'yahoo mail':
        return Icons.markunread_mailbox_rounded;
      default:
        return Icons.alternate_email_rounded;
    }
  }
}
