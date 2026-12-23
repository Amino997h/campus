import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'core/constants/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_service.dart';
import 'features/auth/presentation/screens/forgot_password_screen.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/signup_screen.dart';
import 'features/auth/presentation/screens/student_card_verification_screen.dart';
import 'features/chat/data/chat_repository.dart';
import 'features/chat/presentation/screens/chat_screen.dart';
import 'features/chat/presentation/widgets/messages_drawer.dart';
import 'features/notifications/presentation/widgets/notifications_drawer.dart';
import 'features/posts/data/post_repository.dart';
import 'features/posts/models/post_model.dart';
import 'features/posts/presentation/screens/create_post_screen.dart';
import 'features/posts/presentation/screens/home_feed_screen.dart';
import 'features/posts/presentation/screens/pdf_ai_chat_screen.dart';
import 'features/posts/presentation/screens/post_details_screen.dart';
import 'features/posts/presentation/widgets/post_options_dialogs.dart';
import 'features/posts/presentation/widgets/select_project_bottom_sheet.dart';
import 'features/presence/data/presence_service.dart';
import 'features/profile/data/profile_repository.dart';
import 'features/profile/models/project_model.dart';
import 'features/profile/models/resume_model.dart';
import 'features/profile/models/user_model.dart';
import 'features/profile/presentation/screens/edit_profile_screen.dart';
import 'features/profile/presentation/screens/edit_resume_screen.dart';
import 'features/profile/presentation/screens/profile_screen.dart';
import 'features/profile/presentation/screens/settings_screen.dart';
import 'features/profile/presentation/screens/theme_customization_screen.dart';
import 'features/profile/presentation/screens/verification_settings_screen.dart';
import 'features/profile/presentation/widgets/add_project_dialog.dart';
import 'features/profile/presentation/widgets/profile_segmented_control.dart';
import 'features/profile/presentation/widgets/project_card_widget.dart';
import 'features/profile/presentation/widgets/resume_view_widget.dart';
import 'features/search/presentation/screens/search_screen.dart';
import 'firebase_options.dart';

final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();

late String _myUid;
late UserModel _myUser;
late PostModel _postOwn;
late PostModel _postPdf;
late String _pdfBase64;
late String _chatIdSarah;
late List<ProjectModel> _myProjects;
late ResumeModel _myResume;
String _currentTarget = 'boot';

Future<String> _makeAvatarBase64(Color bg, Color fg, String initials) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 160, 160));
  final paint = Paint()..color = bg;
  canvas.drawRect(const Rect.fromLTWH(0, 0, 160, 160), paint);
  final circlePaint = Paint()..color = fg.withValues(alpha: 0.18);
  canvas.drawCircle(const Offset(80, 80), 66, circlePaint);

  final pb = ui.ParagraphBuilder(ui.ParagraphStyle(
    textAlign: TextAlign.center,
    fontSize: 56,
    fontWeight: FontWeight.bold,
  ))
    ..pushStyle(ui.TextStyle(color: fg))
    ..addText(initials);
  final paragraph = pb.build()..layout(const ui.ParagraphConstraints(width: 160));
  canvas.drawParagraph(paragraph, const Offset(0, 48));

  final picture = recorder.endRecording();
  final img = await picture.toImage(160, 160);
  final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
  return 'data:image/png;base64,${base64Encode(byteData!.buffer.asUint8List())}';
}

