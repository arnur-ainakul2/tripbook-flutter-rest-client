import 'package:flutter/material.dart';

/// A cover image with the placeholder Open Library regularly needs.
///
/// Some works have no `cover_i` and some cover ids answer 404; both end on the
/// same icon so the layout never jumps.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.coverId,
    required this.title,
    this.width = 56,
    this.height = 84,
  });

  final int? coverId;
  final String title;
  final double width;
  final double height;

  String? get _url {
    final id = coverId;
    if (id == null || id <= 0) return null;
    return 'https://covers.openlibrary.org/b/id/$id-M.jpg';
  }

  @override
  Widget build(BuildContext context) {
    final url = _url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: width,
        height: height,
        child: url == null
            ? _placeholder(context)
            : Image.network(
                url,
                fit: BoxFit.cover,
                semanticLabel: '$title cover',
                errorBuilder: (context, error, stackTrace) =>
                    _placeholder(context),
              ),
      ),
    );
  }

  Widget _placeholder(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: Icon(
      Icons.menu_book,
      color: Theme.of(context).colorScheme.onSecondaryContainer,
      size: height * 0.36,
    ),
  );
}
