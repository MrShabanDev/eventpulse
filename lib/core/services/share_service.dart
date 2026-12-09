import 'package:share_plus/share_plus.dart';

import '../../models/app_event.dart';
import '../utils/formatters.dart';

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

  /// Shares a downloaded poster image file.
  Future<void> sharePosterFile(String filePath, String title) async {
    await Share.shareXFiles([XFile(filePath)], text: title, subject: title);
  }
}