Future<String> _makeDiagramImageBase64() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 800, 440));

  // Background gradient-like clean card
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 800, 440),
    Paint()..color = const Color(0xFFF3F6FB),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(const Rect.fromLTWH(28, 28, 744, 384), const Radius.circular(24)),
    Paint()..color = Colors.white,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(const Rect.fromLTWH(28, 28, 744, 84), const Radius.circular(24)),
    Paint()..color = const Color(0xFF1F3C6D),
  );

  void drawText(String text, double x, double y, double w, double size, Color color, {bool bold = false, TextAlign align = TextAlign.left}) {
    final pb = ui.ParagraphBuilder(ui.ParagraphStyle(
      textAlign: align,
      fontSize: size,
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
    ))
      ..pushStyle(ui.TextStyle(color: color))
      ..addText(text);
    final p = pb.build()..layout(ui.ParagraphConstraints(width: w));
    canvas.drawParagraph(p, Offset(x, y));
  }

  drawText('Campus Distributed Architecture Benchmark', 56, 52, 680, 26, Colors.white, bold: true);

  final boxes = [
    ('Flutter Client', const Color(0xFFE84A5F), 60.0),
    ('ML Kit Offline', const Color(0xFF0D9488), 300.0),
    ('Gemini 3.5 AI', const Color(0xFFC59B27), 540.0),
  ];

  for (final b in boxes) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(b.$3, 150, 200, 120), const Radius.circular(18)),
      Paint()..color = b.$2.withValues(alpha: 0.14),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(b.$3, 150, 200, 120), const Radius.circular(18)),
      Paint()
        ..color = b.$2
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    drawText(b.$1, b.$3 + 10, 194, 180, 22, const Color(0xFF1F3C6D), bold: true, align: TextAlign.center);
  }

  drawText('Parallel Future.wait verification latency: 145 ms  |  Firestore Sync: < 40 ms', 56, 320, 688, 20, const Color(0xFF475569), align: TextAlign.center);

  final picture = recorder.endRecording();
  final img = await picture.toImage(800, 440);
  final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
  return 'data:image/png;base64,${base64Encode(byteData!.buffer.asUint8List())}';
}

Future<String> _generateLecturePdfBase64() async {
  final doc = pw.Document();
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'CS301: Algorithms & Complexity — Lecture 03',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Prof. Kamel Benali  •  Department of Computer Science  •  USTHB / Mascara',
            style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
          ),
          pw.Divider(thickness: 1.5),
          pw.SizedBox(height: 12),
          pw.Text(
            '1. Asymptotic Notation & Time Complexity',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Big-O notation O(g(n)) expresses an asymptotic upper bound on algorithm growth rate. '
            'Theta(g(n)) represents a tight bound when upper and lower bounds match, while Omega(g(n)) '
            'captures the best-case lower bound for sufficiently large input sizes n.',
            style: const pw.TextStyle(fontSize: 11, lineSpacing: 3),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            '2. Divide-and-Conquer & Master Theorem',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Bullet(text: 'Recurrence Form: T(n) = a T(n/b) + f(n) where a >= 1 and b > 1.'),
          pw.Bullet(text: 'Merge Sort achieves deterministic O(n log n) time with O(n) auxiliary space.'),
          pw.Bullet(text: 'Binary Search reduces search space by half per step, yielding O(log n) worst-case.'),
          pw.SizedBox(height: 12),
          pw.Text(
            '3. Dynamic Programming & Memoization',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Dynamic programming solves optimization problems exhibiting Optimal Substructure and '
            'Overlapping Subproblems. Caching subproblem solutions transforms exponential O(2^n) '
            'naive recursions (such as Fibonacci or 0/1 Knapsack) into polynomial O(n * W) solutions.',
            style: const pw.TextStyle(fontSize: 11, lineSpacing: 3),
          ),
        ],
      ),
    ),
  );
  final bytes = await doc.save();
  return base64Encode(bytes);
}

