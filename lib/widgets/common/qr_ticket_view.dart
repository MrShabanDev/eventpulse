import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../models/ticket.dart';
import '../ep/ep_card.dart';
import '../ep/ep_chip.dart';

/// Real ticket. The QR payload is only the opaque server-issued ticket code.
class QrTicketView extends StatelessWidget {
  const QrTicketView({super.key, required this.ticket, this.attendeeName});
  final Ticket ticket;
  final String? attendeeName;

  @override
  Widget build(BuildContext context) {
    final badge = switch (ticket.status) {
      TicketStatus.valid => EPPill.approved('Valid · Not checked in'),
      TicketStatus.used => EPPill.neutral(
        'Already checked in',
        icon: Icons.check_rounded,
      ),
      TicketStatus.invalidated => EPPill.rejected('Ticket not valid'),
    };
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusXxl),
        border: Border.all(color: AppColors.aquaMint, width: 1.5),
        boxShadow: AppColors.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimensions.radiusXxl - 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(AppDimensions.xl),
              decoration: const BoxDecoration(
                gradient: AppColors.featuredGradient,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  badge,
                  const SizedBox(height: 16),
                  Text(
                    ticket.eventTitle ?? 'Event',
                    style: AppTextStyles.h1.copyWith(color: AppColors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    [
                      Formatters.date(ticket.eventDate),
                      if (ticket.eventStartTime != null)
                        Formatters.time(ticket.eventStartTime),
                    ].join(' · '),
                    style: AppTextStyles.onBrandSmall,
                  ),
                  if (ticket.eventVenue != null &&
                      ticket.eventVenue!.isNotEmpty)
                    Text(ticket.eventVenue!, style: AppTextStyles.onBrandSmall),
                  if (ticket.eventStartTime != null) ...[
                    const SizedBox(height: 12),
                    EPPill(
                      label: Formatters.countdown(ticket.eventStartTime!),
                      icon: Icons.schedule_rounded,
                      background: AppColors.glassDark,
                      foreground: AppColors.paleMint,
                      outlined: true,
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppDimensions.xl),
              child: Column(
                children: [
                  if (ticket.ticketCode.isNotEmpty)
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final qrSize = math.min(220.0, constraints.maxWidth);
                        return Semantics(
                          label:
                              'Ticket QR code. Ticket code ${ticket.ticketCode}',
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              border: Border.all(color: AppColors.border),
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusLg,
                              ),
                            ),
                            child: ExcludeSemantics(
                              child: QrImageView(
                                data: ticket.ticketCode,
                                version: QrVersions.auto,
                                size: math.max(0.0, qrSize - 16),
                                backgroundColor: AppColors.white,
                              ),
                            ),
                          ),
                        );
                      },
                    )
                  else
                    Text(
                      'Ticket code unavailable. Please refresh.',
                      style: AppTextStyles.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 12),
                  Text(
                    ticket.status == TicketStatus.valid
                        ? 'Show this code at the entrance.'
                        : ticket.status == TicketStatus.used
                        ? 'This ticket has already been checked in.'
                        : 'This ticket is no longer valid for entry.',
                    style: AppTextStyles.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked =
                          constraints.maxWidth < 280 ||
                          MediaQuery.textScalerOf(context).scale(1) > 1.4;
                      final details = [
                        _TicketDetail(
                          label: 'Attendee',
                          value: ticket.attendeeName ?? attendeeName ?? '—',
                        ),
                        _TicketDetail(
                          label: 'Ticket ID',
                          value: ticket.ticketCode.isEmpty
                              ? '—'
                              : ticket.ticketCode,
                        ),
                      ];
                      if (stacked) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            details.first,
                            const SizedBox(height: 8),
                            details.last,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: details.first),
                          const SizedBox(width: 8),
                          Expanded(child: details.last),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketDetail extends StatelessWidget {
  const _TicketDetail({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => EPCard(
    color: AppColors.accentSoft,
    elevated: false,
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 4),
        Text(value, style: AppTextStyles.label),
      ],
    ),
  );
}
