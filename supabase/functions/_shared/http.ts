import { createClient } from "npm:@supabase/supabase-js@2.120.0";
import { timingSafeEqual } from "node:crypto";

export class HttpError extends Error {
  constructor(public status: number, public code: string) {
    super(code);
  }
}

export function env(name: string): string {
  const value = Deno.env.get(name);
  if (!value) throw new HttpError(503, "service_not_configured");
  return value;
}

function allowedOrigin(req: Request): string | null {
  const origin = req.headers.get("origin");
  const origins = Deno.env.get("SC_WEB_ORIGINS")?.split(",").map((item) => item.trim()) ?? [];
  return origin && origins.includes(origin) ? origin : null;
}

function cors(req: Request): Record<string, string> {
  const origin = allowedOrigin(req);
  return origin
    ? {
      "access-control-allow-origin": origin,
      "access-control-allow-headers": "authorization, apikey, content-type, x-client-info",
      "access-control-allow-methods": "POST, OPTIONS",
      "vary": "Origin",
    }
    : {};
}

export function serve(
  handler: (req: Request) => Promise<unknown>,
  options: { browser?: boolean } = {},
): void {
  Deno.serve(edgeHandler(handler, options));
}

export function edgeHandler(
  handler: (req: Request) => Promise<unknown>,
  options: { browser?: boolean } = {},
): (req: Request) => Promise<Response> {
  return async (req) => {
    const headers = {
      "content-type": "application/json",
      "cache-control": "no-store",
      ...(options.browser ? cors(req) : {}),
    };
    if (req.method === "OPTIONS" && options.browser && allowedOrigin(req)) {
      return new Response(null, { status: 204, headers });
    }
    if (req.method !== "POST") {
      return Response.json({ error: "method_not_allowed" }, { status: 405, headers });
    }
    try {
      return Response.json(await handler(req), { headers });
    } catch (error) {
      if (error instanceof HttpError) {
        return Response.json({ error: error.code }, { status: error.status, headers });
      }
      console.error("function failed", error instanceof Error ? error.name : "unknown");
      return Response.json({ error: "temporarily_unavailable" }, { status: 503, headers });
    }
  };
}

export async function body(req: Request): Promise<Record<string, unknown>> {
  if (!req.headers.get("content-type")?.toLowerCase().startsWith("application/json")) {
    throw new HttpError(415, "json_required");
  }
  const maxBytes = 64 * 1024;
  if (Number(req.headers.get("content-length")) > maxBytes) {
    throw new HttpError(413, "body_too_large");
  }
  const reader = req.body?.getReader();
  if (!reader) throw new HttpError(400, "invalid_body");
  const decoder = new TextDecoder("utf-8", { fatal: true });
  let size = 0;
  let input = "";
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      size += value.byteLength;
      if (size > maxBytes) {
        await reader.cancel();
        throw new HttpError(413, "body_too_large");
      }
      input += decoder.decode(value, { stream: true });
    }
    const value = JSON.parse(input + decoder.decode());
    if (!value || Array.isArray(value) || typeof value !== "object") {
      throw new Error("invalid JSON object");
    }
    return value;
  } catch (error) {
    if (error instanceof HttpError) throw error;
    throw new HttpError(400, "invalid_body");
  } finally {
    reader.releaseLock();
  }
}

export function bearer(req: Request): string {
  const value = req.headers.get("authorization");
  if (!value?.startsWith("Bearer ") || value.length > 12000) {
    throw new HttpError(401, "unauthorized");
  }
  return value.slice(7);
}

export async function requireUser(req: Request) {
  const token = bearer(req);
  const auth = createClient(env("SUPABASE_URL"), env("SUPABASE_ANON_KEY"), {
    auth: { persistSession: false },
  });
  const result = await auth.auth.getUser(token);
  if (result.error || !result.data.user) throw new HttpError(401, "unauthorized");
  return result.data.user;
}

export function requireJobSecret(req: Request): void {
  const encode = (input: string) => new TextEncoder().encode(input);
  const key = env("SC_JOB_SECRET");
  if (key.length < 32) throw new HttpError(503, "service_not_configured");
  const actual = encode(bearer(req));
  const expected = encode(key);
  if (actual.length !== expected.length || !timingSafeEqual(actual, expected)) {
    throw new HttpError(401, "unauthorized");
  }
}

export function service() {
  return createClient(env("SUPABASE_URL"), env("SUPABASE_SERVICE_ROLE_KEY"), {
    auth: { persistSession: false },
  });
}

export async function rpc<T>(name: string, args?: Record<string, unknown>): Promise<T> {
  const { data, error } = await service().rpc(name, args);
  if (error) {
    console.error(name, error.code);
    throw new HttpError(503, "temporarily_unavailable");
  }
  return data as T;
}

export function deadline(): AbortSignal {
  return AbortSignal.timeout(12000);
}
