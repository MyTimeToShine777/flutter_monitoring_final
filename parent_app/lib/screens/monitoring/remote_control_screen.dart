import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../../services/firebase_service.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class RemoteControlScreen extends StatefulWidget {
  final String deviceId;
  const RemoteControlScreen({super.key, required this.deviceId});

  @override
  State<RemoteControlScreen> createState() => _RemoteControlScreenState();
}

class _RemoteControlScreenState extends State<RemoteControlScreen> {
  List<RemoteCommand> _commands = [];
  bool _isLoading = true;
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    _sub = FirebaseService().getCommandsStream(widget.deviceId).listen((commands) {
      if (mounted) {
        setState(() {
          _commands = commands;
          _isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.clayBackground,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(12.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClaySectionHeader(
              title: 'Device Controls',
              icon: Icons.settings_remote_rounded,
            ),
            SizedBox(height: 10.h),
            _buildCommandGrid(),
            SizedBox(height: 20.h),
            ClaySectionHeader(
              title: 'Surveillance',
              icon: Icons.visibility_rounded,
            ),
            SizedBox(height: 10.h),
            _buildSurveillanceGrid(),
            SizedBox(height: 20.h),
            ClaySectionHeader(
              title: 'Stealth',
              icon: Icons.visibility_off_rounded,
            ),
            SizedBox(height: 10.h),
            _buildStealthGrid(),
            SizedBox(height: 20.h),
            ClaySectionHeader(
              title: 'Command History',
              icon: Icons.history_rounded,
            ),
            SizedBox(height: 10.h),
            _buildCommandHistory(),
          ],
        ),
      ),
    );
  }

  Widget _buildCommandGrid() {
    final commands = [
      _CommandDef('Lock\nDevice', Icons.lock_rounded, AppTheme.error,
          () => _sendCommand(CommandType.lockDevice)),
      _CommandDef('Update\nLocation', Icons.location_on_rounded, AppTheme.success,
          () => _sendCommand(CommandType.updateLocation)),
      _CommandDef('Ring\nDevice', Icons.volume_up_rounded, AppTheme.warning,
          () => _sendCommand(CommandType.ringDevice)),
      _CommandDef('Restart\nDevice', Icons.restart_alt_rounded, AppTheme.info,
          () => _sendCommand(CommandType.restartDevice)),
    ];

    return _buildGrid(commands);
  }

  Widget _buildSurveillanceGrid() {
    final commands = [
      _CommandDef('Take\nPhoto', Icons.camera_alt_rounded, AppTheme.info,
          () => _sendCommand(CommandType.takePhoto)),
      _CommandDef('Record\nAudio', Icons.mic_rounded, AppTheme.accentColor,
          () => _sendCommand(CommandType.recordAudio)),
      _CommandDef('Take\nScreenshot', Icons.screenshot_rounded, const Color(0xFF00BCD4),
          () => _sendCommand(CommandType.takeScreenshot)),
      _CommandDef('Record\nScreen', Icons.screen_share_rounded, const Color(0xFF9C27B0),
          () => _sendCommand(CommandType.recordScreen)),
      _CommandDef('Enable\nKeylogger', Icons.keyboard_rounded, AppTheme.warning,
          () => _sendCommand(CommandType.enableKeylogger)),
      _CommandDef('Disable\nKeylogger', Icons.keyboard_hide_rounded,
          AppTheme.textSecondaryLight,
          () => _sendCommand(CommandType.disableKeylogger)),
    ];

    return _buildGrid(commands);
  }

  Widget _buildStealthGrid() {
    final commands = [
      _CommandDef('Hide\nApp', Icons.visibility_off_rounded, const Color(0xFF607D8B),
          () => _sendCommand(CommandType.hideApp)),
      _CommandDef('Show\nApp', Icons.visibility_rounded, AppTheme.success,
          () => _sendCommand(CommandType.showApp)),
      _CommandDef('Wipe\nData', Icons.delete_forever_rounded, AppTheme.error,
          () => _confirmAndSend(
              'Wipe Device Data?',
              'This will erase all app data on the child device. This action cannot be undone.',
              CommandType.wipeData)),
    ];

    return _buildGrid(commands);
  }

  Widget _buildGrid(List<_CommandDef> commands) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10.w,
        mainAxisSpacing: 10.h,
      ),
      itemCount: commands.length,
      itemBuilder: (context, index) => _buildCommandButton(commands[index]),
    );
  }

  Widget _buildCommandButton(_CommandDef cmd) {
    return _ClayCommandButton(
      label: cmd.label,
      icon: cmd.icon,
      color: cmd.color,
      onTap: cmd.onTap,
    );
  }

  Widget _buildCommandHistory() {
    if (_isLoading) return const ClayLoadingState();
    if (_commands.isEmpty) {
      return const ClayEmptyState(
        icon: Icons.history_rounded,
        title: 'No Commands Sent',
        subtitle: 'Command history will appear here',
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _commands.length,
      itemBuilder: (context, index) {
        final command = _commands[index];
        final statusData = _getStatusData(command.status);

        return ClayListTile(
          leading: ClayAvatar(
            color: statusData.color,
            size: 38,
            child: Icon(statusData.icon, color: statusData.color, size: 18),
          ),
          title: Text(
            command.displayName,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14.sp,
              color: AppTheme.textPrimaryLight,
            ),
          ),
          subtitle: Text(
            DateFormat('MMM d, h:mm a').format(command.createdAt),
            style: TextStyle(
                fontSize: 11.sp, color: AppTheme.textSecondaryLight),
          ),
          trailing: Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: statusData.color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              command.status.name.toUpperCase(),
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w700,
                color: statusData.color,
              ),
            ),
          ),
        );
      },
    );
  }

  _StatusData _getStatusData(CommandStatus status) {
    switch (status) {
      case CommandStatus.pending:
        return _StatusData(Icons.hourglass_empty_rounded, AppTheme.warning);
      case CommandStatus.executing:
        return _StatusData(Icons.sync_rounded, AppTheme.info);
      case CommandStatus.completed:
        return _StatusData(Icons.check_circle_rounded, AppTheme.success);
      case CommandStatus.failed:
        return _StatusData(Icons.error_rounded, AppTheme.error);
    }
  }

  Future<void> _sendCommand(CommandType type, {Map<String, dynamic>? data}) async {
    final command = RemoteCommand(
      id: '',
      type: type,
      data: data ?? {},
      status: CommandStatus.pending,
      createdAt: DateTime.now(),
    );
    await FirebaseService().sendRemoteCommand(widget.deviceId, command);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Command sent: ${command.displayName}'),
          backgroundColor: AppTheme.primaryColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  void _confirmAndSend(String title, String message, CommandType type) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppTheme.clayBase,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(
          message,
          style: TextStyle(color: AppTheme.textSecondaryLight, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _sendCommand(type);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}

class _CommandDef {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _CommandDef(this.label, this.icon, this.color, this.onTap);
}

class _StatusData {
  final IconData icon;
  final Color color;
  const _StatusData(this.icon, this.color);
}

/// Clay command button with 3D pressed effect
class _ClayCommandButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ClayCommandButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  State<_ClayCommandButton> createState() => _ClayCommandButtonState();
}

class _ClayCommandButtonState extends State<_ClayCommandButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: _isPressed
            ? AppTheme.claySunken(radius: 16)
            : AppTheme.clayRaised(radius: 16),
        padding: EdgeInsets.all(8.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: widget.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(widget.icon, color: widget.color, size: 22),
            ),
            SizedBox(height: 6.h),
            Text(
              widget.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimaryLight,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
