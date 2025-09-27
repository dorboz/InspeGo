// lib/screens/home/tabs/setting/Document/ShowDocumentScreen.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:inspego/screens/auth/service/auth_service.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';

// === Flip-Book ===
import 'package:page_flip/page_flip.dart';
import 'package:lottie/lottie.dart';

// Backend base URL
const String baseUrl = 'https://inspego.elitesportholding.com';

class ShowDocumentScreen extends StatefulWidget {
  const ShowDocumentScreen({
    super.key,
    this.forTeacher = false,
    this.initialDocumentId,
  });

  final bool forTeacher;
  final String? initialDocumentId;

  @override
  _ShowDocumentScreenState createState() => _ShowDocumentScreenState();
}

class _ShowDocumentScreenState extends State<ShowDocumentScreen> {
  List<dynamic> _documents = [];
  bool _isLoading = true;
  Map<String, dynamic>? _selectedDocument;

  @override
  void initState() {
    super.initState();
    _fetchDocuments();
    if (widget.initialDocumentId != null) {
      _fetchDocumentDetails(widget.initialDocumentId!);
    }
  }

  Future<void> _fetchDocuments() async {
    setState(() => _isLoading = true);
    try {
      final dio = Dio();
      final response = await dio.get(
        '$baseUrl/api/documents/for-me',
        options: Options(headers: {'Authorization': 'Bearer ${AuthService.sessionToken}'}),
      );
      if (response.statusCode == 200) {
        setState(() {
          _documents = response.data['data'] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchDocumentDetails(String idStr) async {
    final int id = int.parse(idStr);
    setState(() => _isLoading = true);
    try {
      final dio = Dio();
      final response = await dio.get(
        '$baseUrl/api/documents/$id',
        options: Options(headers: {'Authorization': 'Bearer ${AuthService.sessionToken}'}),
      );
      if (response.statusCode == 200) {
        setState(() {
          _selectedDocument = response.data['data'] ?? response.data;
          _isLoading = false;
        });
      } else {
        Get.snackbar('error'.tr, 'failed_to_load_document'.tr, snackPosition: SnackPosition.BOTTOM);
        setState(() => _isLoading = false);
      }
    } catch (e) {
      Get.snackbar('error'.tr, 'failed_to_load_document: ${e.toString()}'.tr, snackPosition: SnackPosition.BOTTOM);
      setState(() => _isLoading = false);
    }
  }

  /// ---- OPEN / VIEW ----
  Future<void> _openDocumentById(String idStr, {String? title}) async {
    final int id = int.tryParse(idStr) ?? 0;
    if (id == 0) {
      Get.snackbar('error'.tr, 'Invalid document ID'.tr, snackPosition: SnackPosition.BOTTOM);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final bytes = await _fetchPdfBytesById(id);
      if (!mounted) return;
      await Get.to(() => _PdfReaderPage(title: title ?? 'document'.tr, bytes: bytes));
    } catch (e) {
      Get.snackbar('error'.tr, 'failed_to_open_document: ${e.toString()}'.tr, snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// 1) GET meta -> file_url, 2) GET bytes (fallback: direct bytes)
  Future<Uint8List> _fetchPdfBytesById(int id) async {
    final dio = Dio();
    try {
      final metaResp = await dio.get(
        '$baseUrl/api/documents/$id/download',
        options: Options(headers: {'Authorization': 'Bearer ${AuthService.sessionToken}'}),
      );
      if (metaResp.statusCode == 200 && metaResp.data is Map && metaResp.data['file_url'] != null) {
        final url = (metaResp.data['file_url'] as String).replaceAll('http://localhost', baseUrl);
        final fileResp = await dio.get(url, options: Options(responseType: ResponseType.bytes));
        if (fileResp.statusCode == 200) {
          final data = fileResp.data;
          return data is Uint8List ? data : Uint8List.fromList(List<int>.from(data));
        }
      }
    } catch (_) {}
    final fileResp = await dio.get(
      '$baseUrl/api/documents/$id/download',
      options: Options(headers: {'Authorization': 'Bearer ${AuthService.sessionToken}'}, responseType: ResponseType.bytes),
    );
    if (fileResp.statusCode == 200) {
      final data = fileResp.data;
      return data is Uint8List ? data : Uint8List.fromList(List<int>.from(data));
    }
    throw 'Failed to fetch file bytes';
  }

  /// ---- DOWNLOAD ----
  Future<void> _downloadDocument(String idStr) async {
    final int id = int.parse(idStr);
    setState(() => _isLoading = true);
    try {
      final dio = Dio();
      final downloadResponse = await dio.get(
        '$baseUrl/api/documents/$id/download',
        options: Options(headers: {'Authorization': 'Bearer ${AuthService.sessionToken}'}),
      );
      if (downloadResponse.statusCode == 200) {
        final fileUrl = downloadResponse.data['file_url'].toString().replaceAll('http://localhost', baseUrl);
        final fileResponse = await dio.get(fileUrl, options: Options(responseType: ResponseType.bytes));

        if (fileResponse.statusCode == 200) {
          Directory? directory;
          if (Platform.isAndroid) {
            directory = (await getExternalStorageDirectories(type: StorageDirectory.downloads))?.first;
          } else if (Platform.isIOS) {
            directory = await getApplicationDocumentsDirectory();
          }
          if (directory == null) throw 'Unable to get storage directory';

          final file = File('${directory.path}/document_${id}.pdf');
          final data = fileResponse.data is Uint8List
              ? fileResponse.data as Uint8List
              : Uint8List.fromList(List<int>.from(fileResponse.data));
          await file.writeAsBytes(data);
          Get.snackbar('Success', 'Document downloaded to ${directory.path}');
        } else {
          Get.snackbar('Error', 'Failed to download document');
        }
      } else {
        Get.snackbar('Error', 'Failed to get download link');
      }
    } catch (e) {
      Get.snackbar('Error', e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
                      IconButton(
                        icon: Icon(Get.locale?.languageCode == 'ar' ? Icons.arrow_forward : Icons.arrow_back, color: cs.onSurface),
                        onPressed: () => Get.back(),
                      ),
                      const BrandLogo(size: 48, padding: 8),
                      const SizedBox(width: 16),
                      Expanded(
                        child: NeonTitle(
                          text: 'show_document'.tr,
                          colors: [cs.primary, cs.secondary],
                          textAlign: Get.locale?.languageCode == 'ar' ? TextAlign.right : TextAlign.left,
                          style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w900, fontSize: 28, letterSpacing: -0.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  GlassCard(
                    tint: cs.primary.withOpacity(0.1),
                    child: _isLoading
                        ? const Center(child: Padding(padding: EdgeInsets.all(24.0), child: CircularProgressIndicator()))
                        : _selectedDocument == null
                            ? _buildDocumentList(context)
                            : _buildDocumentDetails(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentList(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      children: [
        Text(
          widget.forTeacher ? 'assigned_documents'.tr : 'your_documents'.tr,
          style: tt.headlineSmall?.copyWith(color: cs.onSurface, fontWeight: FontWeight.bold),
          textAlign: Get.locale?.languageCode == 'ar' ? TextAlign.right : TextAlign.left,
        ),
        const SizedBox(height: 16),
        if (_documents.isEmpty)
          Text('no_documents_found'.tr, style: tt.bodyLarge?.copyWith(color: cs.onSurface.withOpacity(0.7)))
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _documents.length,
            itemBuilder: (context, index) {
              final document = _documents[index];
              final idStr = document['id'].toString();
              final title = (document['title'] ?? 'Untitled').toString();

              return GestureDetector(
                onTap: () => _openDocumentById(idStr, title: title),
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.surface.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cs.primary.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.picture_as_pdf, color: Colors.red),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: tt.bodyLarge?.copyWith(color: cs.onSurface, fontWeight: FontWeight.w600),
                          textAlign: Get.locale?.languageCode == 'ar' ? TextAlign.right : TextAlign.left,
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        tooltip: 'download'.tr,
                        icon: const Icon(Icons.download),
                        onPressed: () => _downloadDocument(idStr),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildDocumentDetails(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final idStr = _selectedDocument!['id'].toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => setState(() => _selectedDocument = null)),
            Expanded(
              child: Text(
                _selectedDocument!['title'] ?? 'Untitled',
                style: tt.headlineSmall?.copyWith(color: cs.onSurface, fontWeight: FontWeight.bold),
                textAlign: Get.locale?.languageCode == 'ar' ? TextAlign.right : TextAlign.left,
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => _openDocumentById(idStr, title: _selectedDocument!['title']?.toString()),
              icon: const Icon(Icons.picture_as_pdf),
              label: Text('open'.tr),
              style: ElevatedButton.styleFrom(
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('description'.tr, style: tt.bodyMedium?.copyWith(color: cs.onSurface, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(
          _selectedDocument!['description'] ?? 'No description',
          style: tt.bodyLarge?.copyWith(color: cs.onSurface.withOpacity(0.8), height: 1.4),
          textAlign: Get.locale?.languageCode == 'ar' ? TextAlign.right : TextAlign.left,
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () => _downloadDocument(idStr),
          icon: const Icon(Icons.download),
          label: Text('download_document'.tr),
          style: ElevatedButton.styleFrom(
            backgroundColor: cs.primary,
            foregroundColor: cs.onPrimary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }
}

/// =======================
/// In-app PDF reader (PDF ⇄ Flip-book)
/// =======================
class _PdfReaderPage extends StatefulWidget {
  const _PdfReaderPage({required this.title, required this.bytes});

  final String title;
  final Uint8List bytes;

  @override
  State<_PdfReaderPage> createState() => _PdfReaderPageState();
}

class _PdfReaderPageState extends State<_PdfReaderPage> with SingleTickerProviderStateMixin {
  // Keys pour rebuild propre
  static const _pdfViewKey = ValueKey('pdf-view');
  static const _flipViewKey = ValueKey('flip-view');

  PdfControllerPinch? _controller; // nullable pour pouvoir recréer proprement

  // FlipBook
  final _flipKey = GlobalKey<PageFlipWidgetState>();
  final TransformationController _transformationController = TransformationController();
  TapDownDetails? _doubleTapDetails;

  bool _showFlip = false;
  bool _rendering = true;
  String? _renderError;
  List<Uint8List> _pagesBytes = [];
  int _currentPage = 1; // 1-based
  int _totalPages = 0;
  bool _showHints = true;

  // PDF readiness (désactive nav tant que pagesCount==0)
  bool _pdfViewReady = false;

  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _createPdfController(initialPage: 1);

    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);
    _fadeController.forward();

    _prepareFlipImages();
  }

  void _createPdfController({required int initialPage}) {
    // Dispose ancien contrôleur si nécessaire
    _controller?.dispose();
    _pdfViewReady = false;

    _controller = PdfControllerPinch(
      document: PdfDocument.openData(widget.bytes),
      initialPage: initialPage,
    );

    _controller!.addListener(() {
      final p = _controller!.page ?? initialPage;
      if (!_showFlip && p != _currentPage) {
        setState(() => _currentPage = p);
      }
    });
  }

  Future<void> _prepareFlipImages() async {
    setState(() {
      _rendering = true;
      _renderError = null;
    });
    try {
      final doc = await PdfDocument.openData(widget.bytes);
      final count = doc.pagesCount;
      final out = <Uint8List>[];
      for (int i = 1; i <= count; i++) {
        final page = await doc.getPage(i);
        final img = await page.render(
          width: page.width * 2,
          height: page.height * 2,
          format: PdfPageImageFormat.png,
          backgroundColor: '#FFFFFF',
        );
        await page.close();
        if (img != null) out.add(img.bytes);
      }
      await doc.close();
      if (!mounted) return;
      setState(() {
        _pagesBytes = out;
        _totalPages = count;
        _rendering = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _renderError = e.toString();
        _rendering = false;
      });
    }
  }

  String _formatPageText(int current, int total) {
    final locale = Get.locale?.languageCode;
    if (locale == 'ar') return '$total/$current الصفحة';
    if (locale == 'fr') return 'Page $current/$total';
    return 'Page $current/$total';
  }

  void _toggleView() {
    setState(() {
      _showFlip = !_showFlip;
      if (!_showFlip) {
        // 👉 On revient au PDF : recréer le controller avec initialPage = _currentPage
        _createPdfController(initialPage: _currentPage);
      }
    });

    if (_showFlip && _pagesBytes.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final target = (_currentPage - 1).clamp(0, _pagesBytes.length - 1);
        _flipKey.currentState?.goToPage(target);
      });
    }
  }

  void _onFlipChanged(int newPageZeroBased) {
    final np = newPageZeroBased + 1;
    if (_currentPage != np) {
      setState(() {
        _currentPage = np;
        if (_currentPage > 1 && _showHints) _showHints = false;
        _transformationController.value = Matrix4.identity();
      });
    }
  }

  void _goFirst() {
    if (_showFlip) {
      _flipKey.currentState?.goToPage(0);
      setState(() {
        _currentPage = 1;
        _showHints = true;
      });
    } else {
      if (_controller == null) return;
      _controller!.jumpToPage(1);
    }
  }

  void _prev() {
    if (_currentPage <= 1) return;
    if (_showFlip) {
      _flipKey.currentState?.previousPage();
    } else {
      if (!_pdfViewReady || _controller == null || (_controller!.pagesCount ?? 0) == 0) return;
      _controller!.previousPage(duration: const Duration(milliseconds: 250), curve: Curves.easeInOut);
    }
  }

  void _next() {
    final pdfTotal = _controller?.pagesCount ?? 0;
    final total = _totalPages == 0 ? pdfTotal : _totalPages;
    if (total > 0 && _currentPage >= total) return;

    if (_showFlip) {
      _flipKey.currentState?.nextPage();
    } else {
      if (!_pdfViewReady || _controller == null || pdfTotal == 0) return;
      _controller!.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeInOut);
    }
  }

  void _onDoubleTap() {
    if (_transformationController.value != Matrix4.identity()) {
      _transformationController.value = Matrix4.identity();
    } else {
      final pos = _doubleTapDetails?.localPosition ?? Offset.zero;
      _transformationController.value = Matrix4.identity()
        ..translate(-pos.dx * 2, -pos.dy * 2)
        ..scale(3.0);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _transformationController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Widget _navBar(Color fg) {
    final pdfCount = _controller?.pagesCount ?? 0;
    final canUsePdfNav = !_showFlip && _pdfViewReady && pdfCount > 0;
    final canUseFlipNav = _showFlip && _pagesBytes.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(onPressed: (canUsePdfNav || canUseFlipNav) ? _prev : null, icon: Icon(Icons.arrow_back, color: fg)),
          Text(
            _formatPageText(_currentPage, _totalPages == 0 ? pdfCount : _totalPages),
            style: TextStyle(color: fg, fontWeight: FontWeight.bold),
          ),
          IconButton(onPressed: (canUsePdfNav || canUseFlipNav) ? _next : null, icon: Icon(Icons.arrow_forward, color: fg)),
        ],
      ),
    );
  }

  Widget _buildFlipBody(Color bg, Color fg, bool isDark) {
    if (_rendering) return const Center(child: CircularProgressIndicator());
    if (_renderError != null) {
      return Center(child: Padding(padding: const EdgeInsets.all(20), child: Text('Erreur de rendu: $_renderError', style: TextStyle(color: fg))));
    }
    if (_pagesBytes.isEmpty) return Center(child: Text('Document vide', style: TextStyle(color: fg)));

    return FadeTransition(
      opacity: _fadeAnim,
      child: GestureDetector(
        onDoubleTapDown: (d) => _doubleTapDetails = d,
        onDoubleTap: _onDoubleTap,
        child: PageFlipWidget(
          key: _flipKey,
          backgroundColor: Colors.transparent,
          onPageFlipped: _onFlipChanged,
          // lastPage en InteractiveViewer
          lastPage: InteractiveViewer(
            transformationController: _transformationController,
            minScale: 1.0,
            maxScale: 5.0,
            child: Container(
              color: Colors.transparent,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle, color: isDark ? Colors.blueAccent : Colors.blue, size: 60),
                    const SizedBox(height: 12),
                    Text('Fin du document', style: TextStyle(color: fg, fontSize: 20)),
                    TextButton(
                      onPressed: _goFirst,
                      child: Text('Retour au début', style: TextStyle(color: isDark ? Colors.blueAccent : Colors.blue)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          children: _pagesBytes.asMap().entries.map((e) {
            final idx = e.key;
            final bytes = e.value;
            return InteractiveViewer(
              transformationController: _transformationController,
              minScale: 1.0,
              maxScale: 5.0,
              child: Stack(
                children: [
                  Container(
                    color: isDark ? Colors.black : Colors.white,
                    alignment: Alignment.center,
                    child: Image.memory(bytes, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
                  ),
                  if (_showHints && idx == 0 && _currentPage == 1)
                    Center(child: _SafeLottie.asset('assets/Swipe_Left.json', width: 180, height: 180)),
                  if (idx > 0 && _currentPage == idx + 1)
                    Positioned(bottom: 16, right: 16, child: _SafeLottie.asset('assets/Swipe_Left.json', width: 72, height: 72)),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? Colors.black : Colors.white;
    final fg = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        backgroundColor: cs.surface.withOpacity(0.9),
        foregroundColor: cs.onSurface,
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: _showFlip ? 'Mode PDF' : 'Mode Flip-book',
            icon: Icon(_showFlip ? Icons.picture_as_pdf : Icons.auto_stories),
            onPressed: _toggleView,
          ),
          if (_showFlip) IconButton(tooltip: 'Première page', icon: const Icon(Icons.first_page), onPressed: _goFirst),
        ],
      ),
      body: Column(
        children: [
          _navBar(fg),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _showFlip
                  ? KeyedSubtree(key: _flipViewKey, child: _buildFlipBody(bg, fg, isDark))
                  : KeyedSubtree(
                      key: _pdfViewKey,
                      child: PdfViewPinch(
                        key: const ValueKey('pdf-pinch'),
                        controller: _controller!,
                        onDocumentLoaded: (details) {
                          setState(() {
                            _totalPages = details.pagesCount;
                            _currentPage = _controller!.page ?? _currentPage;
                            _pdfViewReady = true;
                          });
                        },
                        onDocumentError: (e) {
                          Get.snackbar('error'.tr, e.toString(), snackPosition: SnackPosition.BOTTOM);
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Helper discret pour éviter un crash si l’animation Lottie est manquante.
class _SafeLottie extends StatelessWidget {
  final String asset;
  final double? width;
  final double? height;
  const _SafeLottie.asset(this.asset, {this.width, this.height, super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _probe(context),
      builder: (_, snap) {
        if (snap.connectionState == ConnectionState.done && snap.data == true) {
          return Lottie.asset(asset, width: width, height: height, repeat: true);
        }
        return const SizedBox.shrink();
      },
    );
  }

  Future<bool> _probe(BuildContext context) async {
    try {
      await DefaultAssetBundle.of(context).load(asset);
      return true;
    } catch (_) {
      return false;
    }
  }
}
