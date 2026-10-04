import 'package:anime_waifu/core/async/safe_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:google_fonts/google_fonts.dart';

/// BookReaderPage — streams free books via embed WebView `lib/screens/media/book_reader_page.dart:1`
/// Supports: OpenLibrary `https://openlibrary.org/books/OL...`, Internet Archive `https://archive.org/stream/{ia}?ui=embed`,
/// Project Gutenberg `https://www.gutenberg.org/ebooks/{id}` / `gutendex`, Google Books `https://books.google.com/books?id=...&output=embed`
class BookReaderPage extends StatefulWidget {
  final String readUrl;
  final String title;
  final String readLabel;
  const BookReaderPage({
    super.key,
    required this.readUrl,
    required this.title,
    this.readLabel = 'Reader',
  });

  @override
  State<BookReaderPage> createState() => _BookReaderPageState();
}

class _BookReaderPageState extends State<BookReaderPage> {
  InAppWebViewController? _ctrl;
  double _progress = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A14),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              widget.readLabel,
              style: GoogleFonts.outfit(
                color: Colors.amberAccent.withValues(alpha: 0.7),
                fontSize: 11,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.open_in_new_rounded,
              color: Colors.white70,
              size: 18,
            ),
            onPressed: () => _ctrl?.loadUrl(
              urlRequest: URLRequest(url: WebUri(widget.readUrl)),
            ),
          ),
        ],
        bottom: _progress < 1
            ? PreferredSize(
                preferredSize: const Size.fromHeight(2),
                child: LinearProgressIndicator(
                  value: _progress,
                  backgroundColor: Colors.white10,
                  valueColor: const AlwaysStoppedAnimation(Colors.amberAccent),
                  minHeight: 2,
                ),
              )
            : null,
      ),
      body: InAppWebView(
        initialUrlRequest: URLRequest(url: WebUri(widget.readUrl)),
        initialSettings: InAppWebViewSettings(
          javaScriptEnabled: true,
          domStorageEnabled: true,
          useHybridComposition: true,
          mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
          mediaPlaybackRequiresUserGesture: false,
          allowsInlineMediaPlayback: true,
        ),
        onWebViewCreated: (c) => _ctrl = c,
        onProgressChanged: (_, p) => setState(() => _progress = p / 100),
        onLoadStop: (_, _) => setState(() => _progress = 1),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: _btn(Icons.arrow_back_rounded, 'Back', () async {
                  final ctrl = _ctrl;
                  if (ctrl != null && await ctrl.canGoBack()) {
                    safeUnawaited(
                      () => ctrl.goBack(),
                      context: 'book_reader_page.goBack',
                    );
                  }
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _btn(
                  Icons.refresh_rounded,
                  'Reload',
                  () => _ctrl?.reload(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _btn(
                  Icons.menu_book_rounded,
                  'Open',
                  () => _ctrl?.loadUrl(
                    urlRequest: URLRequest(url: WebUri(widget.readUrl)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _btn(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.amberAccent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.22)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.amberAccent, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: Colors.amberAccent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