Future<void> _seedEmulatorData() async {
  final auth = FirebaseAuth.instance;
  final fs = FirebaseFirestore.instance;

  // Create or sign in primary test student
  const email = 'amine.bouzouada@univ-mascara.dz';
  const pass = 'CampusTest2026!';
  UserCredential cred;
  try {
    cred = await auth.signInWithEmailAndPassword(email: email, password: pass);
  } catch (_) {
    cred = await auth.createUserWithEmailAndPassword(email: email, password: pass);
  }
  final user = cred.user!;
  await user.updateDisplayName('Amine Bouzouada');
  _myUid = user.uid;

  final avatarAmine = await _makeAvatarBase64(const Color(0xFFE84A5F), Colors.white, 'AB');
  final avatarKamel = await _makeAvatarBase64(const Color(0xFF1F3C6D), const Color(0xFFC59B27), 'KB');
  final avatarSarah = await _makeAvatarBase64(const Color(0xFF0D9488), Colors.white, 'SB');
  final avatarYasmine = await _makeAvatarBase64(const Color(0xFF7C3AED), Colors.white, 'YM');
  final diagramImg = await _makeDiagramImageBase64();
  _pdfBase64 = await _generateLecturePdfBase64();

  // Also save PDF & PNG to emulator storage if writable for CreatePostScreen
  try {
    final pdfFile = File('/sdcard/Download/CS301_Algorithms_Lecture.pdf');
    await pdfFile.writeAsBytes(base64Decode(_pdfBase64));
    final pngBytes = base64Decode(diagramImg.split(',').last);
    final imgFile = File('/sdcard/Pictures/campus_diagram.png');
    await imgFile.writeAsBytes(pngBytes);
  } catch (e) {
    debugPrint('Storage write note: $e');
  }

  final now = DateTime.now();

  _myUser = UserModel(
    uid: _myUid,
    name: 'Amine Bouzouada',
    username: 'amine_cs',
    usernameLower: 'amine_cs',
    email: email,
    major: 'Computer Science',
    bio: 'Master 2 Distributed Systems & Mobile AI Researcher • Mustapha Stambouli University. Building Campus.',
    photoUrl: avatarAmine,
    createdAt: now.subtract(const Duration(days: 60)),
    postsCount: 2,
    followersCount: 3,
    followingCount: 2,
    followers: const ['student_sarah', 'prof_kamel', 'student_yasmine'],
    following: const ['prof_kamel', 'student_sarah'],
    isOnline: true,
    showOnlineStatus: true,
    showResume: true,
    verificationLevel: 3,
    verificationRole: 'student',
    academicEmail: 'a.bouzouada@univ-mascara.dz',
    verificationStatus: 'verified',
    earnedReplyPoints: 14,
    lastSeen: now,
  );

  await fs.collection('users').doc(_myUid).set({
    ..._myUser.toMap(),
    'isVerified': true,
    'studentId': '202231048291',
  });

  await fs.collection('users').doc('prof_kamel').set({
    'uid': 'prof_kamel',
    'name': 'Prof. Kamel Benali',
    'username': 'dr_kamel',
    'username_lower': 'dr_kamel',
    'email': 'k.benali@usthb.dz',
    'major': 'Computer Science',
    'bio': 'Professor of Algorithms & Distributed Systems • Faculty of Computer Science (USTHB).',
    'photoUrl': avatarKamel,
    'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 120))),
    'postsCount': 1,
    'followersCount': 2,
    'followingCount': 1,
    'followers': [_myUid, 'student_sarah'],
    'following': [_myUid],
    'isOnline': true,
    'showOnlineStatus': true,
    'showResume': false,
    'verificationLevel': 3,
    'verificationRole': 'professor',
    'isVerified': true,
    'academicEmail': 'k.benali@usthb.dz',
    'verificationStatus': 'verified',
    'earnedReplyPoints': 40,
    'lastSeen': Timestamp.fromDate(now),
  });

  await fs.collection('users').doc('student_sarah').set({
    'uid': 'student_sarah',
    'name': 'Sarah Benali',
    'username': 'sarah_ai',
    'username_lower': 'sarah_ai',
    'email': 's.benali@esi.dz',
    'major': 'Artificial Intelligence',
    'bio': 'AI & Computer Vision Student • Deep Learning & ML Kit enthusiast.',
    'photoUrl': avatarSarah,
    'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 90))),
    'postsCount': 1,
    'followersCount': 2,
    'followingCount': 2,
    'followers': [_myUid, 'prof_kamel'],
    'following': [_myUid, 'prof_kamel'],
    'isOnline': true,
    'showOnlineStatus': true,
    'showResume': true,
    'verificationLevel': 2,
    'verificationRole': 'student',
    'isVerified': true,
    'academicEmail': 's.benali@esi.dz',
    'verificationStatus': 'approved',
    'earnedReplyPoints': 8,
    'lastSeen': Timestamp.fromDate(now),
  });

  await fs.collection('users').doc('student_yasmine').set({
    'uid': 'student_yasmine',
    'name': 'Yasmine Mansouri',
    'username': 'yasmine_se',
    'username_lower': 'yasmine_se',
    'email': 'yasmine@gmail.com',
    'major': 'Software Engineering',
    'bio': 'Software Engineering Undergraduate • Open-source & Cloud Native',
    'photoUrl': avatarYasmine,
    'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 40))),
    'postsCount': 0,
    'followersCount': 0,
    'followingCount': 1,
    'followers': <String>[],
    'following': [_myUid],
    'isOnline': false,
    'showOnlineStatus': true,
    'showResume': false,
    'verificationLevel': 1,
    'verificationRole': 'student',
    'isVerified': true,
    'lastSeen': Timestamp.fromDate(now.subtract(const Duration(hours: 3))),
  });

  // Projects
  _myProjects = [
    ProjectModel(
      id: 'proj_1',
      uid: _myUid,
      title: 'Campus Academic Network',
      githubUrl: 'https://github.com/amine-cs/campus-flutter',
      description: 'Flutter 3.50 + Firebase + On-Device ML Kit Student ID Verification & Gemini AI Study Companion',
      createdAt: now.subtract(const Duration(days: 5)),
    ),
    ProjectModel(
      id: 'proj_2',
      uid: _myUid,
      title: 'PROGRES ML Kit Verifier',
      githubUrl: 'https://github.com/amine-cs/progres-mlkit-verifier',
      description: 'Parallel QR, OCR, and Face Detection pipeline for Algerian student cards.',
      createdAt: now.subtract(const Duration(days: 12)),
    ),
    ProjectModel(
      id: 'proj_3',
      uid: _myUid,
      title: 'ATS Resume PDF Engine',
      githubUrl: 'https://github.com/amine-cs/ats-pdf-generator',
      description: 'Cross-platform A4 ATS-compliant CV builder and PDF exporter in Dart.',
      createdAt: now.subtract(const Duration(days: 20)),
    ),
  ];

  for (final p in _myProjects) {
    await fs.collection('projects').doc(p.id).set(p.toMap());
  }

  // Resume
  _myResume = ResumeModel(
    uid: _myUid,
    firstName: 'Amine',
    lastName: 'Bouzouada',
    jobTitle: 'Mobile & AI Software Engineer',
    email: 'a.bouzouada@univ-mascara.dz',
    phone: '+213 555 24 89 10',
    location: 'Mascara, Algeria',
    linkedin: 'linkedin.com/in/amine-bouzouada',
    summary: 'Computer Science Master graduate specializing in Flutter cross-platform engineering, serverless Firebase architectures, and on-device ML Kit / Gemini LLM academic tooling.',
    experiences: const [
      ResumeExperience(
        jobTitle: 'Mobile Software Engineering Intern',
        company: 'Algerian EdTech Innovation Lab, Algiers',
        startDate: '2025-06',
        endDate: '',
        current: true,
        responsibilities: [
          'Architected the Campus academic social platform using Feature-First Clean Architecture in Flutter & Dart.',
          'Integrated parallel Google ML Kit QR, OCR, and Face verification reducing validation latency by 3x.',
          'Connected Gemini 3.5 Flash Lite multimodal API for real-time lecture PDF summarization.',
        ],
      ),
      ResumeExperience(
        jobTitle: 'Undergraduate Research Assistant',
        company: 'Mustapha Stambouli University CS Lab',
        startDate: '2024-02',
        endDate: '2025-05',
        current: false,
        responsibilities: [
          'Benchmarked NoSQL Firestore query patterns and optimistic UI state synchronization.',
          'Designed an automated A4 ATS-compliant CV generation module using Dart PDF.',
        ],
      ),
    ],
    educations: const [
      ResumeEducation(
        degree: 'Master of Science',
        specialization: 'Computer Science & Distributed AI',
        university: 'University Mustapha Stambouli of Mascara',
        graduationYear: '2026',
      ),
      ResumeEducation(
        degree: 'Bachelor of Science',
        specialization: 'Computer Systems',
        university: 'University Mustapha Stambouli of Mascara',
        graduationYear: '2024',
      ),
    ],
    technicalSkills: const ['Flutter', 'Dart', 'Firebase Auth & Firestore', 'Google ML Kit', 'Gemini API', 'Git & CI/CD'],
    personalSkills: const ['Technical Leadership', 'Academic Writing', 'Agile Collaboration', 'Problem Solving'],
    languages: const [
      ResumeLanguage(language: 'Arabic', level: 'Native'),
      ResumeLanguage(language: 'English', level: 'Professional Working'),
      ResumeLanguage(language: 'French', level: 'Fluent'),
    ],
    certificates: const [
      'Google Associate Android & Flutter Developer Track - 2025',
      'DeepLearning.AI Generative AI with LLMs - Coursera - 2025',
    ],
  );
  await fs.collection('users').doc(_myUid).collection('resume').doc('profile').set(_myResume.toMap());

  // Posts
  _postPdf = PostModel(
    id: 'post_pdf_1',
    authorName: 'Prof. Kamel Benali',
    authorUid: 'prof_kamel',
    authorPhoto: avatarKamel,
    major: 'Computer Science',
    content: 'Lecture 03 notes on Asymptotic Complexity, Master Theorem, and Dynamic Programming are uploaded. Open Campus AI below to summarize key takeaways or quiz yourself before Thursday\'s TD!',
    pdfBase64: _pdfBase64,
    pdfName: 'CS301_Algorithms_Complexity.pdf',
    likes: [_myUid, 'student_sarah', 'student_yasmine'],
    likesCount: 28,
    commentsCount: 2,
    createdAt: now.subtract(const Duration(minutes: 14)),
  );
  await fs.collection('posts').doc('post_pdf_1').set({
    ..._postPdf.toMap(),
    'pdfBase64': _pdfBase64,
    'pdfName': 'CS301_Algorithms_Complexity.pdf',
  });

  _postOwn = PostModel(
    id: 'post_own_1',
    authorName: 'Amine Bouzouada',
    authorUid: _myUid,
    authorPhoto: avatarAmine,
    major: 'Computer Science',
    content: 'Pushed our Campus v1.0 architecture milestone! Combining Feature-First Flutter slices, offline ML Kit card verification, and Gemini 3.5 Flash Lite PDF Q&A.',
    imageUrl: diagramImg,
    projectRefId: 'proj_1',
    projectRefTitle: 'Campus Academic Network',
    projectRefUrl: 'https://github.com/amine-cs/campus-flutter',
    likes: ['prof_kamel', 'student_sarah'],
    likesCount: 14,
    commentsCount: 3,
    createdAt: now.subtract(const Duration(minutes: 42)),
  );
  await fs.collection('posts').doc('post_own_1').set(_postOwn.toMap());

  await fs.collection('posts').doc('post_sarah_1').set({
    'authorName': 'Sarah Benali',
    'authorUid': 'student_sarah',
    'authorPhoto': avatarSarah,
    'major': 'Artificial Intelligence',
    'content': 'Anyone attending the AI & Computer Vision seminar in Amphi B this afternoon? Sharing our benchmark slides right after the session!',
    imageUrl: '',
    likes: [_myUid],
    likesCount: 9,
    commentsCount: 1,
    createdAt: now.subtract(const Duration(hours: 2)),
  });

  // Threaded comments on post_own_1
  await fs.collection('posts').doc('post_own_1').collection('comments').doc('c1').set({
    'authorName': 'Prof. Kamel Benali',
    'authorUid': 'prof_kamel',
    'authorPhoto': avatarKamel,
    'text': 'Clean Feature-First separation! How did you isolate optimistic like updates from full feed rebuilds?',
    'replyToCommentId': null,
    'replyToAuthorName': null,
    'likes': [_myUid],
    'likesCount': 3,
    'createdAt': Timestamp.fromDate(now.subtract(const Duration(minutes: 30))),
  });
  await fs.collection('posts').doc('post_own_1').collection('comments').doc('c2').set({
    'authorName': 'Amine Bouzouada',
    'authorUid': _myUid,
    'authorPhoto': avatarAmine,
    'text': 'Thank you Professor! We use FeedStateManager with ValueNotifier & GlobalKey isolation on LikeButtonWidget.',
    'replyToCommentId': 'c1',
    'replyToAuthorName': 'Prof. Kamel Benali',
    'likes': ['prof_kamel', 'student_sarah'],
    'likesCount': 2,
    'createdAt': Timestamp.fromDate(now.subtract(const Duration(minutes: 22))),
  });
  await fs.collection('posts').doc('post_own_1').collection('comments').doc('c3').set({
    'authorName': 'Sarah Benali',
    'authorUid': 'student_sarah',
    'authorPhoto': avatarSarah,
    'text': 'The GitHub project badge and ATS resume integration look super sharp!',
    'replyToCommentId': null,
    'replyToAuthorName': null,
    'likes': [_myUid],
    'likesCount': 1,
    'createdAt': Timestamp.fromDate(now.subtract(const Duration(minutes: 10))),
  });

  // Notifications
  final notifs = [
    {
      'targetUid': _myUid,
      'title': 'Prof. Kamel Benali liked your post',
      'subtitle': 'Pushed our Campus v1.0 architecture...',
      'type': 'like',
      'relatedId': 'post_own_1',
      'unread': true,
      'createdAt': Timestamp.fromDate(now.subtract(const Duration(minutes: 5))),
    },
    {
      'targetUid': _myUid,
      'title': 'Sarah Benali commented on your post',
      'subtitle': 'The GitHub project badge and ATS...',
      'type': 'comment',
      'relatedId': 'post_own_1',
      'unread': true,
      'createdAt': Timestamp.fromDate(now.subtract(const Duration(minutes: 10))),
    },
    {
      'targetUid': _myUid,
      'title': 'Yasmine Mansouri started following you',
      'subtitle': 'Tap to view their profile',
      'type': 'follow',
      'relatedId': 'student_yasmine',
      'unread': false,
      'createdAt': Timestamp.fromDate(now.subtract(const Duration(hours: 1))),
    },
    {
      'targetUid': _myUid,
      'title': 'Prof. Kamel Benali posted an update',
      'subtitle': 'Lecture 03 notes on Asymptotic...',
      'type': 'post',
      'relatedId': 'post_pdf_1',
      'unread': false,
      'createdAt': Timestamp.fromDate(now.subtract(const Duration(hours: 2))),
    },
  ];
  for (int i = 0; i < notifs.length; i++) {
    await fs.collection('notifications').doc('notif_$i').set(notifs[i]);
  }

  // Chats
  _chatIdSarah = ChatRepository.getConversationId(_myUid, 'student_sarah');
  await fs.collection('chats').doc(_chatIdSarah).set({
    'chatId': _chatIdSarah,
    'participants': [_myUid, 'student_sarah'],
    'lastMessage': 'Did you check the Lecture 03 PDF summary on Campus AI?',
    'lastSenderId': 'student_sarah',
    'lastMessageTime': Timestamp.fromDate(now.subtract(const Duration(minutes: 3))),
    'unreadBy': _myUid,
  });

  final msgsSarah = [
    {
      'senderId': 'student_sarah',
      'senderName': 'Sarah Benali',
      'text': 'Salam Amine! Ready for tomorrow\'s distributed systems presentation?',
      'imageUrl': '',
      'createdAt': Timestamp.fromDate(now.subtract(const Duration(minutes: 25))),
    },
    {
      'senderId': _myUid,
      'senderName': 'Amine Bouzouada',
      'text': 'Wa alaykum salam Sarah! Yes, just pushed the final Campus architecture benchmark.',
      'imageUrl': '',
      'createdAt': Timestamp.fromDate(now.subtract(const Duration(minutes: 18))),
    },
    {
      'senderId': _myUid,
      'senderName': 'Amine Bouzouada',
      'text': 'Here is our ML Kit + Gemini latency chart:',
      'imageUrl': diagramImg,
      'createdAt': Timestamp.fromDate(now.subtract(const Duration(minutes: 12))),
    },
    {
      'senderId': 'student_sarah',
      'senderName': 'Sarah Benali',
      'text': 'Did you check the Lecture 03 PDF summary on Campus AI?',
      'imageUrl': '',
      'createdAt': Timestamp.fromDate(now.subtract(const Duration(minutes: 3))),
    },
  ];
  for (int i = 0; i < msgsSarah.length; i++) {
    await fs.collection('chats').doc(_chatIdSarah).collection('messages').doc('m_$i').set(msgsSarah[i]);
  }

  final chatIdKamel = ChatRepository.getConversationId(_myUid, 'prof_kamel');
  await fs.collection('chats').doc(chatIdKamel).set({
    'chatId': chatIdKamel,
    'participants': [_myUid, 'prof_kamel'],
    'lastMessage': 'Office hours moved to Tuesday 10:00 AM, Room B12.',
    'lastSenderId': 'prof_kamel',
    'lastMessageTime': Timestamp.fromDate(now.subtract(const Duration(hours: 3))),
    'unreadBy': null,
  });
}

