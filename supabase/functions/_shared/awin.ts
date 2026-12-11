import { parse } from "npm:csv-parse@6.1.0/sync";
import { deadline, HttpError } from "./http.ts";

type CsvRow = Record<string, string>;
type FeedListOptions = {
  advertiserId: string;
  sourceId: string;
  sourceOffset: string;
};

export type FeedRow = {
  sku: string;
  title: string;
  gtin: string | null;
  price_cents: number;
  shipping_cents: number | null;
  in_stock: boolean;
  url: string;
  region: "mainland";
};

export function cents(value: string | undefined): number | null {
  const match = /^\s*(\d{1,6})(?:[.,](\d{1,2}))?\s*$/.exec(value ?? "");
  return match ? 100 * Number(match[1]) + Number((match[2] ?? "").padEnd(2, "0")) : null;
}

function readCsv(input: string): CsvRow[] {
  return parse(input, {
    columns: (columns: string[]) => {
      const trimmed = columns.map((column) => column.trim().toLowerCase());
      if (trimmed.length !== new Set(trimmed).size) throw new HttpError(503, "invalid_feed");
      return trimmed;
    },
    bom: true,
    skip_empty_lines: true,
    max_record_size: 128 * 1024,
  }) as CsvRow[];
}

function httpsUrl(value: string, hosts: string[]): URL {
  const url = new URL(value);
  if (url.protocol !== "https:" || !hosts.includes(url.host) || url.username || url.password) {
    throw new HttpError(503, "invalid_feed_url");
  }
  return url;
}

function gtin(value: string): string | null {
  if (!/^(?:\d{8}|\d{12}|\d{13}|\d{14})$/.test(value)) return null;
  const sum = value.split("").reverse()
    .reduce((acc, digit, index) => acc + Number(digit) * (index % 2 ? 3 : 1), 0);
  return sum % 10 === 0 ? value : null;
}

const catalogueHosts = ["ui.awin.com", "productdata.awin.com"];

export function resolveAwinFeed(input: string, options: FeedListOptions) {
  const matches = readCsv(input).filter((row) =>
    row["advertiser id"] === options.advertiserId && row["feed id"] === options.sourceId &&
    row["primary region"] === "PT" && row["membership status"]?.toLowerCase() === "active" &&
    row["datafeed format"]?.toLowerCase() === "awin"
  );
  if (matches.length !== 1) throw new HttpError(503, "authorized_feed_not_found");
  if (!/^[+-]\d{2}:\d{2}$/.test(options.sourceOffset)) {
    throw new HttpError(503, "service_not_configured");
  }
  const row = matches[0];
  const imported = row["last imported"]?.replace(" ", "T");
  const importedAt = new Date(imported + options.sourceOffset);
  const count = Number(row["no of products"]);
  if (
    !Number.isFinite(importedAt.valueOf()) || !Number.isSafeInteger(count) || count < 1 ||
    count > 40000
  ) {
    throw new HttpError(503, "invalid_feed");
  }
  const url = httpsUrl(row.url, catalogueHosts);
  return { url, importedAt: importedAt.toISOString(), count };
}

export function parseAwin(
  csv: string,
  config: { merchantHosts: string[]; affiliate: boolean; allowMainlandShipping: boolean },
  expectedRows: number,
): FeedRow[] {
  const source = readCsv(csv);
  if (source.length !== expectedRows) throw new HttpError(503, "incomplete_feed");
  const eligible = new Map<string, FeedRow>();
  const quarantined = new Set<string>();
  for (const row of source) {
    const sku = row.merchant_product_id?.trim();
    const title = row.product_name?.trim().slice(0, 200);
    const price = cents(row.search_price);
    const href = config.affiliate ? row.aw_deep_link : row.merchant_deep_link;
    const currency = row.currency?.trim();
    if (
      !sku || sku.length > 200 || !title || !href || currency !== "EUR" ||
      price === null || price <= 0 || price > 10000000
    ) continue;
    if (eligible.has(sku)) {
      eligible.delete(sku);
      quarantined.add(sku);
    }
    if (quarantined.has(sku)) continue;
    try {
      const link = httpsUrl(href, config.merchantHosts);
      if (link.href.length > 4096) continue;
      const shipping = config.allowMainlandShipping && !row.delivery_restrictions?.trim()
        ? cents(row.delivery_cost)
        : null;
      eligible.set(sku, {
        sku,
        title,
        gtin: gtin((row.product_gtin || row.ean || "").trim()),
        price_cents: price,
        shipping_cents: shipping !== null && shipping <= 1000000 ? shipping : null,
        in_stock: row.in_stock === "1" && row.is_for_sale !== "0",
        url: link.href,
        region: "mainland",
      });
    } catch (error) {
      if (!(error instanceof HttpError) && !(error instanceof TypeError)) throw error;
      // Skip an unsafe link instead of exposing it as a purchasable product.
    }
  }
  if (!eligible.size) throw new HttpError(503, "invalid_feed");
  return [...eligible.values()];
}

export async function fetchAwin(url: URL, maxBytes: number): Promise<string> {
  const trusted = httpsUrl(url.href, catalogueHosts);
  const response = await fetch(trusted, { redirect: "error", signal: deadline() });
  if (!response.ok || !response.body) throw new HttpError(503, "awin_unavailable");
  const source = response.body.getReader();
  const prefix: Uint8Array<ArrayBuffer>[] = [];
  let length = 0;
  while (length < 2) {
    const { done, value } = await source.read();
    if (done) {
      source.releaseLock();
      throw new HttpError(503, "invalid_feed");
    }
    if (value.byteLength === 0) continue;
    prefix.push(value);
    length += value.byteLength;
  }
  const first = prefix[0][0];
  const second = prefix[0].byteLength >= 2 ? prefix[0][1] : prefix[1][0];
  const replay = new ReadableStream<Uint8Array<ArrayBuffer>>({
    start(controller) {
      for (const chunk of prefix) controller.enqueue(chunk);
    },
    async pull(controller) {
      const { done, value } = await source.read();
      if (done) {
        source.releaseLock();
        controller.close();
      } else {
        controller.enqueue(value);
      }
    },
    cancel(reason) {
      return source.cancel(reason);
    },
  });
  const stream = first === 0x1f && second === 0x8b
    ? replay.pipeThrough(new DecompressionStream("gzip"))
    : replay;
  const reader = stream.getReader();
  const decoder = new TextDecoder("utf-8", { fatal: true });
  let size = 0;
  let output = "";
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      size += value.byteLength;
      if (size > maxBytes) {
        await reader.cancel();
        throw new HttpError(503, "feed_too_large");
      }
      output += decoder.decode(value, { stream: true });
    }
  } finally {
    reader.releaseLock();
  }
  return output + decoder.decode();
}
