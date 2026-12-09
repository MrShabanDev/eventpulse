// Internal-only registration webhook. See README for required secrets and
// webhook authentication. Never expose the service-role key in the client.
import { handleRegistrationEmail } from './handler.ts';
Deno.serve((request) => handleRegistrationEmail(request, { env: Deno.env, fetch }));