Future<void> _navigateTo(String id) async {
  final nav = _navKey.currentState;
  if (nav == null) return;
  _currentTarget = id;

  // Reset stack to a clean root before showing target
  nav.popUntil((route) => route.isFirst);
  await Future.delayed(const Duration(milliseconds: 120));

  switch (id) {
    case 'S01':
      nav.push(MaterialPageRoute(builder: (_) => const LoginScreen()));
      break;
    case 'S02':
      nav.push(MaterialPageRoute(builder: (_) => const SignUpScreen()));
      break;
    case 'S03':
      nav.push(MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()));
      break;
    case 'S04':
      nav.push(MaterialPageRoute(builder: (_) => const StudentCardVerificationScreen()));
      break;
    case 'S05':
      // Root is already HomeFeedScreen
      break;
    case 'S06':
      nav.push(MaterialPageRoute(builder: (_) => const CreatePostScreen()));
      break;
    case 'S07':
      nav.push(MaterialPageRoute(
        builder: (_) => PostDetailsScreen(
          post: _postOwn,
          postId: _postOwn.id,
          authorName: _postOwn.authorName,
          authorUid: _postOwn.authorUid,
          timeAgo: '42m ago',
          content: _postOwn.content,
          imageUrl: _postOwn.imageUrl,
          initialLikes: '${_postOwn.likesCount}',
          initialComments: '${_postOwn.commentsCount}',
        ),
      ));
      break;
    case 'S08a':
      nav.push(MaterialPageRoute(
        builder: (_) => PdfAiChatScreen(
          pdfBase64: _pdfBase64,
          pdfName: 'CS301_Algorithms_Complexity.pdf',
        ),
      ));
      break;
    case 'S09a':
      final ctx = nav.context;
      PostOptionsDialogs.showOptionsBottomSheet(
        ctx,
        post: _postOwn,
        currentUid: _myUid,
        postRepo: PostRepository(),
      );
      break;
    case 'S09b':
      showModalBottomSheet(
        context: nav.context,
        backgroundColor: Colors.white,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
        ),
        builder: (_) => SelectProjectBottomSheet(
          profileRepo: ProfileRepository(),
          onProjectSelected: (_) {},
        ),
      );
      break;
    case 'S12':
      nav.push(MaterialPageRoute(
        builder: (_) => ChatScreen(
          chatId: _chatIdSarah,
          userName: 'Sarah Benali',
          userStatus: 'Online • Campus Artificial Intelligence',
          recipientUid: 'student_sarah',
        ),
      ));
      break;
    case 'S13':
      nav.push(MaterialPageRoute(builder: (_) => const SearchScreen()));
      break;
    case 'S14a':
      nav.push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
      break;
    case 'S14b':
      nav.push(MaterialPageRoute(builder: (_) => const ProfileScreen(viewUid: 'prof_kamel')));
      break;
    case 'S16a':
      nav.push(MaterialPageRoute(builder: (_) => const _RetainedProjectsTabsView()));
      break;
    case 'S16b':
      nav.push(MaterialPageRoute(builder: (_) => const _RetainedResumePreviewView()));
      break;
    case 'S17':
      nav.push(MaterialPageRoute(builder: (_) => const EditProfileScreen()));
      break;
    case 'S18':
      nav.push(MaterialPageRoute(
        builder: (_) => EditResumeScreen(
          uid: _myUid,
          userProfile: _myUser,
          initialResume: _myResume,
          profileRepo: ProfileRepository(),
        ),
      ));
      break;
    case 'S19':
      nav.push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
      break;
    case 'S20':
      nav.push(MaterialPageRoute(builder: (_) => const ThemeCustomizationScreen()));
      break;
    case 'S21':
      nav.push(MaterialPageRoute(builder: (_) => VerificationSettingsScreen(user: _myUser)));
      break;
    case 'S22':
      nav.push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
      await Future.delayed(const Duration(milliseconds: 500));
      if (nav.mounted) {
        showDialog(
          context: nav.context,
          builder: (_) => AddProjectDialog(
            uid: _myUid,
            profileRepo: ProfileRepository(),
          ),
        );
      }
      break;
    case 'UNFOCUS':
      FocusManager.instance.primaryFocus?.unfocus();
      break;
  }
}

