import { Buffer } from "node:buffer";
import {
  AppStoreServerAPIClient,
  Environment,
  SignedDataVerifier,
  VerificationException,
  VerificationStatus,
} from "npm:@apple/app-store-server-library@3.1.0";

import { deadline, env, HttpError, rpc } from "./http.ts";
import { googleAccess } from "./google.ts";

export type Purchase = {
  platform: "ios" | "android";
  environment: "production" | "sandbox";
  productId: string;
  proofId: string;
  active: boolean;
  checkedAt: string;
  acknowledge?: () => Promise<void>;
};

export function allowedEnvironment(): Purchase["environment"] {
  const value = env("SC_STORE_ENV");
  if (value !== "production" && value !== "sandbox") {
    throw new HttpError(503, "service_not_configured");
  }
  return value;
}

function productId() {
  return Deno.env.get("SC_PRO_PRODUCT_ID") ?? "scent_cue_pro";
}

function appleEnvironment() {
  return allowedEnvironment() === "production" ? Environment.PRODUCTION : Environment.SANDBOX;
}

function appleBundle() {
  return env("SC_APPLE_BUNDLE_ID");
}

export function appleVerifier() {
  const roots = env("SC_APPLE_ROOT_CERTS_BASE64").split(",")
    .map((certificate) => Buffer.from(certificate.trim(), "base64"));
  const appId = appleEnvironment() === Environment.PRODUCTION
    ? Number(env("SC_APPLE_APP_ID"))
    : undefined;
  if (appId !== undefined && (!Number.isSafeInteger(appId) || appId <= 0)) {
    throw new HttpError(503, "service_not_configured");
  }
  return new SignedDataVerifier(roots, true, appleEnvironment(), appleBundle(), appId);
}

async function verifyAppleProof(jws: string) {
  const verifier = appleVerifier();
  try {
    const decoded = await verifier.verifyAndDecodeTransaction(jws);
    if (
      decoded.productId !== productId() || decoded.type !== "Non-Consumable" ||
      decoded.inAppOwnershipType !== "PURCHASED" || !decoded.originalTransactionId ||
      !decoded.transactionId
    ) throw new HttpError(422, "purchase_invalid");
    return decoded;
  } catch (error) {
    if (error instanceof HttpError) throw error;
    if (
      error instanceof VerificationException &&
      error.status === VerificationStatus.RETRYABLE_VERIFICATION_FAILURE
    ) {
      // The Apple verifier marks temporary OCSP/network failures separately.
      throw new HttpError(503, "apple_unavailable");
    }
    throw new HttpError(422, "purchase_invalid");
  }
}

export async function appleLookup(transactionId: string): Promise<Purchase> {
  if (!/^[0-9]{1,30}$/.test(transactionId)) throw new HttpError(422, "purchase_invalid");
  const client = new AppStoreServerAPIClient(
    env("SC_APPLE_PRIVATE_KEY"),
    env("SC_APPLE_KEY_ID"),
    env("SC_APPLE_ISSUER_ID"),
    appleBundle(),
    appleEnvironment(),
  );
  const checkedAt = new Date().toISOString();
  let appleResponse;
  try {
    appleResponse = await client.getTransactionInfo(transactionId);
  } catch (error) {
    if (error instanceof Error && "apiError" in error && error.apiError === 4040010) {
      throw new HttpError(422, "purchase_invalid");
    }
    throw new HttpError(503, "apple_unavailable");
  }
  if (!appleResponse.signedTransactionInfo) throw new HttpError(503, "apple_unavailable");
  const state = await verifyAppleProof(appleResponse.signedTransactionInfo);
  if (state.transactionId !== transactionId && state.originalTransactionId !== transactionId) {
    throw new HttpError(422, "purchase_invalid");
  }
  return {
    platform: "ios",
    environment: allowedEnvironment(),
    productId: productId(),
    proofId: state.originalTransactionId!,
    active: !state.revocationDate,
    checkedAt,
  };
}

export async function appleFromClient(proof: string): Promise<Purchase> {
  if (!/^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$/.test(proof)) {
    throw new HttpError(422, "purchase_invalid");
  }
  const signed = await verifyAppleProof(proof);
  return await appleLookup(signed.transactionId!);
}

