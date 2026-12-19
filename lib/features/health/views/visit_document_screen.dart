import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../../design.dart';
import '../repositories/health_repository.dart';

class VisitDocumentScreen extends StatefulWidget {
  const VisitDocumentScreen({
    super.key,
    required this.repository,
    required this.document,
  });
  final HealthRepository repository;
  final VisitDocument document;
  @override
  State<VisitDocumentScreen> createState() => _VisitDocumentScreenState();
}

class _VisitDocumentScreenState extends State<VisitDocumentScreen> {
  final pages = <MemoryImage>[];
  String? error;
  bool loading = true;
  @override
  void initState() {
    super.initState();
    load();
  }

  void clearPages() {
    for (final page in pages) {
      unawaited(page.evict());
    }
    pages.clear();
  }

  @override
  void dispose() {
    clearPages();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      clearPages();
      error = null;
      loading = true;
    });
    try {
      final bytes = await widget.repository.content(widget.document);
      if (!mounted) return;
      if (bytes.length >= 5 &&
          String.fromCharCodes(bytes.sublist(0, 5)) == '%PDF-') {
        await for (final page in Printing.raster(bytes, dpi: 125)) {
          if (!mounted) return;
          final png = await page.toPng();
          if (!mounted) return;
          append(png);
        }
      } else {
        append(bytes);
      }
      if (pages.isEmpty) throw const FormatException();
    } catch (e) {
      if (mounted) setState(() => error = healthError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void append(Uint8List page) => setState(() => pages.add(MemoryImage(page)));
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.document.name,
        style: AppText.section,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
          if (loading) const LinearProgressIndicator(),
          if (error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: ErrorCard(error!, onRetry: load),
            ),
          Expanded(
            child: InteractiveViewer(
              maxScale: 5,
              child: ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: pages.length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Image(
                    image: pages[i],
                    fit: BoxFit.fitWidth,
                    semanticLabel: 'Trang ${i + 1}',
                    errorBuilder: (_, e, s) =>
                        ErrorCard('Không đọc được tài liệu.', onRetry: load),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
