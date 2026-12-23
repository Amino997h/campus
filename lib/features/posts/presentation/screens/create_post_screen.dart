import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/ui_helpers.dart';
import '../../data/post_repository.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _contentController = TextEditingController();
  final PostRepository _postRepo = PostRepository();

  String? _base64Image;
  Uint8List? _imageBytes;
  String? _pdfBase64;
  String? _pdfName;
  bool _isPosting = false;

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _base64Image = base64Encode(bytes);
        _imageBytes = bytes;
      });
    }
  }

  void _removeImage() {
    setState(() {
      _base64Image = null;
      _imageBytes = null;
    });
  }

  Future<void> _pickPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        if (mounted) {
          UIHelpers.showSnackBar(
            context,
            'Could not read the selected PDF file.',
            backgroundColor: Colors.redAccent,
          );
        }
        return;
      }

      if (bytes.length > 700 * 1024) {
        if (mounted) {
          UIHelpers.showSnackBar(
            context,
            'PDF file is too large (max 700 KB).',
            backgroundColor: Colors.redAccent,
          );
        }
        return;
      }

      setState(() {
        _pdfBase64 = base64Encode(bytes);
        _pdfName = file.name;
      });
    } catch (e) {
      if (mounted) {
        UIHelpers.showSnackBar(
          context,
          'Error picking PDF: $e',
          backgroundColor: Colors.redAccent,
        );
      }
    }
  }

  void _removePdf() {
    setState(() {
      _pdfBase64 = null;
      _pdfName = null;
    });
  }

  Future<void> _handlePost() async {
    final text = _contentController.text.trim();
    if (text.isEmpty && _base64Image == null && _pdfBase64 == null) return;

    setState(() {
      _isPosting = true;
    });

    try {
      await _postRepo.createPost(
        text: text,
        imageUrl: _base64Image,
        pdfBase64: _pdfBase64,
        pdfName: _pdfName,
      );
      if (mounted) {
        Navigator.pop(context);
        UIHelpers.showSnackBar(
          context,
          'Post published to campus!',
          backgroundColor: AppColors.primary,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isPosting = false;
        });
        UIHelpers.showSnackBar(
          context,
          'Error publishing post: $e',
          backgroundColor: Colors.redAccent,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: AppColors.navy, size: 26),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Text(
          'New Post',
          style: GoogleFonts.varelaRound(
            color: AppColors.navy,
            fontSize: 20.0,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Center(
              child: ElevatedButton(
                onPressed: _isPosting ? null : _handlePost,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20.0),
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18.0, vertical: 8.0),
                ),
                child: _isPosting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Post',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const Divider(height: 1, color: AppColors.borderLight),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _contentController,
                    maxLines: null,
                    minLines: 4,
                    autofocus: true,
                    style: const TextStyle(
                      fontSize: 16.0,
                      color: AppColors.textDark,
                      height: 1.5,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Share a note, image, or PDF with campus...',
                      hintStyle: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 16.0,
                      ),
                      border: InputBorder.none,
                    ),
                  ),
                  if (_pdfBase64 != null && _pdfName != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14.0, vertical: 12.0),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16.0),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40.0,
                            height: 40.0,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                            child: Icon(
                              Icons.picture_as_pdf_rounded,
                              color: AppColors.primary,
                              size: 22.0,
                            ),
                          ),
                          const SizedBox(width: 12.0),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _pdfName!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.0,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'PDF Document • Ready for Campus AI',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded,
                                size: 20, color: AppColors.textMuted),
                            onPressed: _removePdf,
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_imageBytes != null) ...[
                    const SizedBox(height: 16),
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16.0),
                          child: Image.memory(
                            _imageBytes!,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: _removeImage,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.6),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.borderLight)),
            ),
            child: Row(
              children: [
                IconButton(
                  iconSize: 26.0,
                  icon: Icon(
                    Icons.add_photo_alternate_rounded,
                    color: AppColors.primary,
                  ),
                  tooltip: 'Add Image',
                  onPressed: _pickImage,
                ),
                IconButton(
                  iconSize: 26.0,
                  icon: Icon(
                    Icons.picture_as_pdf_rounded,
                    color: AppColors.primary,
                  ),
                  tooltip: 'Attach PDF',
                  onPressed: _pickPdf,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _pdfName != null
                        ? 'PDF: $_pdfName'
                        : (_imageBytes != null
                            ? 'Image attached'
                            : 'Attach an image or PDF'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: (_pdfName != null || _imageBytes != null)
                          ? AppColors.primary
                          : AppColors.textMuted,
                      fontWeight: (_pdfName != null || _imageBytes != null)
                          ? FontWeight.bold
                          : FontWeight.normal,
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
}
