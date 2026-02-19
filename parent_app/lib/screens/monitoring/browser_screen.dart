import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../../services/firebase_service.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class BrowserScreen extends StatefulWidget {
  final String deviceId;
  const BrowserScreen({super.key, required this.deviceId});

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen>
    with SingleTickerProviderStateMixin {
  final FirebaseService _firebaseService = FirebaseService();
  late TabController _tabController;
  List<BrowserHistoryEntry> _history = [];
  List<Bookmark> _bookmarks = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  StreamSubscription? _histSub;
  StreamSubscription? _bookSub;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _histSub = _firebaseService.getBrowserHistoryStream(widget.deviceId).listen((history) {
      if (mounted) setState(() { _history = history; _isLoading = false; });
    });
    _bookSub = _firebaseService.getBookmarksStream(widget.deviceId).listen((bookmarks) {
      if (mounted) setState(() => _bookmarks = bookmarks);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _histSub?.cancel();
    _bookSub?.cancel();
    super.dispose();
  }

  Future<void> _syncNow() async {
    setState(() => _isSyncing = true);
    try {
      final command = RemoteCommand(
        id: '',
        type: CommandType.syncData,
        data: {'target': 'browser'},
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
    return Container(
      color: AppTheme.clayBackground,
      child: Column(
        children: [
          Container(
            margin: EdgeInsets.all(12.w),
            decoration: AppTheme.claySunken(radius: 14),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              labelColor: Colors.white,
              unselectedLabelColor: AppTheme.textSecondaryLight,
              dividerColor: Colors.transparent,
              padding: const EdgeInsets.all(4),
              tabs: const [
                Tab(text: 'History'),
                Tab(text: 'Bookmarks'),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const ClayLoadingState()
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildHistoryTab(),
                      _buildBookmarksTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab() {
    if (_history.isEmpty) {
      return const ClayEmptyState(
        icon: Icons.language_rounded,
        title: 'No Browsing History',
      );
    }
    return ListView.builder(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      itemCount: _history.length,
      itemBuilder: (context, index) {
        final entry = _history[index];
        return ClayListTile(
          leading: ClayAvatar(
            color: AppTheme.info,
            size: 40,
            child: const Icon(Icons.language_rounded, color: Colors.white, size: 18),
          ),
          title: Text(
            entry.title.isNotEmpty ? entry.title : entry.domain,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14.sp,
              color: AppTheme.textPrimaryLight,
            ),
          ),
          subtitle: Text(
            entry.shortUrl,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.sp, color: AppTheme.textSecondaryLight),
          ),
          trailing: Text(
            DateFormat('MMM d, h:mm a').format(entry.visitTime),
            style: TextStyle(fontSize: 11.sp, color: AppTheme.textSecondaryLight),
          ),
        );
      },
    );
  }

  Widget _buildBookmarksTab() {
    if (_bookmarks.isEmpty) {
      return const ClayEmptyState(
        icon: Icons.bookmark_rounded,
        title: 'No Bookmarks',
      );
    }
    return ListView.builder(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      itemCount: _bookmarks.length,
      itemBuilder: (context, index) {
        final bookmark = _bookmarks[index];
        return ClayListTile(
          leading: ClayAvatar(
            color: AppTheme.warning,
            size: 40,
            child: const Icon(Icons.bookmark_rounded, color: Colors.white, size: 18),
          ),
          title: Text(
            bookmark.title.isNotEmpty ? bookmark.title : bookmark.url,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14.sp,
              color: AppTheme.textPrimaryLight,
            ),
          ),
          subtitle: Text(
            bookmark.url,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.sp, color: AppTheme.textSecondaryLight),
          ),
        );
      },
    );
  }
}
