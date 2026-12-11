import { importPKCS8, SignJWT } from "npm:jose@6.3.1";
import { deadline, env, HttpError } from "./http.ts";

type Access = { token: string; validUntil: number };
const accessTokens = new Map<string, Access>();

export async function googleAccess(secret: string, scope: string): Promise<string> {
  const cacheKey = secret + scope;
  const cached = accessTokens.get(cacheKey);
  if (cached && cached.validUntil > Date.now()) return cached.token;
  const account = JSON.parse(env(secret));
  const tokenUrl = "https://oauth2.googleapis.com/token";
  const key = await importPKCS8(account.private_key, "RS256");
  const assertion = await new SignJWT({ scope }).setProtectedHeader({ alg: "RS256" })
    .setIssuer(account.client_email).setIssuedAt().setExpirationTime("10m")
    .setAudience(tokenUrl).sign(key);
  const request = await fetch(tokenUrl, {
    method: "POST",
    body: new URLSearchParams({
      assertion,
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
    }),
    signal: deadline(),
  });
  if (!request.ok) throw new HttpError(503, "google_unavailable");
  const response = await request.json();
  if (typeof response.access_token !== "string" || typeof response.expires_in !== "number") {
    throw new HttpError(503, "google_unavailable");
  }
  accessTokens.set(cacheKey, {
    token: response.access_token,
    validUntil: Date.now() + Math.max(0, response.expires_in - 120) * 1000,
  });
  return response.access_token;
}
