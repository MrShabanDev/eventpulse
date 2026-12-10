import { handleRegistrationEmail } from './send-registration-email/handler.ts';
import { handlePush } from './send-push-notification/handler.ts';
import type { Dependencies } from './_shared/webhook.ts';

const id = '12345678-1234-4234-8234-123456789abc';
const secret = 'a-long-internal-webhook-secret-32-characters';
function assert(value: unknown, message: string): asserts value { if (!value) throw new Error(message); }
function request(header = secret): Request {
  return new Request('https://test.invalid/webhook', { method: 'POST', headers: { 'x-eventpulse-webhook-secret': header }, body: JSON.stringify({ record: { id } }) });
}
function env(values: Record<string, string> = {}): Dependencies['env'] {
  const settings = { EVENTPULSE_WEBHOOK_SECRET: secret, SUPABASE_URL: 'https://db.example.test', SUPABASE_SERVICE_ROLE_KEY: 'server-only-key', ...values };
  return { get: (key) => (settings as Record<string, string>)[key] };
}
function jsonResponse(value: unknown, status = 200): Response {
  return new Response(JSON.stringify(value), { status, headers: { 'content-type': 'application/json' } });
}
function claimEndpoint(url: URL, init: RequestInit | undefined, attempts: Record<string, unknown>[]): Response | null {
  if (url.pathname.endsWith('/rpc/claim_delivery')) return jsonResponse('claimed');
  if (url.pathname.endsWith('/rpc/finish_delivery')) {
    const result = JSON.parse(init?.body as string);
    attempts.push({ outcome: result.p_outcome, provider_status: result.p_provider_status, reason: result.p_reason });
    return jsonResponse(true);
  }
  return null;
}

Deno.test('unauthorized and unconfigured webhooks never contact providers', async () => {
  let calls = 0;
  const fetchMock = (() => { calls++; throw new Error('unexpected fetch'); }) as typeof fetch;
  const unauthorized = await handleRegistrationEmail(request('incorrect'), { env: env(), fetch: fetchMock });
  assert(unauthorized.status === 401 && calls === 0, 'secret was not enforced');
  const disabled = await handlePush(request(), { env: env({ EVENTPULSE_WEBHOOK_SECRET: '' }), fetch: fetchMock });
  assert(disabled.status === 503 && calls === 0, 'missing secret was not rejected');
});

Deno.test('email checks provider result, records failure, and never accepts arbitrary recipients', async () => {
  const attempts: Record<string, unknown>[] = [];
  const mock = (async (input: string | URL | Request, init?: RequestInit) => {
    const url = new URL(typeof input === 'string' ? input : input instanceof Request ? input.url : input.href);
    const claim = claimEndpoint(url, init, attempts); if (claim) return claim;
    if (url.pathname.endsWith('/registrations')) return jsonResponse([{
      id, status: 'confirmed', profiles: { email: 'attendee@example.test', email_enabled: true, account_status: 'active' }, events: { title: 'Workshop', event_date: '2030-01-01' },
    }]);
    if (url.hostname === 'api.resend.com') {
      const payload = JSON.parse(init?.body as string);
      assert(payload.to[0] === 'attendee@example.test', 'did not use the database recipient');
      assert(!payload.text.includes('EP-'), 'email leaked a ticket code');
      assert(new Headers(init?.headers).get('Idempotency-Key') === `eventpulse-registration-${id}`, 'missing provider idempotency key');
      return jsonResponse({ message: 'unavailable' }, 503);
    }
    throw new Error(`unexpected endpoint ${url.pathname}`);
  }) as typeof fetch;
  const response = await handleRegistrationEmail(request(), { env: env({ EMAIL_API_KEY: 'test-key', EMAIL_FROM: 'Events <events@example.test>' }), fetch: mock });
  const result = await response.json();
  assert(response.status === 502 && result.ok === false, 'failed provider falsely reported success');
  assert(attempts[0]?.outcome === 'failed' && attempts[0]?.provider_status === 503, 'failure was not recorded');
});

Deno.test('email success is reported only after provider acceptance', async () => {
  const attempts: Record<string, unknown>[] = [];
  const mock = (async (input: string | URL | Request, init?: RequestInit) => {
    const url = new URL(typeof input === 'string' ? input : input instanceof Request ? input.url : input.href);
    const claim = claimEndpoint(url, init, attempts); if (claim) return claim;
    if (url.pathname.endsWith('/registrations')) return jsonResponse([{ id, status: 'confirmed', profiles: { email: 'person@example.test', email_enabled: true, account_status: 'active' }, events: { title: 'Workshop', event_date: '2030-01-01' } }]);
    if (url.hostname === 'api.resend.com') return jsonResponse({ id: 'provider-message' });
    throw new Error('unexpected endpoint');
  }) as typeof fetch;
  const response = await handleRegistrationEmail(request(), { env: env({ EMAIL_API_KEY: 'key', EMAIL_FROM: 'events@example.test' }), fetch: mock });
  const result = await response.json();
  assert(response.status === 200 && result.ok && result.recorded, 'accepted email was not reported accurately');
  assert(attempts[0]?.outcome === 'sent', 'success was not recorded');
});

