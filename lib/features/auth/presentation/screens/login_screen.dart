import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/ui_helpers.dart';
import '../../data/auth_repository.dart';
import '../widgets/campus_auth_header.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthRepository _authRepo = AuthRepository();
  bool _isGoogleLoading = false;
  bool _isProfessor = false;

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isGoogleLoading = true;
    });

    final error = await _authRepo.signInWithGoogle(isProfessor: _isProfessor);

    if (!mounted) return;
    setState(() {
      _isGoogleLoading = false;
    });

    if (error == null) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      UIHelpers.showSnackBar(
        context,
        'Logged in with Google successfully!',
        backgroundColor: AppColors.primary,
      );
    } else if (error != 'Sign in cancelled') {
      UIHelpers.showSnackBar(
        context,
        error,
        backgroundColor: Colors.redAccent,
      );
    }
  }

  Widget _buildRoleCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.08)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.borderLight,
              width: selected ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 30,
                color: selected ? AppColors.primary : AppColors.navy,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: selected ? AppColors.primary : AppColors.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.navy,
                  size: 20,
                ),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        centerTitle: true,
        title: Text(
          'campus',
          style: GoogleFonts.varelaRound(
            color: AppColors.primary,
            fontSize: 26.0,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CampusAuthHeader(
                icon: Icons.school_rounded,
                title: 'Welcome to Campus',
                subtitle: 'Choose your role and sign in with Google.',
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  _buildRoleCard(
                    title: 'Student',
                    subtitle: 'Any Google + ID Card',
                    icon: Icons.person_rounded,
                    selected: !_isProfessor,
                    onTap: () => setState(() => _isProfessor = false),
                  ),
                  const SizedBox(width: 12),
                  _buildRoleCard(
                    title: 'Professor',
                    subtitle: 'University .dz email',
                    icon: Icons.workspace_premium_rounded,
                    selected: _isProfessor,
                    onTap: () => setState(() => _isProfessor = true),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton.icon(
                  onPressed: _isGoogleLoading ? null : _handleGoogleSignIn,
                  icon: _isGoogleLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.navy,
                          ),
                        )
                      : Image.network(
                          'https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg',
                          height: 22,
                          width: 22,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.g_mobiledata_rounded,
                            size: 28,
                            color: AppColors.navy,
                          ),
                        ),
                  label: Text(
                    _isGoogleLoading
                        ? 'Signing in...'
                        : (_isProfessor
                            ? 'Continue as Professor (.dz)'
                            : 'Continue as Student'),
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