class _RetainedProjectsTabsView extends StatefulWidget {
  const _RetainedProjectsTabsView();

  @override
  State<_RetainedProjectsTabsView> createState() => _RetainedProjectsTabsViewState();
}

class _RetainedProjectsTabsViewState extends State<_RetainedProjectsTabsView> {
  int _idx = 0;
  final ProfileRepository _repo = ProfileRepository();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.navy, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'portfolio & tabs',
          style: GoogleFonts.varelaRound(
            color: AppColors.navy,
            fontSize: 22.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1.0),
          child: Divider(height: 1.0, color: AppColors.borderLight),
        ),
      ),
      body: ListView(
        children: [
          ProfileSegmentedControl(
            selectedIndex: _idx,
            onTabChanged: (i) => setState(() => _idx = i),
            postsCount: 2,
            projectsCount: _myProjects.length,
            showResumeTab: true,
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              'GITHUB PORTFOLIO PROJECTS',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: AppColors.textMuted,
                letterSpacing: 0.7,
              ),
            ),
          ),
          ..._myProjects.map((p) => ProjectCardWidget(
                project: p,
                isOwner: true,
                profileRepo: _repo,
              )),
        ],
      ),
    );
  }
}

class _RetainedResumePreviewView extends StatelessWidget {
  const _RetainedResumePreviewView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE5E7EB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.navy, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'ats resume',
          style: GoogleFonts.varelaRound(
            color: AppColors.navy,
            fontSize: 22.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1.0),
          child: Divider(height: 1.0, color: AppColors.borderLight),
        ),
      ),
      body: SingleChildScrollView(
        child: ResumeViewWidget(
          uid: _myUid,
          isMe: true,
          userProfile: _myUser,
          projects: _myProjects,
          resume: _myResume,
          profileRepo: ProfileRepository(),
        ),
      ),
    );
  }
}

