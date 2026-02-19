import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../theme/app_theme.dart';
import '../../services/config_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

  @override
  void initState() {
    super.initState();
    // Pre-fill with defaults if available or empty
  }

  Future<void> _validateAndSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // 1. Initialize Firebase with these options to test them
      try {
        await Firebase.initializeApp(
          name: 'setup_test', // Temporary app name
          options: FirebaseOptions(
            apiKey: _apiKeyController.text.trim(),
            appId: _appIdController.text.trim(),
            messagingSenderId: _messagingSenderIdController.text.trim(),
            projectId: _projectIdController.text.trim(),
            storageBucket: _storageBucketController.text.trim(),
          ),
        );
      } catch (e) {
        // Ignore duplicate app error, it might mean valid config but already init
        if (!e.toString().contains('DuplicateApp')) {
           throw Exception('Invalid Firebase Config: $e');
        }
      }

      // 2. Save Config
      await ConfigService.saveConfig(
        apiKey: _apiKeyController.text.trim(),
        appId: _appIdController.text.trim(),
        messagingSenderId: _messagingSenderIdController.text.trim(),
        projectId: _projectIdController.text.trim(),
        storageBucket: _storageBucketController.text.trim(),
        // We use _turnUrlController to store the API KEY now
        apiKeyMetered: _turnUrlController.text.trim(), 
        tUrl: '', // Not used
        tUsername: '', // Not used
        tCredential: '', // Not used
      );

      // 3. Restart App (User must restart, or we can navigate to Main)
      // For now, allow navigation to main via main.dart logic reload
      
      if (mounted) {
        // Trigger a rebuild of the main app or navigate
        // Since main.dart checks ConfigService at start, we might need to 
        // trigger a restart. 
        // Simplest: Show success and ask to restart.
        _showSuccessDialog();
      }

    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Configuration Saved'),
        content: const Text('Please restart the application to apply the new settings.'),
        actions: [
          TextButton(
            onPressed: () {
              // exit(0) is harsh, but easiest force restart. 
              // Alternatively, navigate to '/' if main supports reconstruction.
              // For Flutter, often "Restart" is manual.
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  
  // SEED DATABASE
  Future<void> _seedDatabase() async {
    setState(() => _isLoading = true);
    try {
       // Ensure configured first
       if (!ConfigService.isConfigured) {
         throw Exception('Save configuration first!');
       }
       
       // Use the Secondary App if needed, or default
       // CAUTION: This assumes ConfigService matches default if we just saved & didn't restart.
       // It's safer to restart first. But let's try to get instance.
       
       FirebaseApp app;
       try {
         app = Firebase.app('setup_test');
       } catch (e) {
         // Fallback or re-init
          app = await Firebase.initializeApp(
          name: 'setup_test_seed', 
          options: FirebaseOptions(
            apiKey: ConfigService.firebaseApiKey!,
            appId: ConfigService.firebaseAppId!,
            messagingSenderId: ConfigService.firebaseMessagingSenderId!,
            projectId: ConfigService.firebaseProjectId!,
            storageBucket: ConfigService.firebaseStorageBucket!,
          ),
        );
       }
       
       final firestore = FirebaseFirestore.instanceFor(app: app);
       
       // Create collections
       await firestore.collection('devices').doc('placeholder').set({'init': true});
       await firestore.collection('parents').doc('placeholder').set({'init': true});
       await firestore.collection('pairing_requests').doc('placeholder').set({'init': true});
       
       setState(() => _error = "Database seeded successfully!");
       
    } catch (e) {
      setState(() => _error = "Seed failed: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('App Setup'),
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
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                'Enter your Firebase and Metered.ca credentials to connect the app to your own backend.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14.sp),
              ),
              SizedBox(height: 24.h),
              
              _buildSectionTitle('Firebase Configuration'),
              _buildTextField('API Key', _apiKeyController),
              _buildTextField('App ID', _appIdController),
              _buildTextField('Project ID', _projectIdController),
              _buildTextField('Messaging Sender ID', _messagingSenderIdController),
              _buildTextField('Storage Bucket', _storageBucketController),
              
              SizedBox(height: 24.h),
              _buildSectionTitle('Metered.ca (TURN)'),
              
              // Metered.ca Instructions
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border(left: BorderSide(color: AppTheme.primaryColor, width: 4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Instructions:',
                      style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 14.sp),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '1. Go to Metered.ca -> Sign Up/Login.\n'
                      '2. Dashboard -> Developers -> API Key.\n'
                      '3. Copy your API Key (e.g. e8b1...).\n'
                      '4. Paste it below.',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 13.sp, height: 1.4),
                    ),
                  ],
                ),
              ),

              _buildTextField('Metered API Key', _turnCredController, hint: 'e.g. e8b13ab3e98c...'), 
              // Reusing _turnCredController for API Key storage temporarily to avoid redefining vars, 
              // or better: use _turnUrlController for it. Let's use _turnUrlController for API Key.
              
              
              SizedBox(height: 32.h),
              
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    _error!,
                    style: TextStyle(color: AppTheme.error, fontSize: 14.sp),
                  ),
                ),
                
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _validateAndSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Save & Configure'),
                ),
              ),
              SizedBox(height: 16.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : _seedDatabase,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryColor,
                        side: BorderSide(color: AppTheme.primaryColor),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Seed Database'),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        setState(() => _isLoading = true);
                        await ConfigService.clearConfig();
                        _apiKeyController.clear();
                        _appIdController.clear();
                        _messagingSenderIdController.clear();
                        _projectIdController.clear();
                        _storageBucketController.clear();
                        _turnUrlController.clear(); // Clears API Key
                        _turnUserController.clear();
                        _turnCredController.clear();
                        setState(() {
                          _isLoading = false;
                          _error = "Configuration cleared.";
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.error,
                        side: BorderSide(color: AppTheme.error),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Clear Config'),
                    ),
                  ),
                ],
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

  Widget _buildTextField(String label, TextEditingController controller, {bool isPassword = false, String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        style: TextStyle(color: AppTheme.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: TextStyle(color: AppTheme.textSecondary),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppTheme.textSecondary.withOpacity(0.3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppTheme.primaryColor),
          ),
          filled: true,
          fillColor: AppTheme.surface,
        ),
        validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
      ),
    );
  }
}
