import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

import '../../models/app_event.dart';
import '../utils/formatters.dart';
import 'poster_service.dart';

/// Poster + link sharing (FR-SHR-01/02).
class ShareService {
  /// Shares the public event link with a short message.
  Future<void> shareEventLink(AppEvent event, String? link) async {
    final details =
        '${event.title}\n${Formatters.date(event.date)} · ${Formatters.time(event.startTime)}\n${event.venue}';
    await Share.share(
      link == null ? details : '$details\n$link',
      subject: event.title,
    );
  }

  /// Downloads an approved event's private poster, then opens the native share sheet.
  Future<void> sharePoster(AppEvent event) async {
    if (!event.isApproved) throw StateError('Only approved event posters can be shared.');
    final path = PosterService.objectPath(event.posterUrl);
    if (path == null) throw StateError('This event has no downloadable poster.');
    final data = await PosterService().download(path);
    final extension = path.split('.').last.toLowerCase();
    final mime = extension == 'png' ? 'image/png' : extension == 'webp' ? 'image/webp' : 'image/jpeg';
    await Share.shareXFiles([
      XFile.fromData(Uint8List.fromList(data), mimeType: mime, name: 'event-poster.$extension'),
    ], text: event.title, subject: event.title);
  }

  /// Shares a downloaded poster image file.
  Future<void> sharePosterFile(String filePath, String title) async {
    await Share.shareXFiles([XFile(filePath)], text: title, subject: title);
  }
}
