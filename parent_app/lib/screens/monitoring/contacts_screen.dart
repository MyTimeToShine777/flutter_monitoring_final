import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../services/firebase_service.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class ContactsScreen extends StatefulWidget {
  final String deviceId;
  const ContactsScreen({super.key, required this.deviceId});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<Contact> _contacts = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  String _searchQuery = '';
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = _firebaseService.getContactsStream(widget.deviceId).listen((contacts) {
      if (mounted) {
        setState(() {
          _contacts = contacts;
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
        data: {'target': 'contacts'},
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

  List<Contact> get _filteredContacts {
    if (_searchQuery.isEmpty) return _contacts;
    return _contacts
        .where((c) =>
            c.displayName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            c.primaryPhone.contains(_searchQuery))
        .toList();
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

    return Container(
      color: AppTheme.clayBackground,
      child: Column(
        children: [
          ClaySearchField(
            hint: 'Search contacts...',
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          Expanded(
            child: _filteredContacts.isEmpty
                ? const ClayEmptyState(
                    icon: Icons.contacts_rounded,
                    title: 'No Contacts Found',
                  )
                : ListView.builder(
                    padding: EdgeInsets.only(bottom: 8.h),
                    itemCount: _filteredContacts.length,
                    itemBuilder: (context, index) =>
                        _buildContactItem(_filteredContacts[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactItem(Contact contact) {
    final colors = [
      AppTheme.primaryColor,
      AppTheme.secondaryColor,
      AppTheme.accentColor,
      AppTheme.info,
      AppTheme.warning,
    ];
    final color = colors[contact.displayName.hashCode.abs() % colors.length];

    return ClayListTile(
      isThreeLine: contact.primaryEmail.isNotEmpty,
      leading: ClayAvatar(
        color: color,
        child: Text(
          contact.displayName.isNotEmpty
              ? contact.displayName[0].toUpperCase()
              : '?',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 16.sp,
          ),
        ),
      ),
      title: Text(
        contact.displayName,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15.sp,
          color: AppTheme.textPrimaryLight,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (contact.primaryPhone.isNotEmpty)
            Text(
              contact.primaryPhone,
              style: TextStyle(fontSize: 13.sp, color: AppTheme.textSecondaryLight),
            ),
          if (contact.primaryEmail.isNotEmpty)
            Text(
              contact.primaryEmail,
              style: TextStyle(fontSize: 12.sp, color: AppTheme.textSecondaryLight),
            ),
        ],
      ),
    );
  }
}