export async function googleLookup(token: string): Promise<Purchase> {
  if (!/^[A-Za-z0-9_.:-]{12,4096}$/.test(token)) throw new HttpError(422, "purchase_invalid");
  const base = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/" +
    encodeURIComponent(env("SC_GOOGLE_PACKAGE_ID")) + "/purchases/";
  const escapedToken = encodeURIComponent(token);
  const access = await googleAccess(
    "SC_GOOGLE_PLAY_SERVICE_ACCOUNT",
    "https://www.googleapis.com/auth/androidpublisher",
  );
  const headers = { authorization: "Bearer " + access };
  const checkedAt = new Date().toISOString();
  const response = await fetch(base + "productsv2/tokens/" + escapedToken, {
    headers,
    signal: deadline(),
  });
  if (response.status === 404 || response.status === 400) {
    throw new HttpError(422, "purchase_invalid");
  }
  if (!response.ok) throw new HttpError(503, "google_unavailable");
  const value = await response.json();
  const item = Array.isArray(value.productLineItem)
    ? value.productLineItem.find((line: { productId?: string }) => line.productId === productId())
    : undefined;
  const environment = value.testPurchaseContext ? "sandbox" : "production";
  if (!item || environment !== allowedEnvironment()) throw new HttpError(422, "purchase_invalid");
  const active = googleProductActive(
    value.purchaseStateContext?.purchaseState,
    item.productOfferDetails,
  );
  const result: Purchase = {
    platform: "android",
    environment,
    productId: productId(),
    proofId: token,
    active,
    checkedAt,
  };
  if (active && value.acknowledgementState !== "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED") {
    result.acknowledge = async () => {
      const url = base + "products/" + encodeURIComponent(productId()) + "/tokens/" + escapedToken +
        ":acknowledge";
      const acknowledged = await fetch(url, {
        method: "POST",
        headers: { ...headers, "content-type": "application/json" },
        body: "{}",
        signal: deadline(),
      });
      if (!acknowledged.ok) throw new HttpError(503, "acknowledgement_pending");
    };
  }
  return result;
}

export async function recordPurchase(purchase: Purchase, userId: string | null, link = false) {
  return await rpc<{ status: string; active: boolean }>("record_store_purchase", {
    p_user_id: userId,
    p_platform: purchase.platform,
    p_environment: purchase.environment,
    p_proof_id: await sealPurchaseId(purchase.proofId),
    p_fingerprint: await fingerprint(purchase.proofId),
    p_product_id: purchase.productId,
    p_active: purchase.active,
    p_checked_at: purchase.checkedAt,
    p_link: link,
  });
}

async function purchaseKey(usage: "encrypt" | "decrypt"): Promise<CryptoKey> {
  const raw = decodeBase64(env("SC_PURCHASE_PROOF_KEY_BASE64"));
  if (raw.byteLength !== 32) throw new HttpError(503, "service_not_configured");
  return await crypto.subtle.importKey("raw", raw, "AES-GCM", false, [usage]);
}

function decodeBase64(value: string) {
  return Uint8Array.from(atob(value), (char) => char.charCodeAt(0));
}

export async function sealPurchaseId(proof: string): Promise<string> {
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const cipher = await crypto.subtle.encrypt(
    { name: "AES-GCM", iv },
    await purchaseKey("encrypt"),
    new TextEncoder().encode(proof),
  );
  return "v1." + Buffer.from(iv).toString("base64") + "." + Buffer.from(cipher).toString("base64");
}

export async function openPurchaseId(sealed: string): Promise<string> {
  const [version, nonce, ciphertext] = sealed.split(".");
  if (version !== "v1" || !nonce || !ciphertext) {
    throw new HttpError(503, "invalid_stored_purchase");
  }
  const plaintext = await crypto.subtle.decrypt(
    { name: "AES-GCM", iv: decodeBase64(nonce) },
    await purchaseKey("decrypt"),
    decodeBase64(ciphertext),
  );
  return new TextDecoder().decode(plaintext);
}

export async function voidGooglePurchase(token: string): Promise<void> {
  if (!/^[A-Za-z0-9_.:-]{12,4096}$/.test(token)) throw new HttpError(422, "purchase_invalid");
  await rpc("void_google_purchase", {
    p_environment: allowedEnvironment(),
    p_fingerprint: await fingerprint(token),
  });
}

async function fingerprint(proofId: string) {
  const bytes = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(proofId));
  return Array.from(new Uint8Array(bytes), (byte) => byte.toString(16).padStart(2, "0")).join("");
}

export function googleProductActive(
  state: string | undefined,
  detail: { refundableQuantity?: number; consumptionState?: string } | undefined,
): boolean {
  if (state === "PENDING") throw new HttpError(409, "purchase_pending");
  if (state !== "PURCHASED" && state !== "CANCELLED") {
    throw new HttpError(503, "google_unavailable");
  }
  // Completed refunds can leave a line item but remove its refundable quantity.
  return state === "PURCHASED" && detail?.refundableQuantity !== 0 &&
    detail?.consumptionState !== "CONSUMPTION_STATE_CONSUMED";
}
