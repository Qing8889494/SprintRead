import 'package:flutter/material.dart';
import '../models/book.dart';
import 'library_page.dart';
import 'notebook_page.dart';
import 'reader/epub_processor.dart';

class ShellPage extends StatefulWidget {
  const ShellPage({super.key});

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int _currentIndex = 0;
  final List<Book> _importedBooks = [];
  bool _isImporting = false;

  Future<void> _addBook(String filePath, String fileName) async {
    if (_isImporting) return;

    setState(() => _isImporting = true);

    try {
      final epubBook = await EpubProcessor.loadEpub(filePath);
      final title = EpubProcessor.extractTitle(epubBook);
      final author = EpubProcessor.extractAuthor(epubBook);
      final coverPath = await EpubProcessor.extractAndSaveCover(epubBook);

      final book = Book(
        filePath: filePath,
        fileName: fileName,
        title: title,
        author: author,
        coverImagePath: coverPath,
      );

      setState(() {
        final alreadyExists =
            _importedBooks.any((b) => b.filePath == filePath);
        if (!alreadyExists) {
          _importedBooks.add(book);
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导入失败: $e')),
        );
      }
    } finally {
      setState(() => _isImporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          LibraryPage(
            importedBooks: _importedBooks,
            isImporting: _isImporting,
            onBookImported: _addBook,
          ),
          const NotebookPage(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.library_books),
            label: 'Library',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.book),
            label: 'Notebook',
          ),
        ],
      ),
    );
  }
}
