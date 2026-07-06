import 'dart:convert';
import 'dart:io';
import 'package:epubx/epubx.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class EpubProcessor {
  /// 读取 EPUB 文件并解析
  static Future<EpubBook> loadEpub(String filePath) async {
    final file = File(filePath);
    final bytes = await file.readAsBytes();
    return EpubReader.readBook(bytes);
  }

  /// 递归展平章节层级为线性列表
  static List<EpubChapter> flattenChapters(List<EpubChapter> chapters) {
    final result = <EpubChapter>[];
    for (final chapter in chapters) {
      result.add(chapter);
      final subs = chapter.SubChapters;
      if (subs != null && subs.isNotEmpty) {
        result.addAll(flattenChapters(subs));
      }
    }
    return result;
  }

  /// 将 HTML 中的图片 src 替换为 base64 data URI
  static String resolveImages(
    String html,
    Map<String, EpubByteContentFile> images,
  ) {
    final lookup = <String, String>{};
    for (final entry in images.entries) {
      final content = entry.value.Content;
      if (content == null) continue;
      final mime = entry.value.ContentMimeType;
      final base64 = base64Encode(content);
      lookup[entry.key.toLowerCase()] = 'data:$mime;base64,$base64';
    }

    final imgRegex = RegExp(
      '<img[^>]+src="([^"]+)"[^>]*>',
      caseSensitive: false,
    );

    return html.replaceAllMapped(imgRegex, (match) {
      final origSrc = match.group(1)!;
      final filename = origSrc.split('/').last.split('\\').last;
      final dataUri = lookup[filename.toLowerCase()];
      if (dataUri != null) {
        return match.group(0)!.replaceAll(origSrc, dataUri);
      }
      return match.group(0)!;
    });
  }

  /// 将所有 CSS 内容注入为 <style> 标签
  static String injectCss(
    String html,
    Map<String, EpubTextContentFile> cssFiles,
  ) {
    // 重置 <a> 标签样式，避免 flutter_widget_from_html 默认的下划线和蓝色文字
    const resetCss = '<style>a{text-decoration:none;color:inherit;}</style>';
    final epubStyles = cssFiles.values
        .map((css) => '<style>${css.Content}</style>')
        .join('\n');
    final allStyles = '$resetCss\n$epubStyles';
    return '$allStyles\n$html';
  }

  /// 处理单个章节：注入 CSS + 替换图片 + 移除超链接
  static String processChapter(
    EpubChapter chapter,
    EpubBook epubBook,
  ) {
    String html = chapter.HtmlContent ?? '';
    html = injectCss(html, epubBook.Content?.Css ?? {});
    html = resolveImages(html, epubBook.Content?.Images ?? {});
    // 去除 <a> 标签：flutter_widget_from_html 不支持 <style> 注入，
    // 会对 <a> 标签默认渲染下划线+彩色文字。保留内部文字，丢弃链接包裹。
    html = html.replaceAll(RegExp(r'<a\b[^>]*>', caseSensitive: false), '');
    html = html.replaceAll('</a>', '');
    return html;
  }

  /// 从 EPUB 元数据提取书名
  static String? extractTitle(EpubBook epubBook) {
    final title = epubBook.Title;
    if (title != null && title.isNotEmpty) return title;
    return null;
  }

  /// 从 EPUB 元数据提取作者
  static String? extractAuthor(EpubBook epubBook) {
    final author = epubBook.Author;
    if (author != null && author.isNotEmpty) return author;
    return null;
  }

  /// 提取封面并保存为 PNG 到应用文档目录，返回文件路径
  static Future<String?> extractAndSaveCover(EpubBook epubBook) async {
    final coverImage = epubBook.CoverImage;
    if (coverImage == null) return null;

    try {
      final pngBytes = img.encodePng(coverImage);
      final dir = await getApplicationDocumentsDirectory();
      final coverDir = Directory('${dir.path}/covers');
      if (!await coverDir.exists()) {
        await coverDir.create(recursive: true);
      }
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final coverPath = '${coverDir.path}/cover_$timestamp.png';
      await File(coverPath).writeAsBytes(pngBytes);
      return coverPath;
    } catch (_) {
      return null;
    }
  }
}
