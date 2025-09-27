import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide FormData, MultipartFile;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:inspego/screens/auth/service/auth_service.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';

// Define the base URL
const String baseUrl = 'https://inspego.elitesportholding.com';

class CreateArticleScreen extends StatefulWidget {
  final int? articleId;
  const CreateArticleScreen({super.key, this.articleId});

  @override
  _CreateArticleScreenState createState() => _CreateArticleScreenState();
}

class _CreateArticleScreenState extends State<CreateArticleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  XFile? _image;
  String? _currentImageUrl;
  bool _isLoading = false;
  List<dynamic> _articles = [];
  bool _listLoading = true;
  int? editingId;

  @override
  void initState() {
    super.initState();
    editingId = widget.articleId;
    _fetchArticles();
    if (editingId != null) {
      _fetchArticleDetails(editingId!);
    }
  }

  Future<void> _fetchArticles() async {
    setState(() {
      _listLoading = true;
    });

    try {
      final dio = Dio();
      final response = await dio.get(
        '$baseUrl/api/research/articles/mine',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AuthService.sessionToken}',
          },
        ),
      );

      if (response.statusCode == 200) {
        setState(() {
          _articles = response.data['data'];
          _listLoading = false;
        });
      } else {
        Get.snackbar('error'.tr, 'failed_to_load_articles'.tr, snackPosition: SnackPosition.BOTTOM);
        setState(() {
          _listLoading = false;
        });
      }
    } catch (e) {
      Get.snackbar('error'.tr, 'failed_to_load_articles: ${e.toString()}'.tr, snackPosition: SnackPosition.BOTTOM);
      setState(() {
        _listLoading = false;
      });
    }
  }

  Future<void> _fetchArticleDetails(int id) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final dio = Dio();
      final response = await dio.get(
        '$baseUrl/api/research/articles/$id',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AuthService.sessionToken}',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data['data'];
        _titleController.text = data['title'] ?? '';
        _bodyController.text = data['body'] ?? '';
        String imageUrl = data['image_url'] ?? '';
        if (imageUrl.contains('localhost')) {
          imageUrl = imageUrl.replaceAll('http://localhost', baseUrl);
        }
        _currentImageUrl = imageUrl;
        setState(() {
          _isLoading = false;
        });
      } else {
        Get.snackbar('error'.tr, 'failed_to_load_article'.tr, snackPosition: SnackPosition.BOTTOM);
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      Get.snackbar('error'.tr, 'failed_to_load_article: ${e.toString()}'.tr, snackPosition: SnackPosition.BOTTOM);
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _startEdit(int id) async {
    await _fetchArticleDetails(id);
    setState(() {
      editingId = id;
    });
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        setState(() {
          _image = pickedFile;
          _currentImageUrl = null; // Clear current if new picked
        });
      }
    } catch (e) {
      Get.snackbar('error'.tr, 'failed_to_pick_image'.tr,
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _submitArticle() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final dio = Dio();
      final isEditing = editingId != null;
      String url = isEditing 
          ? '$baseUrl/api/research/articles/${editingId}' 
          : '$baseUrl/api/research/articles';
      Map<String, dynamic> requestData = {
        'title': _titleController.text,
        'body': _bodyController.text,
      };

      final formData = FormData.fromMap({
        ...requestData,
        if (_image != null) 'image': await MultipartFile.fromFile(_image!.path,
            filename: _image!.name),
      });

      dynamic response;
      if (isEditing) {
        response = await dio.put(url, data: formData, options: Options(
          headers: {
            'Authorization': 'Bearer ${AuthService.sessionToken}',
          },
        ));
      } else {
        response = await dio.post(url, data: formData, options: Options(
          headers: {
            'Authorization': 'Bearer ${AuthService.sessionToken}',
          },
        ));
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!isEditing) {
          final articleId = response.data['data']['id'];
          await _submitForReview(articleId);
        } else {
          Get.snackbar('success'.tr, 'article_updated'.tr,
              snackPosition: SnackPosition.BOTTOM);
        }
        // Clear form after success
        _titleController.clear();
        _bodyController.clear();
        _image = null;
        _currentImageUrl = null;
        setState(() {
          editingId = null;
        });
        _fetchArticles();
      } else {
        final msg = response.data?['message'] ?? 'article_creation_failed'.tr;
        Get.snackbar('error'.tr, msg, snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      Get.snackbar('error'.tr, e.toString(),
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _submitForReview(int articleId) async {
    try {
      final dio = Dio();
      final submitResponse = await dio.post(
        '$baseUrl/api/research/articles/$articleId/submit',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AuthService.sessionToken}',
          },
        ),
      );

      if (submitResponse.statusCode == 200 ||
          submitResponse.statusCode == 201) {
        Get.snackbar('success'.tr, 'article_created'.tr,
            snackPosition: SnackPosition.BOTTOM);
      } else {
        Get.snackbar('error'.tr, 'article_submission_failed'.tr,
            snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      Get.snackbar('error'.tr, 'article_submission_failed: ${e.toString()}'.tr,
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _deleteArticle(int id) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: Text('confirm_delete'.tr),
        content: Text('are_you_sure_delete_article'.tr),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: Text('cancel'.tr)),
          TextButton(onPressed: () => Get.back(result: true), child: Text('delete'.tr)),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final dio = Dio();
      final response = await dio.delete(
        '$baseUrl/api/research/articles/$id',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AuthService.sessionToken}',
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        Get.snackbar('success'.tr, 'article_deleted'.tr, snackPosition: SnackPosition.BOTTOM);
        _fetchArticles();
      } else {
        Get.snackbar('error'.tr, 'failed_to_delete_article'.tr, snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      Get.snackbar('error'.tr, 'failed_to_delete_article: ${e.toString()}'.tr, snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isEditing = editingId != null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedGradientBackground(
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            IconButton(
                              icon: Icon(
                                Get.locale?.languageCode == 'ar' ? Icons.arrow_forward : Icons.arrow_back,
                                color: cs.onSurface,
                              ),
                              onPressed: () => Get.back(),
                            ),
                            const BrandLogo(size: 48, padding: 8),
                            const SizedBox(width: 16),
                            Expanded(
                              child: NeonTitle(
                                text: isEditing ? 'edit_article'.tr : 'create_article'.tr,
                                colors: [cs.primary, cs.secondary],
                                textAlign: Get.locale?.languageCode == 'ar'
                                    ? TextAlign.right
                                    : TextAlign.left,
                                style: tt.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 28,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
              // Form Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: GlassCard(
                    tint: cs.primary.withOpacity(0.1),
                    radius: 20,
                    padding: const EdgeInsets.all(24),
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.add_circle_outline, color: cs.primary, size: 28),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      isEditing ? 'edit_existing_article'.tr : 'create_new_article'.tr,
                                      style: tt.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Form(
                                key: _formKey,
                                child: Column(
                                  children: [
                                    // Title Field
                                    TextFormField(
                                      controller: _titleController,
                                      decoration: InputDecoration(
                                        labelText: 'article_title'.tr,
                                        prefixIcon: const Icon(Icons.title),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        filled: true,
                                        fillColor: cs.surface.withOpacity(0.5),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'please_enter_title'.tr;
                                        }
                                        return null;
                                      },
                                   
                                    ),
                                    const SizedBox(height: 16),

                                    // Body Field
                                    TextFormField(
                                      controller: _bodyController,
                                      decoration: InputDecoration(
                                        labelText: 'article_body'.tr,
                                        prefixIcon: const Icon(Icons.description),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        filled: true,
                                        fillColor: cs.surface.withOpacity(0.5),
                                      ),
                                      maxLines: 5,
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'please_enter_body'.tr;
                                        }
                                        return null;
                                      },
                                      
                                    ),
                                    const SizedBox(height: 16),

                                    // Image Picker
                                    GestureDetector(
                                      onTap: _pickImage,
                                      child: Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: (_image != null || _currentImageUrl != null ? cs.primary.withOpacity(0.1) : cs.surface.withOpacity(0.7)),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                              color: cs.primary.withOpacity(0.2)),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(Icons.image, color: _image != null || _currentImageUrl != null ? cs.primary : cs.onSurface),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: Text(
                                                _image == null
                                                    ? (_currentImageUrl != null
                                                        ? 'change_image'.tr
                                                        : 'select_image'.tr)
                                                    : _image!.name,
                                                style: tt.bodyLarge
                                                    ?.copyWith(color: _image != null || _currentImageUrl != null ? cs.primary : cs.onSurface),
                                              ),
                                            ),
                                            if (_image != null)
                                              Padding(
                                                padding:
                                                    const EdgeInsets.only(left: 8),
                                                child: Image.file(
                                                  File(_image!.path),
                                                  width: 50,
                                                  height: 50,
                                                  fit: BoxFit.cover,
                                                ),
                                              )
                                            else if (_currentImageUrl != null)
                                              Padding(
                                                padding:
                                                    const EdgeInsets.only(left: 8),
                                                child: Image.network(
                                                  _currentImageUrl!,
                                                  width: 50,
                                                  height: 50,
                                                  fit: BoxFit.cover,
                                                  errorBuilder:
                                                      (context, error, stackTrace) =>
                                                          Icon(Icons.error),
                                                ),
                                              )
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 24),

                                    // Submit Button
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton(
                                        onPressed: _isLoading ? null : _submitArticle,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: cs.primary,
                                          foregroundColor: cs.onPrimary,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 32, vertical: 16),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                        ),
                                        child: _isLoading
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor: AlwaysStoppedAnimation<Color>(
                                                      Colors.white),
                                                ),
                                              )
                                            : Text(
                                                isEditing
                                                    ? 'update'.tr
                                                    : 'submit'.tr,
                                                style: tt.labelLarge,
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              // List Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'your_articles'.tr,
                            style: tt.headlineSmall?.copyWith(
                              color: cs.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_listLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (_articles.isEmpty)
                        Center(
                          child: Text(
                            'no_articles_yet_create_one_above'.tr,
                            style: tt.bodyMedium?.copyWith(color: cs.onSurface.withOpacity(0.7)),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _articles.length,
                          itemBuilder: (context, index) {
                            final article = _articles[index];
                            final id = article['id'];
                            final createdAt = DateFormat('MMM dd, yyyy').format(DateTime.parse(article['created_at']));
                            final bodyPreview = (article['body'] ?? '').length > 50 
                                ? '${(article['body'] ?? '').substring(0, 50)}...' 
                                : article['body'] ?? '';
                            return Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              child: Card(
                                child: ListTile(
                                  leading: const Icon(Icons.article, color: Colors.blue),
                                  title: Text(article['title'] ?? 'Untitled', maxLines: 1, overflow: TextOverflow.ellipsis),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(bodyPreview, maxLines: 1, overflow: TextOverflow.ellipsis),
                                      Text('Status: ${article['status'] ?? 'unknown'}', style: tt.bodySmall?.copyWith(color: cs.primary)),
                                      Text(createdAt, style: tt.bodySmall?.copyWith(color: cs.onSurface.withOpacity(0.6))),
                                    ],
                                  ),
                                  trailing: PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _startEdit(id);
                                      } else if (value == 'delete') {
                                        _deleteArticle(id);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Row(
                                          children: [
                                            Icon(Icons.edit, size: 18, color: cs.primary),
                                            const SizedBox(width: 8),
                                            Flexible(
                                              child: Text('edit'.tr),
                                            ),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(Icons.delete, size: 18, color: cs.error),
                                            const SizedBox(width: 8),
                                            Flexible(
                                              child: Text('delete'.tr),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  isThreeLine: false,
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}