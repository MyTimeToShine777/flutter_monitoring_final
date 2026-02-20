import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../theme/app_theme.dart';
import '../../services/config_service.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final _apiKeyController = TextEditingController();
  final _appIdController = TextEditingController();
  final _messagingSenderIdController = TextEditingController();
  final _projectIdController = TextEditingController();
  final _storageBucketController = TextEditingController();
  
  final _turnUrlController = TextEditingController();
  final _turnUserController = TextEditingController();
  final _turnCredController = TextEditingController();

  bool _isLoading = false;
  String? _error;

  Future<void> _validateAndSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      try {
        await Firebase.initializeApp(
          name: 'child_setup_test', 
          options: FirebaseOptions(
            apiKey: _apiKeyController.text.trim(),
            appId: _appIdController.text.trim(),
            messagingSenderId: _messagingSenderIdController.text.trim(),
            projectId: _projectIdController.text.trim(),
            storageBucket: _storageBucketController.text.trim(),
          ),
        );
      } catch (e) {
        if (!e.toString().contains('DuplicateApp')) {
           throw Exception('Invalid Firebase Config: $e');
        }
      }

      await ConfigService.saveConfig(
        apiKey: _apiKeyController.text.trim(),
        appId: _appIdController.text.trim(),
        messagingSenderId: _messagingSenderIdController.text.trim(),
        projectId: _projectIdController.text.trim(),
        storageBucket: _storageBucketController.text.trim(),
        apiKeyMetered: _turnUrlController.text.trim(),
        tUrl: '',
        tUsername: '',
        tCredential: '',
      );

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('Configuration Saved'),
            content: const Text('Please restart the application to apply the new settings.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }

    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('Child App Setup'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Configure Credentials',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppTheme.textPrimaryLight,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 24.h),
              
              _buildSectionTitle('Firebase Configuration'),
              _buildTextField('API Key', _apiKeyController, icon: Icons.key_rounded),
              _buildTextField('App ID', _appIdController, icon: Icons.apps_rounded),
              _buildTextField('Project ID', _projectIdController, icon: Icons.folder_copy_rounded),
              _buildTextField('Messaging Sender ID', _messagingSenderIdController, icon: Icons.message_rounded),
              _buildTextField('Storage Bucket', _storageBucketController, icon: Icons.sd_storage_rounded),
              
              SizedBox(height: 24.h),
              _buildSectionTitle('Metered.ca (TURN)'),
              // Metered.ca Instructions
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 24),
                decoration: AppTheme.clayRaised(
                  radius: 16,
                  isDark: Theme.of(context).brightness == Brightness.dark,
                  color: Theme.of(context).cardColor,
                ).copyWith(
                  border: Border(left: BorderSide(color: AppTheme.primaryColor, width: 4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Instructions:',
                      style: TextStyle(color: AppTheme.textPrimaryLight, fontWeight: FontWeight.bold, fontSize: 14.sp),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '1. Go to Metered.ca -> Sign Up/Login.\n'
                      '2. Dashboard -> Developers -> API Key.\n'
                      '3. Copy your API Key (e.g. e8b1...).\n'
                      '4. Paste it below.',
                      style: TextStyle(color: AppTheme.textSecondaryLight, fontSize: 13.sp, height: 1.4),
                    ),
                  ],
                ),
              ),

              _buildTextField('Metered API Key', _turnUrlController, hint: 'e.g. e8b1...', icon: Icons.vpn_key_rounded),
              // Reusing _turnUrlController for API Key
              
              SizedBox(height: 32.h),
              
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: AppTheme.error, fontSize: 14.sp),
                ),
                
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _validateAndSave,
                  child: _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Save & Configure'),
                ),
              ),
              SizedBox(height: 16.h),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    setState(() => _isLoading = true);
                    await ConfigService.clearConfig();
                    _apiKeyController.clear();
                    _appIdController.clear();
                    _messagingSenderIdController.clear();
                    _projectIdController.clear();
                    _storageBucketController.clear();
                    _turnUrlController.clear();
                    _turnUserController.clear();
                    _turnCredController.clear();
                    setState(() {
                      _isLoading = false;
                      _error = "Configuration cleared.";
                    });
                  },
                  child: const Text('Clear / Reset Config'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title,
        style: TextStyle(
          color: AppTheme.primaryColor,
          fontSize: 18.sp,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool isPassword = false, String? hint, IconData icon = Icons.text_fields_rounded}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        style: TextStyle(color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight),
        decoration: AppTheme.skeuTextField(
          label: hint ?? label,
          icon: icon,
          isDark: isDark,
        ),
        validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
      ),
    );
  }
}
