import { authorize, claimDelivery, DeliveryError, finishDelivery, json, object, selectRows, sourceId, type Dependencies } from '../_shared/webhook.ts';

/** Internal registration INSERT webhook. Never accepts an arbitrary email address. */
export async function handleRegistrationEmail(req: Request, deps: Dependencies): Promise<Response> {
  const denied = await authorize(req, deps.env);
  if (denied) return denied;
  let id: string | undefined;
  let claimId: string | undefined;
  try {
    id = await sourceId(req);
    const claim = await claimDelivery(deps, 'email', id);
    if (claim.state === 'sent') return json(200, { ok: true, alreadySent: true });
    if (claim.state === 'busy') return json(202, { ok: true, inProgress: true });
    claimId = claim.claimId;
    const rows = await selectRows(deps, 'registrations', {
      id: `eq.${id}`,
      select: 'id,status,profiles!registrations_attendee_id_fkey(email,email_enabled,account_status),events(title,event_date)',
      limit: '1',
    });
    const registration = rows[0];
    const profile = object(registration?.profiles);
    const event = object(registration?.events);
    if (!registration || registration.status !== 'confirmed' || !profile || !event) {
      throw new DeliveryError('registration_not_found', 404);
    }
    if (profile.email_enabled !== true || profile.account_status !== 'active') {
      const recorded = await finishDelivery(deps, 'email', id, claimId, 'skipped', 'preference_disabled');
      return json(200, { ok: false, skipped: 'preference_disabled', recorded });
    }
    const apiKey = deps.env.get('EMAIL_API_KEY');
    const from = deps.env.get('EMAIL_FROM');
    if (!apiKey || !from) throw new DeliveryError('email_not_configured', 503);
    if (typeof profile.email !== 'string' || typeof event.title !== 'string') throw new DeliveryError('invalid_registration', 502);
    const response = await deps.fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: { Authorization: `Bearer ${apiKey}`, 'Content-Type': 'application/json', 'Idempotency-Key': `eventpulse-registration-${id}` },
      signal: AbortSignal.timeout(15_000),
      body: JSON.stringify({
        from, to: [profile.email], subject: `Registration confirmed: ${event.title}`,
        text: `You are registered for "${event.title}" on ${event.event_date ?? 'your event date'}. Open EventPulse to view your QR ticket.`,
      }),
    });
    if (!response.ok) throw new DeliveryError('email_provider_failed', 502, response.status);
    const recorded = await finishDelivery(deps, 'email', id, claimId, 'sent', undefined, response.status);
    return json(200, { ok: true, recorded });
  } catch (error) {
    const failure = error instanceof DeliveryError ? error : new DeliveryError('delivery_failed');
    const recorded = id && claimId
      ? await finishDelivery(deps, 'email', id, claimId, 'failed', failure.message, failure.providerStatus) : false;
    return json(failure.status, { ok: false, error: failure.message, recorded });
  }
}
