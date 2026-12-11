import { fetchAwin, parseAwin, resolveAwinFeed } from "../_shared/awin.ts";
import { googleAccess } from "../_shared/google.ts";
import { deadline, env, HttpError, requireJobSecret, rpc, serve } from "../_shared/http.ts";

type Feed = { id: string; merchantHosts: string[]; affiliate: boolean; startedAt: string };
type Delivery = {
  event_id: string;
  device_id: string;
  token: string;
  locale: "pt-PT" | "en";
  attempt: number;
};

async function updateAwin() {
  const id = Deno.env.get("SC_AWIN_FEED_ID");
  if (!id) return { status: "unconfigured" };
  const feed = await rpc<Feed | null>("lease_product_feed", { p_feed_id: id });
  if (!feed) return { status: "unavailable" };
  try {
    const list = await fetchAwin(new URL(env("SC_AWIN_FEED_LIST_URL")), 1024 * 1024);
    const metadata = resolveAwinFeed(list, {
      advertiserId: env("SC_AWIN_ADVERTISER_ID"),
      sourceId: env("SC_AWIN_SOURCE_ID"),
      sourceOffset: env("SC_AWIN_SOURCE_TIMEZONE_OFFSET"),
    });
    const data = await fetchAwin(metadata.url, 16 * 1024 * 1024);
    const rows = parseAwin(data, {
      merchantHosts: feed.merchantHosts,
      affiliate: feed.affiliate,
      allowMainlandShipping: Deno.env.get("SC_AWIN_MAINLAND_SHIPPING_VERIFIED") === "true",
    }, metadata.count);
    const result = await rpc<{ imported: number; unmatched: number }>("ingest_product_feed", {
      p_feed_id: feed.id,
      p_started_at: feed.startedAt,
      p_imported_at: metadata.importedAt,
      p_rows: rows,
    });
    return { status: "ready", ...result };
  } catch (error) {
    await rpc("record_feed_failure", { p_feed_id: feed.id, p_started_at: feed.startedAt });
    console.warn("feed import failed", error instanceof HttpError ? error.code : "invalid_feed");
    return { status: "failed" };
  }
}

async function notify(): Promise<{ sent: number; retry: number; invalid: number }> {
  const result = { sent: 0, retry: 0, invalid: 0 };
  const project = Deno.env.get("SC_FCM_PROJECT_ID");
  if (!project) return result;
  const token = await googleAccess(
    "SC_FCM_SERVICE_ACCOUNT",
    "https://www.googleapis.com/auth/firebase.messaging",
  );
  const messages = await rpc<Delivery[]>("lease_push_messages", { p_count: 30 });
  const url = "https://fcm.googleapis.com/v1/projects/" + encodeURIComponent(project) +
    "/messages:send";
  for (const item of messages) {
    let status = "retry";
    try {
      const pt = item.locale === "pt-PT";
      const response = await fetch(url, {
        method: "POST",
        headers: { authorization: "Bearer " + token, "content-type": "application/json" },
        signal: deadline(),
        body: JSON.stringify({
          message: {
            token: item.token,
            notification: {
              title: "Scent Cue",
              body: pt ? "Tens um novo alerta de preço." : "You have a new price alert.",
            },
            data: { type: "priceAlert", eventId: item.event_id },
            android: { ttl: "900s", collapse_key: "price-alert" },
            apns: {
              headers: {
                "apns-expiration": String(Math.floor(Date.now() / 1000) + 900),
                "apns-collapse-id": "scent-cue-price-alert",
              },
            },
          },
        }),
      });
      if (response.ok) {
        status = "sent";
        result.sent++;
      } else {
        const { error } = await response.json();
        if (
          error?.details?.some((detail: { errorCode?: string }) =>
            detail.errorCode === "UNREGISTERED"
          )
        ) {
          status = "unregistered";
          result.invalid++;
        }
      }
    } catch {
      // The next lease retries transient failures and times out after five attempts.
    }
    if (status === "retry") result.retry++;
    await rpc("finish_push_message", {
      p_event_id: item.event_id,
      p_device_id: item.device_id,
      p_attempt: item.attempt,
      p_status: status,
    });
  }
  return result;
}

serve(async (req) => {
  requireJobSecret(req);
  const feed = await updateAwin();
  const processed = await rpc<number>("process_price_alerts");
  return { feed, processed, push: await notify() };
});
