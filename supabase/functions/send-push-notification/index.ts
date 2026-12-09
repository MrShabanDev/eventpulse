// Internal-only notification webhook; FCM credentials remain server-side.
import { handlePush } from './handler.ts';
Deno.serve((request) => handlePush(request, { env: Deno.env, fetch }));
