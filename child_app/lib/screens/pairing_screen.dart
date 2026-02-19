import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/pairing/pairing_bloc.dart';
import '../blocs/pairing/pairing_event.dart';
import '../blocs/pairing/pairing_state.dart';
import 'status_screen.dart';

class PairingScreen extends StatefulWidget {
  const PairingScreen({Key? key}) : super(key: key);

  @override
  State<PairingScreen> createState() => _PairingScreenState();
}

class _PairingScreenState extends State<PairingScreen> {
  final _deviceNameController = TextEditingController();
  final _pageController = PageController();
  int _currentPage = 0;
  Timer? _countdownTimer;
  int _remainingSeconds = 600;

  @override
  void dispose() {
    _deviceNameController.dispose();
    _pageController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (_remainingSeconds > 0) {
            _remainingSeconds--;
          } else {
            timer.cancel();
          }
        });
      }
    });
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  void _nextPage() {
    if (_currentPage < 2) {
      if (mounted) {
        setState(() {
          _currentPage++;
        });
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PairingBloc(),
      child: Builder(builder: (context) {
        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF667eea),
                  const Color(0xFF764ba2),
                  Colors.deepPurple.shade900,
                ],
              ),
            ),
            child: SafeArea(
              child: MultiBlocListener(
                listeners: [
                  BlocListener<ChildAuthBloc, ChildAuthState>(
                    listener: (context, state) {
                      if (state.status == ChildAuthStatus.authenticated &&
                          state.deviceId != null) {
                        // Device registered successfully, now generate pairing code
                        context.read<PairingBloc>().add(
                              PairingCodeGenerated(deviceId: state.deviceId!),
                            );
                        // Move to the next page (Pairing Code Page)
                        _nextPage();
                      } else if (state.status == ChildAuthStatus.error) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(state.errorMessage ?? 'Error')),
                        );
                      }
                    },
                  ),
                  BlocListener<PairingBloc, PairingState>(
                    listener: (context, state) {
                      if (state.status == PairingStatus.waitingForPairing) {
                        _startCountdown();
                      } else if (state.status == PairingStatus.paired) {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                              builder: (_) => const StatusScreen()),
                        );
                      } else if (state.status == PairingStatus.error) {
                        // *** FIX: Show error message if code generation fails ***
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content:
                                Text(state.errorMessage ?? 'Pairing Error'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                  ),
                ],
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildWelcomePage(),
                    _buildDeviceNamePage(context),
                    BlocBuilder<PairingBloc, PairingState>(
                      builder: (context, state) {
                        return _buildPairingCodePage(context, state);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildWelcomePage() {
    return Padding(
      padding: EdgeInsets.all(24.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shield,
            size: 120.w,
            color: Colors.white,
          )
              .animate()
              .fadeIn(duration: 600.ms)
              .scale(begin: const Offset(0.5, 0.5), end: const Offset(1, 1)),
          SizedBox(height: 40.h),
          Text(
            'Welcome to SafeGuard',
            style: TextStyle(
              fontSize: 32.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          )
              .animate()
              .fadeIn(delay: 200.ms, duration: 600.ms)
              .slideY(begin: 0.3, end: 0),
          SizedBox(height: 20.h),
          Text(
            'This app helps keep your device secure and protected. You\'ll need to pair it with a parent device to get started.',
            style: TextStyle(
              fontSize: 16.sp,
              color: Colors.white.withOpacity(0.8),
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 400.ms, duration: 600.ms),
          SizedBox(height: 60.h),
          _buildAnimatedButton(
            'Get Started',
            onPressed: _nextPage,
          ).animate().fadeIn(delay: 600.ms, duration: 600.ms),
        ],
      ),
    );
  }

  Widget _buildDeviceNamePage(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(24.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.phone_android,
            size: 100.w,
            color: Colors.white,
          ),
          SizedBox(height: 40.h),
          Text(
            'Name Your Device',
            style: TextStyle(
              fontSize: 28.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 20.h),
          Text(
            'Enter a name to identify this device on the parent app.',
            style: TextStyle(
              fontSize: 16.sp,
              color: Colors.white.withOpacity(0.8),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 40.h),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
              ),
            ),
            child: TextField(
              controller: _deviceNameController,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18.sp,
              ),
              decoration: InputDecoration(
                hintText: 'e.g., John\'s Phone',
                hintStyle: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                ),
                prefixIcon: Icon(
                  Icons.edit,
                  color: Colors.white.withOpacity(0.7),
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(20.w),
              ),
            ),
          ),
          SizedBox(height: 40.h),
          _buildAnimatedButton(
            'Continue',
            onPressed: () {
              if (_deviceNameController.text.isNotEmpty) {
                final deviceModel = 'Android Device';
                context.read<ChildAuthBloc>().add(
                      ChildAuthDeviceRegistered(
                        deviceName: _deviceNameController.text,
                        deviceModel: deviceModel,
                      ),
                    );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPairingCodePage(BuildContext context, PairingState state) {
    return Padding(
      padding: EdgeInsets.all(24.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.qr_code,
            size: 80.w,
            color: Colors.white,
          ),
          SizedBox(height: 30.h),
          Text(
            'Your Pairing Code',
            style: TextStyle(
              fontSize: 28.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'Enter this code in the parent app to pair this device.',
            style: TextStyle(
              fontSize: 16.sp,
              color: Colors.white.withOpacity(0.8),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 40.h),
          Container(
            padding: EdgeInsets.all(24.w),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: Column(
              children: [
                if (state.status == PairingStatus.generatingCode)
                  SizedBox(
                    height: 48.h,
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  )
                else
                  Text(
                    state.pairingCode ?? '------',
                    style: TextStyle(
                      fontSize: 48.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 8,
                    ),
                  ),
                SizedBox(height: 16.h),
                Text(
                  'Expires in ${_formatTime(_remainingSeconds)}',
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: _remainingSeconds < 60
                        ? Colors.red.shade300
                        : Colors.white.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 40.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildIconButton(
                Icons.copy,
                'Copy',
                onPressed: () {
                  if (state.pairingCode != null) {
                    Clipboard.setData(
                      ClipboardData(text: state.pairingCode!),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Code copied to clipboard'),
                      ),
                    );
                  }
                },
              ),
              SizedBox(width: 20.w),
              _buildIconButton(
                Icons.refresh,
                'New Code',
                onPressed: () {
                  final authState = context.read<ChildAuthBloc>().state;
                  if (authState.deviceId != null) {
                    setState(() {
                      _remainingSeconds = 600;
                    });
                    context.read<PairingBloc>().add(
                          PairingCodeGenerated(deviceId: authState.deviceId!),
                        );
                  }
                },
              ),
            ],
          ),
          SizedBox(height: 40.h),
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.white.withOpacity(0.7),
                  size: 24.w,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    'Waiting for parent to enter this code...',
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                SizedBox(
                  width: 20.w,
                  height: 20.w,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Colors.white.withOpacity(0.7),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedButton(String text, {required VoidCallback onPressed}) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 18.h),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white,
              Colors.grey.shade200,
            ],
          ),
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF667eea),
          ),
        ),
      ),
    );
  }

  Widget _buildIconButton(
    IconData icon,
    String label, {
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Column(
        children: [
          Container(
            width: 60.w,
            height: 60.w,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 28.w,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.sp,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }
}