Future<void> _startControlServer() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 45678);
  server.listen((HttpRequest req) async {
    try {
      final path = req.uri.path;
      if (path == '/goto') {
        final id = req.uri.queryParameters['id'] ?? 'S05';
        await _navigateTo(id);
        req.response
          ..statusCode = HttpStatus.ok
          ..write('OK:$id')
          ..close();
      } else if (path == '/status') {
        req.response
          ..statusCode = HttpStatus.ok
          ..write(jsonEncode({'target': _currentTarget, 'uid': _myUid}))
          ..close();
      } else {
        req.response
          ..statusCode = HttpStatus.notFound
          ..write('NOT_FOUND')
          ..close();
      }
    } catch (e) {
      req.response
        ..statusCode = HttpStatus.internalServerError
        ..write('ERR:$e')
        ..close();
    }
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
  FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
  FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: false);

  await ThemeService().init();
  await _seedEmulatorData();
  PresenceService().init();
  await _startControlServer();

  runApp(const _CaptureApp());
}

class _CaptureApp extends StatelessWidget {
  const _CaptureApp();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: ThemeService().themeNotifier,
      builder: (context, _, _) {
        return MaterialApp(
          title: 'Campus',
          navigatorKey: _navKey,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.buildTheme(
            primary: ThemeService().primary,
            navy: ThemeService().navy,
            surface: ThemeService().surface,
          ),
          home: const HomeFeedScreen(),
        );
      },
    );
  }
}
