import {
  VerificationException,
  VerificationStatus,
} from "npm:@apple/app-store-server-library@3.1.0";
import { appleLookup, appleVerifier, recordPurchase } from "../_shared/purchases.ts";
import { body, HttpError, serve } from "../_shared/http.ts";

serve(async (req) => {
  const { signedPayload } = await body(req);
  if (typeof signedPayload !== "string" || signedPayload.length > 54000) {
    throw new HttpError(400, "invalid_body");
  }
  const verifier = appleVerifier();
  let notification;
  let transaction;
  try {
    notification = await verifier.verifyAndDecodeNotification(signedPayload);
    const signedTransaction = notification.data?.signedTransactionInfo;
    if (signedTransaction) {
      transaction = await verifier.verifyAndDecodeTransaction(signedTransaction);
    }
  } catch (error) {
    if (
      error instanceof VerificationException &&
      error.status === VerificationStatus.RETRYABLE_VERIFICATION_FAILURE
    ) {
      throw new HttpError(503, "apple_unavailable");
    }
    throw new HttpError(401, "invalid_notification");
  }
  if (
    !transaction?.transactionId ||
    !["REFUND", "REFUND_REVERSED", "REVOKE", "ONE_TIME_CHARGE"].includes(
      notification.notificationType ?? "",
    )
  ) {
    return { accepted: true };
  }
  try {
    await recordPurchase(await appleLookup(transaction.transactionId), null);
  } catch (error) {
    if (!(error instanceof HttpError) || error.code !== "purchase_invalid") throw error;
  }
  return { accepted: true };
});
