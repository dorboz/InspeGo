// lib/screens/home/tabs/setting/article/ShowArtcile.dart

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:inspego/screens/auth/service/auth_service.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';

// ✅ Always use your production host
const String baseUrl = 'https://inspego.elitesportholding.com';

class ShowArticleScreen extends StatefulWidget {
  const ShowArticleScreen({super.key});

  @override
  State<ShowArticleScreen> createState() => _ShowArticleScreenState();
}

class _ShowArticleScreenState extends State<ShowArticleScreen> {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      connectTimeout: Duration(seconds: 15),
      receiveTimeout: Duration(seconds: 20),
    ),
  );

  List<dynamic> _articles = [];
  bool _isLoading = true;
  Map<String, dynamic>? _selectedArticle;

  @override
  void initState() {
    super.initState();
    _fetchArticles();
  }

  Options _authOptions() {
    final token = AuthService.sessionToken;
    return Options(headers: {
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    });
  }

  String _fixUrl(String url) {
    // Replace any http://localhost… with your baseUrl
    if (url.contains('localhost')) {
      return url.replaceAll(RegExp(r'^http://localhost'), baseUrl);
    }
    // Force https on same host if needed
    if (url.startsWith('http://inspego.elitesportholding.com')) {
      return url.replaceFirst('http://', 'https://');
    }
    return url;
  }

  Future<void> _fetchArticles() async {
    setState(() => _isLoading = true);
    try {
      final token = AuthService.sessionToken;
      if (token == null || token.isEmpty) {
        Get.snackbar('error'.tr, 'please_login_first'.tr,
            snackPosition: SnackPosition.BOTTOM);
        setState(() => _isLoading = false);
        return;
      }

      final res = await _dio.get(
        '/api/research/articles/mine',
        options: _authOptions(),
      );

      if (res.statusCode == 200) {
        final data = res.data;
        final list = (data is Map && data['data'] is List)
            ? (data['data'] as List)
            : (data is List ? data : <dynamic>[]);
        setState(() {
          _articles = list;
          _isLoading = false;
        });
      } else {
        Get.snackbar('error'.tr, 'failed_to_load_articles'.tr,
            snackPosition: SnackPosition.BOTTOM);
        setState(() => _isLoading = false);
      }
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401) {
        Get.snackbar('unauthorized'.tr, 'please_login_first'.tr,
            snackPosition: SnackPosition.BOTTOM);
      } else {
        Get.snackbar('error'.tr, 'failed_to_load_articles'.tr,
            snackPosition: SnackPosition.BOTTOM);
      }
      setState(() => _isLoading = false);
    } catch (_) {
      Get.snackbar('error'.tr, 'failed_to_load_articles'.tr,
          snackPosition: SnackPosition.BOTTOM);
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchArticleDetails(int id) async {
    setState(() => _isLoading = true);
    try {
      final res = await _dio.get(
        '/api/research/articles/$id',
        options: _authOptions(),
      );

      if (res.statusCode == 200) {
        final raw = (res.data is Map && res.data['data'] != null)
            ? res.data['data']
            : res.data;
        final Map<String, dynamic> data =
            (raw is Map<String, dynamic>) ? raw : <String, dynamic>{};

        final img = data['image_url'];
        if (img is String && img.isNotEmpty) {
          data['image_url'] = _fixUrl(img);
        }

        setState(() {
          _selectedArticle = data;
          _isLoading = false;
        });
      } else {
        Get.snackbar('error'.tr, 'failed_to_load_article'.tr,
            snackPosition: SnackPosition.BOTTOM);
        setState(() => _isLoading = false);
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        Get.snackbar('unauthorized'.tr, 'please_login_first'.tr,
            snackPosition: SnackPosition.BOTTOM);
      } else {
        Get.snackbar('error'.tr, 'failed_to_load_article'.tr,
            snackPosition: SnackPosition.BOTTOM);
      }
      setState(() => _isLoading = false);
    } catch (_) {
      Get.snackbar('error'.tr, 'failed_to_load_article'.tr,
          snackPosition: SnackPosition.BOTTOM);
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedGradientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      // ✅ FIX: padding est un double, pas un EdgeInsets
                      const BrandLogo(size: 48, padding: 8),
                      const SizedBox(width: 16),
                      Expanded(
                        child: NeonTitle(
                          text: 'show_article'.tr,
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
                  GlassCard(
                    tint: cs.primary.withOpacity(0.1),
                    child: _isLoading
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: CircularProgressIndicator(),
                            ),
                          )
                        : _selectedArticle == null
                            ? _buildArticleList(context)
                            : _buildArticleDetails(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildArticleList(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      children: [
        Text(
          'all_articles'.tr,
          style: tt.headlineSmall?.copyWith(
            color: cs.onSurface,
            fontWeight: FontWeight.bold,
          ),
          textAlign: Get.locale?.languageCode == 'ar'
              ? TextAlign.right
              : TextAlign.left,
        ),
        const SizedBox(height: 16),
        if (_articles.isEmpty)
          Text(
            'no_articles_found'.tr,
            style: tt.bodyLarge?.copyWith(
              color: cs.onSurface.withOpacity(0.7),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _articles.length,
            itemBuilder: (context, index) {
              final article = _articles[index] as Map<String, dynamic>;
              final int id = article['id'] is int
                  ? article['id']
                  : int.tryParse('${article['id']}') ?? 0;
              return GestureDetector(
                onTap: () => _fetchArticleDetails(id),
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.surface.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cs.primary.withOpacity(0.2)),
                  ),
                  child: Text(
                    article['title']?.toString() ?? 'Untitled',
                    style: tt.bodyLarge?.copyWith(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: Get.locale?.languageCode == 'ar'
                        ? TextAlign.right
                        : TextAlign.left,
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildArticleDetails(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final body = _selectedArticle?['body']?.toString() ?? 'No content';
    final imageUrl = _selectedArticle?['image_url']?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => setState(() => _selectedArticle = null),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedArticle?['title']?.toString() ?? 'Untitled',
                    style: tt.headlineSmall?.copyWith(
                      color: cs.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: Get.locale?.languageCode == 'ar'
                        ? TextAlign.right
                        : TextAlign.left,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'status: ${_selectedArticle?['status'] ?? 'unknown'}',
                    style: tt.bodySmall?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'created_at: ${_selectedArticle?['created_at'] ?? ''}',
                    style: tt.bodySmall?.copyWith(
                      color: cs.onSurface.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          body,
          style: tt.bodyLarge?.copyWith(
            color: cs.onSurface.withOpacity(0.9),
            height: 1.4,
          ),
          textAlign: Get.locale?.languageCode == 'ar'
              ? TextAlign.right
              : TextAlign.left,
        ),
        if (imageUrl != null && imageUrl.isNotEmpty) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              imageUrl,
              fit: BoxFit.cover,
              width: double.infinity,
              height: 200,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 200,
                color: cs.surface,
                child: Center(child: Text('failed_to_load_image'.tr)),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
