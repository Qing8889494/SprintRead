import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:epubx/epubx.dart';
import '../../models/book.dart';
import 'epub_processor.dart';

class ReaderPage extends StatefulWidget {
  final Book book;

  const ReaderPage({super.key, required this.book});

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late PageController _pageController;
  int _currentIndex = 0;
  int _totalChapters = 0;

  List<EpubChapter> _chapters = [];
  List<String> _processedHtml = [];
  bool _loading = true;
  String? _error;

  static const _paperColor = Color(0xFFFBF9F1);

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _enterImmersive();
    _loadBook();
  }

  @override
  void dispose() {
    _exitImmersive();
    _pageController.dispose();
    super.dispose();
  }

  void _enterImmersive() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
  }

  void _exitImmersive() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  Future<void> _loadBook() async {
    try {
      final epubBook = await EpubProcessor.loadEpub(widget.book.filePath);
      final chapters = EpubProcessor.flattenChapters(epubBook.Chapters ?? []);

      if (chapters.isEmpty) {
        setState(() {
          _error = '本书没有可读取的章节';
          _loading = false;
        });
        return;
      }

      final processedHtml = <String>[];
      for (final chapter in chapters) {
        processedHtml.add(EpubProcessor.processChapter(chapter, epubBook));
      }

      setState(() {
        _chapters = chapters;
        _processedHtml = processedHtml;
        _totalChapters = chapters.length;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = '加载失败: $e';
        _loading = false;
      });
    }
  }

  void _goToPrevious() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _goToNext() {
    if (_currentIndex < _totalChapters - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  String _chapterTitle(int index) {
    if (index < 0 || index >= _chapters.length) return '';
    final title = _chapters[index].Title;
    if (title != null && title.isNotEmpty) return title;
    return 'Chapter ${index + 1}';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const ColoredBox(
        color: _paperColor,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return ColoredBox(
        color: _paperColor,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                _error!,
                style: const TextStyle(fontSize: 16, color: Colors.red),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    final padding = MediaQuery.of(context).size.width * 0.08;

    return ColoredBox(
      color: _paperColor,
      child: SafeArea(
        child: Column(
          children: [
            // 顶部章节名 — 浅灰，低调
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              child: Text(
                _chapterTitle(_currentIndex),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF9E9E9E),
                ),
              ),
            ),
            // 浅色分割线
            const Divider(height: 1, color: Color(0xFFE0E0E0)),
            // 正文区
            Expanded(
              child: GestureDetector(
                onTapUp: (details) {
                  final screenWidth = MediaQuery.of(context).size.width;
                  final tapX = details.localPosition.dx;
                  if (tapX < screenWidth * 0.15) {
                    _goToPrevious();
                  } else if (tapX > screenWidth * 0.85) {
                    _goToNext();
                  }
                },
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _totalChapters,
                  onPageChanged: (index) {
                    setState(() => _currentIndex = index);
                  },
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: EdgeInsets.all(padding),
                      child: SingleChildScrollView(
                        child: HtmlWidget(
                        _processedHtml[index],
                        textStyle: const TextStyle(
                          color: Color(0xFF212121),
                          decoration: TextDecoration.none,
                          height: 1.6,
                        ),
                      ),
                      ),
                    );
                  },
                ),
              ),
            ),
            // 底部页码
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Text(
                '${_currentIndex + 1} / $_totalChapters',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFFBDBDBD),
                  fontWeight: FontWeight.w300,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
