import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/user_avatar.dart';

class ProfileVerificationAvatar extends StatelessWidget {
  final String? photoUrl;
  final double radius;
  final int verificationLevel;
  final String verificationRole;
  final bool isOnline;
  final VoidCallback? onTap;

  const ProfileVerificationAvatar({
    super.key,
    required this.photoUrl,
    this.radius = 65.0,
    this.verificationLevel = 1,
    this.verificationRole = 'student',
    this.isOnline = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          ClipOval(
            child: UserAvatar(
              photoUrl: photoUrl,
              radius: radius,
              defaultIcon: Icons.person_rounded,
            ),
          ),
          if (isOnline)
            Positioned(
              right: 4,
              bottom: 4,
              child: Container(
                width: 18.0,
                height: 18.0,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
                    width: 2.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
