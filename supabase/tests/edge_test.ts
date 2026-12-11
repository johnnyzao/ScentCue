import { removeAccount } from "../functions/_shared/account.ts";
import { cents, parseAwin, resolveAwinFeed } from "../functions/_shared/awin.ts";
import { edgeHandler, HttpError, requireJobSecret } from "../functions/_shared/http.ts";
import {
  appleFromClient,
  googleProductActive,
  openPurchaseId,
  sealPurchaseId,
} from "../functions/_shared/purchases.ts";

function check(value: unknown, description: string) {
  if (!value) throw new Error(description);
}

async function rejectsCode(block: () => unknown, code: string) {
  try {
    await block();
  } catch (error) {
    check(error instanceof HttpError && error.code === code, "unexpected error: " + error);
    return;
  }
  throw new Error("expected error " + code);
}

Deno.test("Awin EUR feed only parses explicit stock, precise cents and verified shipping scope", async () => {
  const csv = [
    "merchant_product_id,product_name,currency,search_price,delivery_cost,delivery_restrictions,in_stock,is_for_sale,merchant_deep_link,aw_deep_link,ean",
    '1,"Eu, EDP",EUR,65.00,2.50,,1,1,https://fixture.invalid/1,,5019093001530',
    "2,Hidden Shipping,EUR,62.00,0,Mainland valid after minimum,YES,1,https://fixture.invalid/2,,5019093001531",
    "3,Other Currency,GBP,86.05,0,,1,1,https://fixture.invalid/3,,",
    "4,Other Host,EUR,42.00,0,,1,1,https://wrong.invalid/4,,",
    "5,Duplicate,EUR,40.00,0,,1,1,https://fixture.invalid/5,,",
    "5,Duplicate,EUR,50.00,0,,1,1,https://fixture.invalid/6,,",
  ].join("\n");
  const config = {
    merchantHosts: ["fixture.invalid"],
    affiliate: false,
    allowMainlandShipping: true,
  };
  const rows = parseAwin(csv, config, 6);
  check(rows.length === 2, "wrong host, invalid currency and ambiguous IDs are excluded");
  check(
    rows[0].price_cents === 6500 && rows[0].shipping_cents === 250 && rows[0].in_stock,
    "quote uses integer cents and exact stock flag",
  );
  check(rows[0].gtin === "5019093001530" && rows[1].gtin === null, "GTIN checksum validated");
  check(
    rows[1].shipping_cents === null && !rows[1].in_stock,
    "unknown shipping and stock are conservative",
  );
  check(
    parseAwin(csv, { ...config, allowMainlandShipping: false }, 6)[0].shipping_cents === null,
    "authorized geography is required to price shipping",
  );
  check(cents("62,50") === 6250 && cents("62.505") === null, "avoid float rounding");
  await rejectsCode(() => parseAwin(csv, config, 7), "incomplete_feed");
});

Deno.test("Awin feed list checks membership, region, format and freshness timestamp", async () => {
  const build = (status: string) =>
    [
      "Advertiser ID,Primary Region,Membership Status,Datafeed Format,Feed ID,Last Imported,No of products,URL",
      "45793,PT," + status + ",Awin,501,2026-12-11 13:15:00,10,https://productdata.awin.com/test",
    ].join("\n");
  const options = { advertiserId: "45793", sourceId: "501", sourceOffset: "+01:00" };
  const metadata = resolveAwinFeed(build("active"), options);
  check(
    metadata.count === 10 && metadata.importedAt === "2026-12-11T12:15:00.000Z",
    "parse metadata with configured time offset",
  );
  await rejectsCode(
    () => resolveAwinFeed(build("not joined"), options),
    "authorized_feed_not_found",
  );
});

Deno.test("Store purchase requires StoreKit proof and denies pending, refunded and consumed Google purchases", async () => {
  await rejectsCode(() => appleFromClient("0000012"), "purchase_invalid");
  await rejectsCode(() => googleProductActive("PENDING", undefined), "purchase_pending");
  await rejectsCode(() => googleProductActive(undefined, undefined), "google_unavailable");
  check(googleProductActive("PURCHASED", { refundableQuantity: 1 }), "single valid non-consumable");
  check(
    !googleProductActive("PURCHASED", { refundableQuantity: 0 }),
    "refundable quantity after full refund",
  );
  check(
    !googleProductActive("PURCHASED", { consumptionState: "CONSUMPTION_STATE_CONSUMED" }),
    "wrong purchase type",
  );
  check(!googleProductActive("CANCELLED", undefined), "cancelled");
});