Deno.test('push without a device is explicitly skipped', async () => {
  const attempts: Record<string, unknown>[] = [];
  const mock = (async (input: string | URL | Request, init?: RequestInit) => {
    const url = new URL(typeof input === 'string' ? input : input instanceof Request ? input.url : input.href);
    const claim = claimEndpoint(url, init, attempts); if (claim) return claim;
    if (url.pathname.endsWith('/notifications')) return jsonResponse([{ id, user_id: id, title: 'Hello', body: 'World' }]);
    if (url.pathname.endsWith('/profiles')) return jsonResponse([{ fcm_token: null, push_enabled: true, account_status: 'active' }]);
    throw new Error('unexpected endpoint');
  }) as typeof fetch;
  const response = await handlePush(request(), { env: env(), fetch: mock });
  const result = await response.json();
  assert(result.ok === false && result.skipped === 'no_active_push_target', 'missing device looked delivered');
  assert(attempts[0]?.outcome === 'skipped', 'skipped push was not recorded');
});

Deno.test('FCM sends OAuth-signed requests and checks provider response', async () => {
  const keys = await crypto.subtle.generateKey({ name: 'RSASSA-PKCS1-v1_5', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: 'SHA-256' }, true, ['sign', 'verify']);
  const bytes = new Uint8Array(await crypto.subtle.exportKey('pkcs8', keys.privateKey));
  let binary = ''; for (const byte of bytes) binary += String.fromCharCode(byte);
  const account = JSON.stringify({ project_id: 'test-project', client_email: 'svc@example.test', private_key: `-----BEGIN PRIVATE KEY-----\n${btoa(binary)}\n-----END PRIVATE KEY-----` });
  const attempts: Record<string, unknown>[] = [];
  let oauthCalled = false;
  const mock = (async (input: string | URL | Request, init?: RequestInit) => {
    const url = new URL(typeof input === 'string' ? input : input instanceof Request ? input.url : input.href);
    const claim = claimEndpoint(url, init, attempts); if (claim) return claim;
    if (url.pathname.endsWith('/notifications')) {
      assert(url.searchParams.get('select') === 'id,user_id', 'push looked up unnecessary event details');
      return jsonResponse([{ id, user_id: id, title: 'Private event', body: 'Private message' }]);
    }
    if (url.pathname.endsWith('/profiles')) return jsonResponse([{ fcm_token: 'device-token', push_enabled: true, account_status: 'active' }]);
    if (url.hostname === 'oauth2.googleapis.com') { oauthCalled = true; return jsonResponse({ access_token: 'oauth-token' }); }
    if (url.hostname === 'fcm.googleapis.com') {
      assert(new Headers(init?.headers).get('Authorization') === 'Bearer oauth-token', 'FCM token missing');
      const message = JSON.parse(init?.body as string).message;
      assert(message.token === 'device-token', 'wrong device');
      assert(message.notification.title === 'EventPulse' &&
        message.notification.body === 'You have a new notification. Open EventPulse to view it.',
        'push must not expose event details on a shared device');
      assert(message.data.notification_id === id, 'push must reference the in-app notification');
      return jsonResponse({ error: 'unavailable' }, 500);
    }
    throw new Error(`unexpected endpoint ${url.pathname}`);
  }) as typeof fetch;
  const response = await handlePush(request(), { env: env({ FCM_SERVICE_ACCOUNT_JSON: account }), fetch: mock });
  const result = await response.json();
  assert(oauthCalled && response.status === 502 && result.ok === false, 'failed FCM send looked successful');
  assert(attempts[0]?.outcome === 'failed' && attempts[0]?.provider_status === 500, 'FCM failure was not recorded');
});

