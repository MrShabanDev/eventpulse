import { authorize, claimDelivery, DeliveryError, finishDelivery, json, selectRows, sourceId, type Dependencies } from '../_shared/webhook.ts';

function base64Url(bytes: Uint8Array): string {
  let binary = '';
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replaceAll('+', '-').replaceAll('/', '_').replace(/=+$/, '');
}

async function accessToken(deps: Dependencies, account: Record<string, unknown>): Promise<string> {
  if (typeof account.client_email !== 'string' || typeof account.private_key !== 'string') {
    throw new DeliveryError('fcm_not_configured', 503);
  }
  const pem = account.private_key.replace(/-----BEGIN PRIVATE KEY-----|-----END PRIVATE KEY-----|\s/g, '');
  let keyBytes: Uint8Array;
  try { keyBytes = Uint8Array.from(atob(pem), (char) => char.charCodeAt(0)); }
  catch { throw new DeliveryError('invalid_fcm_key', 503); }
  const key = await crypto.subtle.importKey('pkcs8', keyBytes.buffer as ArrayBuffer, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['sign']);
  const enc = new TextEncoder();
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(enc.encode(JSON.stringify({ alg: 'RS256', typ: 'JWT' })));
  const payload = base64Url(enc.encode(JSON.stringify({
    iss: account.client_email, scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token', iat: now, exp: now + 3600,
  })));
  const data = `${header}.${payload}`;
  const signature = new Uint8Array(await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, enc.encode(data)));
  const response = await deps.fetch('https://oauth2.googleapis.com/token', {
    method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    signal: AbortSignal.timeout(15_000),
    body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion: `${data}.${base64Url(signature)}` }),
  });
  if (!response.ok) throw new DeliveryError('fcm_oauth_failed', 502, response.status);
  const token = (await response.json()).access_token;
  if (typeof token !== 'string' || !token) throw new DeliveryError('invalid_fcm_oauth_response', 502);
  return token;
}

/** Internal notification INSERT webhook; payload is fetched from the database. */
export async function handlePush(req: Request, deps: Dependencies): Promise<Response> {
  const denied = await authorize(req, deps.env);
  if (denied) return denied;
  let id: string | undefined;
  let claimId: string | undefined;
  try {
    id = await sourceId(req);
    const claim = await claimDelivery(deps, 'push', id);
    if (claim.state === 'sent') return json(200, { ok: true, alreadySent: true });
    if (claim.state === 'busy') return json(202, { ok: true, inProgress: true });
    claimId = claim.claimId;
    const notifications = await selectRows(deps, 'notifications', {
      id: `eq.${id}`, select: 'id,user_id', limit: '1',
    });
    const notification = notifications[0];
    if (!notification || typeof notification.user_id !== 'string') throw new DeliveryError('notification_not_found', 404);
    const profiles = await selectRows(deps, 'profiles', {
      id: `eq.${notification.user_id}`, select: 'fcm_token,push_enabled,account_status', limit: '1',
    });
    const profile = profiles[0];
    if (!profile || profile.account_status !== 'active' || profile.push_enabled !== true ||
        typeof profile.fcm_token !== 'string' || !profile.fcm_token) {
      const recorded = await finishDelivery(deps, 'push', id, claimId, 'skipped', 'no_active_push_target');
      return json(200, { ok: false, skipped: 'no_active_push_target', recorded });
    }
    const raw = deps.env.get('FCM_SERVICE_ACCOUNT_JSON');
    if (!raw) throw new DeliveryError('fcm_not_configured', 503);
    let account: Record<string, unknown>;
    try { account = JSON.parse(raw); } catch { throw new DeliveryError('fcm_not_configured', 503); }
    if (typeof account.project_id !== 'string' || !/^[a-z0-9-]+$/.test(account.project_id)) {
      throw new DeliveryError('fcm_not_configured', 503);
    }
    const token = await accessToken(deps, account);
    const response = await deps.fetch(`https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`, {
      method: 'POST', headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
      signal: AbortSignal.timeout(15_000),
      // A device can receive a queued push after sign-out or an offline token
      // cleanup failure. Keep lock-screen content generic; the authenticated
      // in-app notification is the authoritative source of event details.
      body: JSON.stringify({ message: {
        token: profile.fcm_token,
        notification: { title: 'EventPulse', body: 'You have a new notification. Open EventPulse to view it.' },
        data: { notification_id: id },
      } }),
    });
    if (!response.ok) throw new DeliveryError('fcm_send_failed', 502, response.status);
    const recorded = await finishDelivery(deps, 'push', id, claimId, 'sent', undefined, response.status);
    return json(200, { ok: true, recorded });
  } catch (error) {
    const failure = error instanceof DeliveryError ? error : new DeliveryError('delivery_failed');
    const recorded = id && claimId
      ? await finishDelivery(deps, 'push', id, claimId, 'failed', failure.message, failure.providerStatus) : false;
    return json(failure.status, { ok: false, error: failure.message, recorded });
  }
}
