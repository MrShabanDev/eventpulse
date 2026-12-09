import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';

/// Resolves private Storage objects without putting a permanent public URL in
/// the database. Signed URLs expire; access is checked by Storage RLS.
class PosterService {
  static String? objectPath(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri != null && uri.hasScheme) {
      const marker = '/storage/v1/object/public/posters/';
      final index = uri.path.indexOf(marker);
      if (index < 0) return null;
      return Uri.decodeComponent(uri.path.substring(index + marker.length));
    }
    return value;
  }

  Future<String> signedUrl(String path) => Supabase.instance.client.storage
      .from(AppConfig.posterBucket)
      .createSignedUrl(path, 600);

  Future<List<int>> download(String path) => Supabase.instance.client.storage
      .from(AppConfig.posterBucket)
      .download(path);
}
