import 'dart:io' show File;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/book.dart';
import 'reader/reader_page.dart';

class LibraryPage extends StatelessWidget {
  final List<Book> importedBooks;
  final bool isImporting;
  final Future<void> Function(String filePath, String fileName) onBookImported;

  const LibraryPage({
    super.key,
    required this.importedBooks,
    required this.isImporting,
    required this.onBookImported,
  });

  Future<void> _importFile(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['epub'],
    );

    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      final path = file.path;
      final name = file.name;
      if (path != null) {
        await onBookImported(path, name);
      }
    }
  }

  void _openBook(BuildContext context, Book book) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderPage(book: book),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Library'),
        centerTitle: true,
        actions: [
          if (isImporting)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.upload),
              tooltip: '导入书籍',
              onPressed: () => _importFile(context),
            ),
        ],
      ),
      body: importedBooks.isEmpty
          ? const Center(
              child: Text(
                '点击右上角导入书籍',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.62,
              ),
              itemCount: importedBooks.length,
              itemBuilder: (context, index) {
                final book = importedBooks[index];
                return _BookCard(
                  book: book,
                  onTap: () => _openBook(context, book),
                );
              },
            ),
    );
  }
}

class _BookCard extends StatelessWidget {
  final Book book;
  final VoidCallback onTap;

  const _BookCard({required this.book, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 封面
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: book.hasCover
                  ? Image.file(
                      File(book.coverImagePath!),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const _PlaceholderCover(),
                    )
                  : const _PlaceholderCover(),
            ),
          ),
          const SizedBox(height: 6),
          // 书名
          Text(
            book.displayName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 2),
          // 作者
          Text(
            book.author ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderCover extends StatelessWidget {
  const _PlaceholderCover();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey.shade200,
      child: Center(
        child: Icon(Icons.book, size: 40, color: Colors.grey.shade400),
      ),
    );
  }
}
