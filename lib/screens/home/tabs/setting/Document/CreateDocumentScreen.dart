// lib/screens/home/tabs/setting/Document/CreateDocumentScreen.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide FormData, MultipartFile;
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:pdfx/pdfx.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:developer' as developer;

import 'package:inspego/screens/auth/service/auth_service.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';

// Define the base URL
const String baseUrl = 'https://inspego.elitesportholding.com';

class CreateDocumentScreen extends StatefulWidget {
  const CreateDocumentScreen({super.key});

  @override
  _CreateDocumentScreenState createState() => _CreateDocumentScreenState();
}

class _CreateDocumentScreenState extends State<CreateDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  File? _pdfFile;
  bool _isLoading = false;

  List<dynamic> _documents = [];
  bool _listLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDocuments();
  }

  Future<void> _fetchDocuments() async {
    setState(() => _listLoading = true);
    try {
      final dio = Dio();
      final response = await dio.get(
        '$baseUrl/api/documents/mine',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AuthService.sessionToken}',
            'Accept': 'application/json',
          },
        ),
      );

      developer.log('Fetch documents in create: ${response.statusCode} - ${response.data}');

      if (response.statusCode == 200) {
        setState(() {
          _documents = response.data['data'] ?? [];
          _listLoading = false;
        });
      } else {
        setState(() => _listLoading = false);
      }
    } catch (e) {
      developer.log('Fetch documents error in create: $e');
      setState(() => _listLoading = false);
    }
  }

  Future<void> _pickPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result != null && result.files.single.path != null) {
        setState(() => _pdfFile = File(result.files.single.path!));
      }
    } catch (e) {
      developer.log('Pick PDF error: $e');
      Get.snackbar('error'.tr, 'failed_to_pick_pdf'.tr, snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _submitDocument() async {
    if (!_formKey.currentState!.validate() || _pdfFile == null) {
      Get.snackbar('error'.tr, 'please_fill_all_fields_and_select_pdf'.tr,
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final dio = Dio();
      final formData = FormData.fromMap({
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'pdf': await MultipartFile.fromFile(
          _pdfFile!.path,
          filename: _pdfFile!.path.split('/').last,
        ),
      });

      final response = await dio.post(
        '$baseUrl/api/documents',
        data: formData,
        options: Options(headers: {'Authorization': 'Bearer ${AuthService.sessionToken}'}),
      );

      developer.log('Submit response: ${response.statusCode} - ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        _titleController.clear();
        _descriptionController.clear();
        _pdfFile = null;
        _formKey.currentState?.reset();
        Get.snackbar('success'.tr, response.data['message'] ?? 'document_created'.tr,
            snackPosition: SnackPosition.BOTTOM);
        _fetchDocuments();
      } else {
        final msg = response.data?['message'] ?? 'document_creation_failed'.tr;
        Get.snackbar('error'.tr, msg, snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      developer.log('Submit error: $e');
      Get.snackbar('error'.tr, 'Creation failed: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ------------------ OPEN / VIEW ------------------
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
      await Get.to(() => _PdfReaderPageCreate(title: title ?? 'document'.tr, bytes: bytes));
    } catch (e) {
      Get.snackbar('error'.tr, 'failed_to_open_document: ${e.toString()}'.tr,
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<Uint8List> _fetchPdfBytesById(int id) async {
    final dio = Dio();

    // 1) Try to get {file_url} then fetch bytes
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
    } catch (_) {
      // continue to fallback
    }

    // 2) Fallback: endpoint returns bytes directly
    final fileResp = await dio.get(
      '$baseUrl/api/documents/$id/download',
      options: Options(
        headers: {'Authorization': 'Bearer ${AuthService.sessionToken}'},
        responseType: ResponseType.bytes,
      ),
    );
    if (fileResp.statusCode == 200) {
      final data = fileResp.data;
      return data is Uint8List ? data : Uint8List.fromList(List<int>.from(data));
    }
    throw 'Failed to fetch file bytes';
  }

  // ------------------ DOWNLOAD ------------------
  Future<void> _downloadDocument(String idStr) async {
    final int id = int.tryParse(idStr) ?? 0;
    if (id == 0) {
      Get.snackbar('error'.tr, 'Invalid document ID'.tr, snackPosition: SnackPosition.BOTTOM);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final dio = Dio();

      // Try with {file_url}
      try {
        final meta = await dio.get(
          '$baseUrl/api/documents/$id/download',
          options: Options(headers: {'Authorization': 'Bearer ${AuthService.sessionToken}'}),
        );

        if (meta.statusCode == 200 && meta.data is Map && meta.data['file_url'] != null) {
          final url = (meta.data['file_url'] as String).replaceAll('http://localhost', baseUrl);
          final fileResp = await dio.get(url, options: Options(responseType: ResponseType.bytes));
          if (fileResp.statusCode == 200) {
            final directory = await getApplicationDocumentsDirectory();
            final file = File('${directory.path}/document_${id}.pdf');
            final data = fileResp.data is Uint8List
                ? fileResp.data as Uint8List
                : Uint8List.fromList(List<int>.from(fileResp.data));
            await file.writeAsBytes(data);
            Get.snackbar('success'.tr, 'document_downloaded'.tr, snackPosition: SnackPosition.BOTTOM);
            return;
          }
        }
      } catch (_) {}

      // Fallback: direct bytes
      final resp = await dio.get(
        '$baseUrl/api/documents/$id/download',
        options: Options(
          headers: {'Authorization': 'Bearer ${AuthService.sessionToken}'},
          responseType: ResponseType.bytes,
        ),
      );
      if (resp.statusCode == 200) {
        final directory = await getApplicationDocumentsDirectory();
        final file = File('${directory.path}/document_${id}.pdf');
        final data = resp.data is Uint8List
            ? resp.data as Uint8List
            : Uint8List.fromList(List<int>.from(resp.data));
        await file.writeAsBytes(data);
        Get.snackbar('success'.tr, 'document_downloaded'.tr, snackPosition: SnackPosition.BOTTOM);
      } else {
        Get.snackbar('error'.tr, 'failed_to_download_document'.tr, snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      Get.snackbar('error'.tr, 'failed_to_download_document: ${e.toString()}'.tr,
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ------------------ DELETE (manquante) ------------------
  Future<void> _deleteDocument(String idStr) async {
    final int id = int.tryParse(idStr) ?? 0;
    if (id == 0) {
      Get.snackbar('error'.tr, 'Invalid document ID'.tr, snackPosition: SnackPosition.BOTTOM);
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('confirm_delete'.tr),
        content: Text('delete_document_confirm'.tr),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('no'.tr)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: Text('yes'.tr, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    try {
      final dio = Dio();
      final response = await dio.delete(
        '$baseUrl/api/documents/$id',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AuthService.sessionToken}',
            'Accept': 'application/json',
          },
        ),
      );

      developer.log('Delete response in create: ${response.statusCode} - ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 204) {
        Get.snackbar('success'.tr, 'document_deleted'.tr, snackPosition: SnackPosition.BOTTOM);
        _fetchDocuments();
      } else {
        final msg = response.data?['message'] ?? 'document_deletion_failed'.tr;
        Get.snackbar('error'.tr, msg, snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      developer.log('Delete error in create: $e');
      Get.snackbar('error'.tr, 'document_deletion_failed: ${e.toString()}'.tr,
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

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
                                text: 'manage_documents'.tr,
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
              // Form
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: GlassCard(
                    tint: cs.primary.withOpacity(0.1),
                    radius: 20,
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.add_circle_outline, color: cs.primary, size: 28),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'create_new_document'.tr,
                                  style: tt.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _titleController,
                            decoration: InputDecoration(
                              labelText: 'document_title'.tr,
                              prefixIcon: const Icon(Icons.title),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              filled: true,
                              fillColor: cs.surface.withOpacity(0.5),
                            ),
                            validator: (v) => (v == null || v.isEmpty) ? 'please_enter_title'.tr : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _descriptionController,
                            decoration: InputDecoration(
                              labelText: 'document_description'.tr,
                              prefixIcon: const Icon(Icons.description),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              filled: true,
                              fillColor: cs.surface.withOpacity(0.5),
                            ),
                            maxLines: 3,
                            validator: (v) => (v == null || v.isEmpty) ? 'please_enter_description'.tr : null,
                          ),
                          const SizedBox(height: 16),
                          GestureDetector(
                            onTap: _pickPdf,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: (_pdfFile != null
                                    ? cs.primary.withOpacity(0.1)
                                    : cs.surface.withOpacity(0.7)),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: cs.primary.withOpacity(0.2)),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.picture_as_pdf,
                                      color: _pdfFile != null ? cs.primary : cs.onSurface),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Text(
                                      _pdfFile == null
                                          ? 'select_pdf'.tr
                                          : '${'selected'.tr}: ${_pdfFile!.path.split('/').last}',
                                      style: tt.bodyLarge?.copyWith(
                                        color: _pdfFile != null ? cs.primary : cs.onSurface,
                                        fontWeight: _pdfFile != null ? FontWeight.w600 : FontWeight.normal,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: _isLoading
                                ? const CircularProgressIndicator()
                                : ElevatedButton(
                                    onPressed: _submitDocument,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: cs.primary,
                                      foregroundColor: cs.onPrimary,
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text('submit'.tr, style: tt.titleMedium),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // List
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'your_documents'.tr,
                        style: tt.headlineSmall?.copyWith(
                          color: cs.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_listLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (_documents.isEmpty)
                        Center(
                          child: Text(
                            'no_documents_yet_create_one_above'.tr,
                            style: tt.bodyMedium?.copyWith(color: cs.onSurface.withOpacity(0.7)),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _documents.length,
                          itemBuilder: (context, index) {
                            final document = _documents[index];
                            final idStr = document['id'].toString();
                            final createdAt = DateFormat('MMM dd, yyyy')
                                .format(DateTime.parse(document['created_at']));
                            final title = (document['title'] ?? 'Untitled').toString();

                            return Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              child: Card(
                                child: ListTile(
                                  leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                                  title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(document['description'] ?? '',
                                          maxLines: 1, overflow: TextOverflow.ellipsis),
                                      Text(createdAt,
                                          style: tt.bodySmall?.copyWith(
                                              color: cs.onSurface.withOpacity(0.6))),
                                    ],
                                  ),
                                  onTap: () => _openDocumentById(idStr, title: title),
                                  trailing: PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'open') {
                                        _openDocumentById(idStr, title: title);
                                      } else if (value == 'download') {
                                        _downloadDocument(idStr);
                                      } else if (value == 'delete') {
                                        _deleteDocument(idStr); // <- maintenant existe
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      const PopupMenuItem(
                                        value: 'open',
                                        child: Row(
                                          children: [
                                            Icon(Icons.open_in_new, size: 18),
                                            SizedBox(width: 8),
                                            Flexible(child: Text('Open')),
                                          ],
                                        ),
                                      ),
                                      const PopupMenuItem(
                                        value: 'download',
                                        child: Row(
                                          children: [
                                            Icon(Icons.download, size: 18),
                                            SizedBox(width: 8),
                                            Flexible(child: Text('Download')),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(Icons.delete, size: 18, color: cs.error),
                                            const SizedBox(width: 8),
                                            const Flexible(child: Text('Delete')),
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

// --------- Simple in-app PDF reader (this screen route) ---------
class _PdfReaderPageCreate extends StatefulWidget {
  const _PdfReaderPageCreate({required this.title, required this.bytes});

  final String title;
  final Uint8List bytes;

  @override
  State<_PdfReaderPageCreate> createState() => _PdfReaderPageCreateState();
}

class _PdfReaderPageCreateState extends State<_PdfReaderPageCreate> {
  late PdfControllerPinch _controller;

  @override
  void initState() {
    super.initState();
    _controller = PdfControllerPinch(
      document: PdfDocument.openData(widget.bytes),
      initialPage: 1,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        backgroundColor: cs.surface.withOpacity(0.9),
        foregroundColor: cs.onSurface,
        centerTitle: true,
      ),
      body: PdfViewPinch(
        controller: _controller,
        onDocumentError: (e) {
          Get.snackbar('error'.tr, e.toString(), snackPosition: SnackPosition.BOTTOM);
        },
      ),
    );
  }
}
