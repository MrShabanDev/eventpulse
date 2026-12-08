import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/ticket.dart';

/// Ticket card with QR code (FR-TKT-03).
/// The QR encodes ONLY the opaque ticket code — no personal data.
class QrTicketView extends StatelessWidget {
  const QrTicketView({super.key, required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final used = ticket.isUsed;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppDimensions.xl),
            decoration: const BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppDimensions.radiusXl),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.confirmation_number_rounded, color: Colors.white),
                    SizedBox(width: AppDimensions.sm),
                    Text('EventPulse Ticket', style: AppTextStyles.onBrand),
                  ],
                ),
                const SizedBox(height: AppDimensions.md),
                Text(
                  ticket.eventTitle ?? 'Event',
                  style: AppTextStyles.displayMedium.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  Formatters.date(ticket.eventDate),
                  style: AppTextStyles.onBrandSmall,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppDimensions.xl),
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    QrImageView(
                      data: ticket.ticketCode,
                      version: QrVersions.auto,
                      size: 200,
                      backgroundColor: Colors.white,
                    ),
                    if (used)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.lg,
                          vertical: AppDimensions.sm,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusMd,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle_rounded, color: Colors.white),
                            SizedBox(width: AppDimensions.sm),
                            Text(
                              'Checked In',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppDimensions.md),
                Text(
                  'Ticket Code',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 2),
                Text(
                  ticket.ticketCode,
                  style: AppTextStyles.title.copyWith(
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
                Text(
                  'Show this QR code at the entrance. '
                  'It is valid only for this event.',
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