Deno.test("Delete-account verifies session and confirmation and can only delete the authenticated user", async () => {
  const expectedId = "08bc31d2-8e98-4129-8a5e-b0eeee0ad888";
  const deleted: string[] = [];
  const previous = new Map<string, string | undefined>();
  const server = Deno.serve({ hostname: "127.0.0.1", port: 0, onListen: () => {} }, (req) => {
    const path = new URL(req.url).pathname;
    if (path === "/auth/v1/user") {
      return req.headers.get("authorization") === "Bearer test-session"
        ? Response.json({ id: expectedId, role: "authenticated", email_confirmed_at: "2026-12-10" })
        : Response.json({ message: "Unauthorized" }, { status: 401 });
    }
    if (
      path.startsWith("/auth/v1/admin/users/") &&
      req.headers.get("authorization") === "Bearer isolated-service"
    ) {
      if (req.method === "DELETE") deleted.push(path.split("/").pop()!);
      return Response.json({ id: expectedId });
    }
    return new Response(null, { status: 404 });
  });
  const base = "http://127.0.0.1:" + server.addr.port;
  const settings = {
    SUPABASE_URL: base,
    SUPABASE_ANON_KEY: "isolated-anonymous-key",
    SUPABASE_SERVICE_ROLE_KEY: "isolated-service",
    SC_WEB_ORIGINS: "https://scent-cue.invalid",
  };
  for (const [name, value] of Object.entries(settings)) {
    previous.set(name, Deno.env.get(name));
    Deno.env.set(name, value);
  }
  try {
    const call = (options?: RequestInit) =>
      edgeHandler(removeAccount, { browser: true })(
        new Request(base + "/functions/v1/delete-account", options),
      );
    const preflight = await call({
      method: "OPTIONS",
      headers: { origin: "https://scent-cue.invalid" },
    });
    check(
      preflight.status === 204 &&
        preflight.headers.get("access-control-allow-origin") === "https://scent-cue.invalid",
      "configure public page origin",
    );
    const forbiddenOrigin = await call({
      method: "OPTIONS",
      headers: { origin: "https://elsewhere.invalid" },
    });
    check(!forbiddenOrigin.headers.has("access-control-allow-origin"), "origin denied");
    const send = (payload: unknown, token = "test-session") =>
      call({
        method: "POST",
        headers: { "content-type": "application/json", authorization: "Bearer " + token },
        body: JSON.stringify(payload),
      });
    check(
      (await send({ confirmation: "delete" }, "wrong-session")).status === 401,
      "reject invalid session",
    );
    check((await send({})).status === 400, "explicit confirmation required");
    check(deleted.length === 0, "no deletion calls before confirmation");
    const response = await send({ confirmation: "delete", userId: "made-up-user-id" });
    check(
      response.status === 200 && (await response.json()).deleted &&
        deleted.length === 1 && deleted[0] === expectedId,
      "trusted session scopes admin deletion",
    );
  } finally {
    for (const [name, value] of previous) {
      if (value === undefined) Deno.env.delete(name);
      else Deno.env.set(name, value);
    }
    await server.shutdown();
  }
});

Deno.test("Stored store proof is encrypted with a different nonce on every request", async () => {
  const name = "SC_PURCHASE_PROOF_KEY_BASE64";
  const previous = Deno.env.get(name);
  Deno.env.set(name, btoa("0".repeat(32)));
  const proof = "synthetic-store-id";
  try {
    const sealed = await sealPurchaseId(proof);
    check(!sealed.includes(proof), "do not store purchase token in plain text");
    check(await sealPurchaseId(proof) !== sealed, "nonce is new for each encryption");
    check(await openPurchaseId(sealed) === proof, "reconciliation can recover a stored proof");
    Deno.env.set(name, btoa("1".repeat(32)));
    let failed = false;
    try {
      await openPurchaseId(sealed);
    } catch {
      failed = true;
    }
    check(failed, "another environment cannot decrypt this proof");
  } finally {
    if (previous === undefined) Deno.env.delete(name);
    else Deno.env.set(name, previous);
  }
});

Deno.test("Scheduled jobs reject missing secrets and invalid Authorization", async () => {
  const previous = Deno.env.get("SC_JOB_SECRET");
  try {
    const path = "https://fixture.invalid";
    const base = new Request(path);
    Deno.env.delete("SC_JOB_SECRET");
    await rejectsCode(() => requireJobSecret(base), "service_not_configured");
    const secret = "local-test-value-that-has-more-than-32-characters";
    Deno.env.set("SC_JOB_SECRET", secret);
    await rejectsCode(() => requireJobSecret(base), "unauthorized");
    await rejectsCode(() =>
      requireJobSecret(
        new Request(path, {
          headers: { authorization: "Bearer " + secret.replace("test", "fake") },
        }),
      ), "unauthorized");
    requireJobSecret(new Request(path, { headers: { authorization: "Bearer " + secret } }));
  } finally {
    if (previous === undefined) Deno.env.delete("SC_JOB_SECRET");
    else Deno.env.set("SC_JOB_SECRET", previous);
  }
});
