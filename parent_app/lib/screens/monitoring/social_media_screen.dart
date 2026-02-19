import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../../services/firebase_service.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class SocialMediaScreen extends StatefulWidget {
  final String deviceId;
  const SocialMediaScreen({super.key, required this.deviceId});

  @override
  State<SocialMediaScreen> createState() => _SocialMediaScreenState();
}

class _SocialMediaScreenState extends State<SocialMediaScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<SocialMediaMessage> _messages = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  String? _selectedPlatform;
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = _firebaseService.getSocialMessagesStream(widget.deviceId).listen((messages) {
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
        data: {'target': 'social'},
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

  List<String> get _platforms {
    final platforms = _messages.map((m) => m.platform).toSet().toList();
    platforms.sort();
    return platforms;
  }

  List<SocialMediaMessage> get _filteredMessages {
    if (_selectedPlatform == null) return _messages;
    return _messages.where((m) => m.platform == _selectedPlatform).toList();
  }

  /// Group messages by conversation for thread view
  Map<String, List<SocialMediaMessage>> get _groupedConversations {
    final groups = <String, List<SocialMediaMessage>>{};
    for (final msg in _filteredMessages) {
      final key = msg.conversationId.isNotEmpty
          ? msg.conversationId
          : msg.displaySender;
      groups.putIfAbsent(key, () => []).add(msg);
    }
    // Sort each group by timestamp descending
    for (final key in groups.keys) {
      groups[key]!.sort((a, b) => b.timestamp.compareTo(a.timestamp));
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
        icon: Icons.chat_rounded,
        title: 'No Social Media Data',
        subtitle: 'Messages will appear here when synced',
      );
    }

    return Container(
      color: AppTheme.clayBackground,
      child: Column(
        children: [
          // Platform filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.all(10.w),
            child: Row(
              children: [
                _buildFilterChip('All', _selectedPlatform == null, () {
                  setState(() => _selectedPlatform = null);
                }),
                SizedBox(width: 8.w),
                ..._platforms.map((platform) => Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: _buildFilterChip(
                        platform,
                        _selectedPlatform == platform,
                        () => setState(() => _selectedPlatform = platform),
                      ),
                    )),
              ],
            ),
          ),
          Expanded(
            child: _buildConversationList(),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationList() {
    final grouped = _groupedConversations;
    final keys = grouped.keys.toList();

    return ListView.builder(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      itemCount: keys.length,
      itemBuilder: (context, index) {
        final key = keys[index];
        final msgs = grouped[key]!;
        final latest = msgs.first;
        return _buildConversationItem(key, latest, msgs);
      },
    );
  }

  Widget _buildFilterChip(String label, bool selected, VoidCallback onTap) {
    final platformData = _getPlatformData(label);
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
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(platformData.icon,
                size: 16,
                color: selected ? Colors.white : platformData.color),
            SizedBox(width: 6.w),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppTheme.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversationItem(
      String key, SocialMediaMessage latest, List<SocialMediaMessage> allMsgs) {
    final platformData = _getPlatformData(latest.platform);

    return GestureDetector(
      onTap: () => _openConversation(latest.displaySender, latest.platform, allMsgs),
      child: ClayListTile(
        leading: ClayAvatar(
          color: platformData.color,
          child: Icon(platformData.icon, color: platformData.color, size: 18),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                latest.displaySender,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14.sp,
                  color: AppTheme.textPrimaryLight,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
              decoration: BoxDecoration(
                color: platformData.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                latest.platform,
                style: TextStyle(
                  fontSize: 9.sp,
                  color: platformData.color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        subtitle: Text(
          latest.content,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13.sp, color: AppTheme.textSecondaryLight),
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              DateFormat('h:mm a').format(latest.timestamp),
              style: TextStyle(fontSize: 10.sp, color: AppTheme.textSecondaryLight),
            ),
            if (allMsgs.length > 1) ...[
              SizedBox(height: 4.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${allMsgs.length}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10.sp,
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

  void _openConversation(
      String sender, String platform, List<SocialMediaMessage> messages) {
    final sorted = List<SocialMediaMessage>.from(messages)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _SocialConversationDetail(
          sender: sender,
          platform: platform,
          messages: sorted,
        ),
      ),
    );
  }

  _PlatformData _getPlatformData(String platform) {
    switch (platform.toLowerCase()) {
      case 'whatsapp':
        return _PlatformData(Icons.chat_bubble_rounded, AppTheme.success);
      case 'facebook':
      case 'messenger':
        return _PlatformData(Icons.facebook_rounded, AppTheme.info);
      case 'instagram':
        return _PlatformData(Icons.camera_alt_rounded, AppTheme.accentColor);
      case 'snapchat':
        return _PlatformData(Icons.chat_bubble_outline_rounded, AppTheme.warning);
      case 'telegram':
        return _PlatformData(Icons.send_rounded, const Color(0xFF0088CC));
      case 'tiktok':
        return _PlatformData(Icons.music_note_rounded, const Color(0xFF010101));
      case 'discord':
        return _PlatformData(Icons.headphones_rounded, const Color(0xFF5865F2));
      case 'line':
        return _PlatformData(Icons.chat_rounded, const Color(0xFF00B900));
      case 'viber':
        return _PlatformData(Icons.phone_rounded, const Color(0xFF7360F2));
      case 'tinder':
        return _PlatformData(Icons.favorite_rounded, const Color(0xFFFE3C72));
      default:
        return _PlatformData(Icons.chat_rounded, AppTheme.textSecondaryLight);
    }
  }
}

class _PlatformData {
  final IconData icon;
  final Color color;
  const _PlatformData(this.icon, this.color);
}

/// ─── Social Conversation Detail Screen ─────────────────────
class _SocialConversationDetail extends StatelessWidget {
  final String sender;
  final String platform;
  final List<SocialMediaMessage> messages;

  const _SocialConversationDetail({
    required this.sender,
    required this.platform,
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
              backgroundColor: AppTheme.info.withOpacity(0.15),
              child: Text(
                sender.isNotEmpty ? sender[0].toUpperCase() : '?',
                style: TextStyle(
                  color: AppTheme.info,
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
                    sender,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimaryLight,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    platform,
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
          final isSent = msg.isOutgoing;
          final showDate = index == 0 ||
              !_sameDay(messages[index - 1].timestamp, msg.timestamp);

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
                      DateFormat('MMM d, yyyy').format(msg.timestamp),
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
                    crossAxisAlignment:
                        isSent ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      if (!isSent)
                        Padding(
                          padding: EdgeInsets.only(bottom: 4.h),
                          child: Text(
                            msg.displaySender,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ),
                      Text(
                        msg.content,
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: isSent ? Colors.white : AppTheme.textPrimaryLight,
                          height: 1.4,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        DateFormat('h:mm a').format(msg.timestamp),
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
