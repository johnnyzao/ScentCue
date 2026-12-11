import { appleFromClient, googleLookup, recordPurchase } from "../_shared/purchases.ts";
import { body, HttpError, requireUser, serve } from "../_shared/http.ts";

serve(async (req) => {
  const account = await requireUser(req);
  const { platform, proof, link = false } = await body(req);
  if (
    (platform !== "ios" && platform !== "android") ||
    typeof proof !== "string" || proof.length > 20000 || typeof link !== "boolean"
  ) {
    throw new HttpError(400, "invalid_body");
  }
  if (link && (account.is_anonymous || !account.email_confirmed_at)) {
    throw new HttpError(403, "account_required");
  }
  const purchase = platform === "ios" ? await appleFromClient(proof) : await googleLookup(proof);
  const result = await recordPurchase(purchase, account.id, link);
  if (!purchase.active) throw new HttpError(422, "purchase_invalid");
  if (result.status !== "recorded") throw new HttpError(409, result.status);
  if (!result.active) throw new HttpError(422, "purchase_invalid");
  await purchase.acknowledge?.();
  return { active: true };
});
