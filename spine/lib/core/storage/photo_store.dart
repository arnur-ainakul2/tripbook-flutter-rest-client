import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Copies the picked image out of the picker's cache and into Documents.
///
/// `image_picker` hands back a path inside the app's cache directory, which
/// the OS may clear at any time. A profile photo is user data, so it is
/// copied somewhere durable and only that path is stored in preferences.
class PhotoStore {
  PhotoStore({Future<Directory> Function()? documents})
    : _documents = documents ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _documents;

  /// Returns the durable path; throws [FileSystemException] if the copy fails.
  Future<String> persist(String sourcePath) async {
    final source = File(sourcePath);
    final dot = source.path.lastIndexOf('.');
    final extension = dot < 0 ? 'jpg' : source.path.substring(dot + 1);
    final directory = await _documents();
    final target = File('${directory.path}/profile_photo.$extension');
    await source.copy(target.path);
    return target.path;
  }
}
