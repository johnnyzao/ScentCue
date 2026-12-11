import { createRemoteJWKSet, jwtVerify } from "npm:jose@6.3.1";
import { googleLookup, recordPurchase, voidGooglePurchase } from "../_shared/purchases.ts";
import { bearer, body, env, HttpError, serve } from "../_shared/http.ts";

const keys = createRemoteJWKSet(new URL("https://www.googleapis.com/oauth2/v3/certs"));

serve(async (req) => {
  const audience = env("SC_GOOGLE_PUBSUB_AUDIENCE");
  const email = env("SC_GOOGLE_PUBSUB_SENDER");
  const token = bearer(req);
  try {
    const { payload } = await jwtVerify(token, keys, {
      issuer: ["https://accounts.google.com", "accounts.google.com"],
      audience,
      algorithms: ["RS256"],
    });
    if (payload.email !== email || payload.email_verified !== true) {
      throw new Error("invalid sender");
    }
  } catch {
    throw new HttpError(401, "invalid_notification");
  }
  const envelope = await body(req);
  if (envelope.subscription !== env("SC_GOOGLE_PUBSUB_SUBSCRIPTION")) {
    throw new HttpError(401, "invalid_notification");
  }
  const message = envelope.message as { data?: unknown } | null;
  let notification;
  try {
    if (typeof message?.data !== "string") throw new Error("invalid data");
    notification = JSON.parse(
      new TextDecoder().decode(Uint8Array.from(atob(message.data), (byte) => byte.charCodeAt(0))),
    );
  } catch {
    throw new HttpError(400, "invalid_notification");
  }
  if (notification?.packageName !== env("SC_GOOGLE_PACKAGE_ID")) {
    throw new HttpError(400, "invalid_notification");
  }
  const voided = notification.voidedPurchaseNotification;
  if (
    voided?.productType === 2 && voided?.refundType === 1 &&
    typeof voided.purchaseToken === "string"
  ) {
    await voidGooglePurchase(voided.purchaseToken);
    return { accepted: true };
  }
  const storeToken = notification.oneTimeProductNotification?.purchaseToken;
  if (typeof storeToken === "string") {
    try {
      await recordPurchase(await googleLookup(storeToken), null);
    } catch (error) {
      if (
        !(error instanceof HttpError) ||
        !["purchase_invalid", "purchase_pending"].includes(error.code)
      ) {
        throw error;
      }
    }
  }
  return { accepted: true };
});