Deno.test('overlapping push webhooks share a claim and only one calls FCM', async () => {
  const keys = await crypto.subtle.generateKey({ name: 'RSASSA-PKCS1-v1_5', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: 'SHA-256' }, true, ['sign', 'verify']);
  const bytes = new Uint8Array(await crypto.subtle.exportKey('pkcs8', keys.privateKey));
  let binary = ''; for (const byte of bytes) binary += String.fromCharCode(byte);
  const account = JSON.stringify({ project_id: 'test-project', client_email: 'svc@example.test', private_key: `-----BEGIN PRIVATE KEY-----\n${btoa(binary)}\n-----END PRIVATE KEY-----` });
  let state: 'available' | 'busy' | 'sent' = 'available';
  let owner: string | undefined;
  let sends = 0;
  let providerStarted!: () => void;
  let allowProvider!: () => void;
  const started = new Promise<void>((resolve) => providerStarted = resolve);
  const proceed = new Promise<void>((resolve) => allowProvider = resolve);
  const mock = (async (input: string | URL | Request, init?: RequestInit) => {
    const url = new URL(typeof input === 'string' ? input : input instanceof Request ? input.url : input.href);
    if (url.pathname.endsWith('/rpc/claim_delivery')) {
      if (state !== 'available') return jsonResponse(state);
      owner = JSON.parse(init?.body as string).p_claim_id;
      state = 'busy';
      return jsonResponse('claimed');
    }
    if (url.pathname.endsWith('/rpc/finish_delivery')) {
      const result = JSON.parse(init?.body as string);
      assert(result.p_claim_id === owner && result.p_outcome === 'sent', 'wrong claim finished');
      state = 'sent';
      return jsonResponse(true);
    }
    if (url.pathname.endsWith('/notifications')) return jsonResponse([{ id, user_id: id }]);
    if (url.pathname.endsWith('/profiles')) return jsonResponse([{ fcm_token: 'device-token', push_enabled: true, account_status: 'active' }]);
    if (url.hostname === 'oauth2.googleapis.com') return jsonResponse({ access_token: 'oauth-token' });
    if (url.hostname === 'fcm.googleapis.com') {
      sends++;
      providerStarted();
      await proceed;
      return jsonResponse({ name: 'accepted' });
    }
    throw new Error(`unexpected endpoint ${url.pathname}`);
  }) as typeof fetch;
  const deps = { env: env({ FCM_SERVICE_ACCOUNT_JSON: account }), fetch: mock };
  const first = handlePush(request(), deps);
  await started;
  const overlapping = await handlePush(request(), deps);
  assert(overlapping.status === 202 && (await overlapping.json()).inProgress, 'overlapping webhook was not held');
  assert(sends === 1, 'overlapping webhook called FCM');
  allowProvider();
  const accepted = await first;
  assert(accepted.status === 200 && (await accepted.json()).recorded, 'first delivery was not recorded');
  const retry = await handlePush(request(), deps);
  assert(retry.status === 200 && (await retry.json()).alreadySent, 'completed delivery was sent twice');
  assert(sends === 1, 'completed retry called FCM');
});

Deno.test('a failed claim never contacts the push provider', async () => {
  let providerCalls = 0;
  const mock = (async (input: string | URL | Request) => {
    const url = new URL(typeof input === 'string' ? input : input instanceof Request ? input.url : input.href);
    if (url.pathname.endsWith('/rpc/claim_delivery')) return jsonResponse({ error: 'unavailable' }, 503);
    providerCalls++;
    throw new Error('unexpected request after a failed claim');
  }) as typeof fetch;
  const response = await handlePush(request(), { env: env(), fetch: mock });
  const result = await response.json();
  assert(response.status === 502 && result.ok === false && result.recorded === false, 'failed claim looked successful');
  assert(providerCalls === 0, 'provider contacted without a claim');
});

Deno.test('email fails closed if account status or preference is missing', async () => {
  const attempts: Record<string, unknown>[] = [];
  let providerCalls = 0;
  const mock = (async (input: string | URL | Request, init?: RequestInit) => {
    const url = new URL(typeof input === 'string' ? input : input instanceof Request ? input.url : input.href);
    const claim = claimEndpoint(url, init, attempts); if (claim) return claim;
    if (url.pathname.endsWith('/registrations')) return jsonResponse([{
      id, status: 'confirmed', profiles: { email: 'person@example.test', email_enabled: true }, events: { title: 'Workshop' },
    }]);
    providerCalls++;
    throw new Error('provider must not be called');
  }) as typeof fetch;
  const response = await handleRegistrationEmail(request(), { env: env(), fetch: mock });
  const result = await response.json();
  assert(result.skipped === 'preference_disabled' && attempts[0]?.outcome === 'skipped', 'unknown status did not fail closed');
  assert(providerCalls === 0, 'unknown account status reached the provider');
});

Deno.test('accepted email reports an unrecorded attempt without claiming it was saved', async () => {
  const mock = (async (input: string | URL | Request) => {
    const url = new URL(typeof input === 'string' ? input : input instanceof Request ? input.url : input.href);
    if (url.pathname.endsWith('/rpc/claim_delivery')) return jsonResponse('claimed');
    if (url.pathname.endsWith('/rpc/finish_delivery')) return jsonResponse({ error: 'unavailable' }, 503);
    if (url.pathname.endsWith('/registrations')) return jsonResponse([{
      id, status: 'confirmed', profiles: { email: 'person@example.test', email_enabled: true, account_status: 'active' }, events: { title: 'Workshop' },
    }]);
    if (url.hostname === 'api.resend.com') return jsonResponse({ id: 'provider-accepted' });
    throw new Error('unexpected endpoint');
  }) as typeof fetch;
  const response = await handleRegistrationEmail(request(), { env: env({ EMAIL_API_KEY: 'key', EMAIL_FROM: 'events@example.test' }), fetch: mock });
  const result = await response.json();
  assert(response.status === 200 && result.ok === true && result.recorded === false, 'unrecorded provider acceptance was hidden');
});
