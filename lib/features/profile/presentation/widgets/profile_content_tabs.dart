import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../posts/models/post_model.dart';
import '../../../posts/presentation/widgets/post_card_widget.dart';
import '../../models/project_model.dart';
import '../../models/user_model.dart';
import '../../models/resume_model.dart';
import '../../data/profile_repository.dart';

class ProfileContentTabs extends StatefulWidget {
  final String uid;
  final bool isMe;
  final String currentUid;
  final UserModel? userProfile;
  final List<PostModel> posts;
  final List<ProjectModel> projects;
  final ResumeModel? resume;
  final ProfileRepository profileRepo;
  final VoidCallback? onProjectsUpdated;
  final VoidCallback? onResumeUpdated;

  const ProfileContentTabs({
    super.key,
    required this.uid,
    required this.isMe,
    required this.currentUid,
    this.userProfile,
    required this.posts,
    required this.projects,
    this.resume,
    required this.profileRepo,
    this.onProjectsUpdated,
    this.onResumeUpdated,
  });

  @override
  State<ProfileContentTabs> createState() => _ProfileContentTabsState();
}

class _ProfileContentTabsState extends State<ProfileContentTabs> {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.posts.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36.0),
            child: Center(
              child: Text(
                'No posts yet.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ),
          )
        else
          ...(List<PostModel>.from(widget.posts)
                ..sort((a, b) => (b.createdAt ?? DateTime(0))
                    .compareTo(a.createdAt ?? DateTime(0))))
              .map(
            (post) => PostCardWidget(
              key: ValueKey(post.id),
              post: post,
              currentUid: widget.currentUid,
            ),
          ),
      ],
    );
  }
}
