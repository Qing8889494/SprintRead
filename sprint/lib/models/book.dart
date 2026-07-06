class Book {
  final String filePath;
  final String fileName;
  final String? title;
  final String? author;
  final String? coverImagePath;

  const Book({
    required this.filePath,
    required this.fileName,
    this.title,
    this.author,
    this.coverImagePath,
  });

  String get displayName => title ?? fileName;

  bool get hasCover => coverImagePath != null;
}
