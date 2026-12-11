import {
  allowedEnvironment,
  appleLookup,
  googleLookup,
  openPurchaseId,
  recordPurchase,
} from "../_shared/purchases.ts";
import { HttpError, requireJobSecret, rpc, serve } from "../_shared/http.ts";

serve(async (req) => {
  requireJobSecret(req);
  const environment = allowedEnvironment();
  const candidates = await rpc<
    Array<{
      platform: "ios" | "android";
      environment: string;
      proof_id: string;
    }>
  >("store_purchase_candidates", { p_environment: environment, p_count: 12 });
  let reconciled = 0;
  let pending = 0;
  const maximumConcurrent = 3;
  for (let offset = 0; offset < candidates.length; offset += maximumConcurrent) {
    await Promise.all(
      candidates.slice(offset, offset + maximumConcurrent).map(async (candidate) => {
        try {
          const proof = await openPurchaseId(candidate.proof_id);
          const purchase = candidate.platform === "ios"
            ? await appleLookup(proof)
            : await googleLookup(proof);
          await recordPurchase(purchase, null);
          await purchase.acknowledge?.();
          reconciled++;
        } catch (error) {
          pending++;
          console.warn(
            "purchase reconciliation pending",
            candidate.platform,
            error instanceof HttpError ? error.code : "temporarily_unavailable",
          );
        }
      }),
    );
  }
  return { reconciled, pending };
});
