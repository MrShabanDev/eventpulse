import 'package:eventpulse/core/services/poster_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses relative private storage paths and migrates legacy poster URLs', () {
    const path = '10000000-0000-0000-0000-000000000001/poster.jpg';
    expect(PosterService.objectPath(path), path);
    expect(PosterService.objectPath('https://project.supabase.co/storage/v1/object/public/posters/$path'), path);
    expect(PosterService.objectPath('https://example.com/external.jpg'), isNull);
    expect(PosterService.objectPath(null), isNull);
  });
}
