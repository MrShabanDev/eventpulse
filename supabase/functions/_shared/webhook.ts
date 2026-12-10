/** Server-only dependencies, injectable for offline unit tests. */
export interface Env { get(name: string): string | undefined }
export interface Dependencies { env: Env; fetch: typeof fetch }
export type Channel = 'push' | 'email';

export class DeliveryError extends Error {
  constructor(message: string, public status = 502, public providerStatus?: number) { super(message); }
}

export function json(status: number, data: Record<string, unknown>): Response {
  return new Response(JSON.stringify(data), { status, headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' } });
}

/** Compare digests in constant work without logging or returning the secret. */
async function equalSecret(a: string, b: string): Promise<boolean> {
  const enc = new TextEncoder();
  const left = new Uint8Array(await crypto.subtle.digest('SHA-256', enc.encode(a)));
  const right = new Uint8Array(await crypto.subtle.digest('SHA-256', enc.encode(b)));
  let diff = 0;
  for (let i = 0; i < left.length; i++) diff |= left[i] ^ right[i];
  return diff === 0;
}

export async function authorize(req: Request, env: Env): Promise<Response | null> {
  if (req.method !== 'POST') return json(405, { ok: false, error: 'method_not_allowed' });
  const secret = env.get('EVENTPULSE_WEBHOOK_SECRET');
  if (!secret || secret.length < 32) return json(503, { ok: false, error: 'webhook_not_configured' });
  const supplied = req.headers.get('x-eventpulse-webhook-secret') ?? '';
  if (!await equalSecret(supplied, secret)) return json(401, { ok: false, error: 'unauthorized' });
  return null;
}

export async function sourceId(req: Request): Promise<string> {
  let body: { record?: { id?: unknown }; id?: unknown };
  try { body = await req.json(); } catch { throw new DeliveryError('invalid_json', 400); }
  const id = body?.record?.id ?? body?.id;
  if (typeof id !== 'string' || !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(id)) {
    throw new DeliveryError('invalid_source_id', 400);
  }
  return id;
}

function supabase(deps: Dependencies): { url: string; key: string } {
  const url = deps.env.get('SUPABASE_URL');
  const key = deps.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !key) throw new DeliveryError('backend_not_configured', 503);
  return { url, key };
}

export async function selectRows(deps: Dependencies, table: string, query: Record<string, string>): Promise<Record<string, unknown>[]> {
  const { url, key } = supabase(deps);
  const endpoint = new URL(`/rest/v1/${table}`, url);
  for (const [name, value] of Object.entries(query)) endpoint.searchParams.set(name, value);
  const response = await deps.fetch(endpoint, {
    headers: { apikey: key, Authorization: `Bearer ${key}` },
    signal: AbortSignal.timeout(15_000),
  });
  if (!response.ok) throw new DeliveryError('backend_request_failed', 502, response.status);
  const rows = await response.json();
  if (!Array.isArray(rows)) throw new DeliveryError('invalid_backend_response', 502);
  return rows;
}

async function deliveryRpc(deps: Dependencies, name: string, params: Record<string, unknown>): Promise<unknown> {
  const { url, key } = supabase(deps);
  const response = await deps.fetch(new URL(`/rest/v1/rpc/${name}`, url), {
    method: 'POST',
    headers: { apikey: key, Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' },
    body: JSON.stringify(params),
    signal: AbortSignal.timeout(15_000),
  });
  if (!response.ok) throw new DeliveryError('backend_request_failed', 502, response.status);
  try { return await response.json(); } catch { throw new DeliveryError('invalid_backend_response', 502); }
}

/** A server-only database claim serializes simultaneous webhooks for one source. */
export async function claimDelivery(
  deps: Dependencies, channel: Channel, id: string,
): Promise<{ state: 'claimed' | 'busy' | 'sent'; claimId: string }> {
  const claimId = crypto.randomUUID();
  const state = await deliveryRpc(deps, 'claim_delivery', {
    p_channel: channel, p_source_id: id, p_claim_id: claimId,
  });
  if (state !== 'claimed' && state !== 'busy' && state !== 'sent') {
    throw new DeliveryError('invalid_backend_response', 502);
  }
  return { state, claimId };
}

/** Record only operational metadata; never store recipient/token/provider body. */
export async function finishDelivery(
  deps: Dependencies, channel: Channel, id: string, claimId: string,
  outcome: 'sent' | 'skipped' | 'failed', reason?: string, providerStatus?: number,
): Promise<boolean> {
  try {
    return await deliveryRpc(deps, 'finish_delivery', {
      p_channel: channel, p_source_id: id, p_claim_id: claimId,
      p_outcome: outcome, p_reason: reason ?? null, p_provider_status: providerStatus ?? null,
    }) === true;
  } catch { return false; }
}

export function object(value: unknown): Record<string, unknown> | null {
  const item = Array.isArray(value) ? value[0] : value;
  return item && typeof item === 'object' ? item as Record<string, unknown> : null;
}
