"""Match reusable product pictures, then package only the reviewed matches."""
from argparse import ArgumentParser
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from html import unescape
from io import BytesIO
import json
from pathlib import Path
import re
from shutil import which
from subprocess import run
import sys
from urllib.parse import urlsplit
from urllib.request import Request, urlopen

from PIL import Image, ImageOps

sys.dont_write_bytecode = True
from build_catalogue import brand_key, key, norm_name, text_name, CONCENTRATIONS


ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets/catalogue"
COMMONS_HOSTS = {"upload.wikimedia.org", "thumb.wikimedia.org"}
SOURCE_HOSTS = {"images.openbeautyfacts.org", *COMMONS_HOSTS}
AGENT = "ScentCueCatalog/1.0 (local perfume-photo verification)"
OBF_LICENSE = "https://creativecommons.org/licenses/by-sa/3.0/"
SIZE = re.compile(r"\b\d+(?:[.,]\d+)?\s*(?:ml|fl\.?\s*oz\.?)\b", re.I)
KINDS = re.compile(r"\b(?:eau[x]? de parfums?|eau[x]? de toilettes?|eau[x]? de colognes?|"
                   r"extrait de parfum|edp|edt|edc|edp spray|edt spray)\b", re.I)
ALIAS = {"giorgio armani": "giorgio armani", "armani": "giorgio armani",
         "hugo boss": "hugo boss", "boss": "hugo boss", "d g": "dolce gabbana",
         "dolce and gabbana": "dolce gabbana", "c d": "dior",
         "y s l": "yves saint laurent", "loreal luxe yves saint laurent": "yves saint laurent"}


def read(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def brand_match(value):
    clean = brand_key(value)
    return ALIAS.get(clean, clean)


def bottle_code(url):
    path = urlsplit(url).path.split("/")
    return "".join(path[3:-1]) if len(path) >= 5 and path[1:3] == ["images", "products"] else ""


def photo_id(url):
    info = urlsplit(url)
    return info.hostname, info.path


def product_concentration(product):
    raw = key(product.get("product_name"))
    results = set()
    for candidates, kind in [
        (r"\bea[ux]+ de parfums?\b|\bedp\b", "EDP"),
        (r"\bea[ux]+ de toilettes?\b|\bedt\b", "EDT"),
        (r"\bea[ux]+ de colognes?\b|\bedc\b", "EDC"),
        (r"\bextrait de parfum\b", "Extrait"),
    ]:
        if re.search(candidates, raw):
            results.add(kind)
    if "Extrait" in results and len(results) > 1:
        return None
    if len(results) == 1:
        return results.pop()
    if results:
        return None
    tags = {key(v.rsplit(":", 1)[-1]) for v in product.get("categories_tags", [])}
    kinds = {target for values, target in [
        ({"eau de toilette", "eaux de toilette"}, "EDT"),
        ({"eau de parfum", "eaux de parfum", "eaux de parfums"}, "EDP"),
        ({"eau de cologne", "eaux de cologne"}, "EDC"),
        ({"extrait de parfum"}, "Extrait"),
    ] if values & tags}
    return next(iter(kinds)) if len(kinds) == 1 else None


def names(value, brand):
    text = key(text_name(SIZE.sub(" ", value or "")))
    clean = key(KINDS.sub(" ", text))
    aliases = {key(brand), brand_match(brand)}
    parts = {text, clean}
    for prefix in aliases:
        if not prefix:
            continue
        for item in (text, clean):
            if item.startswith(prefix + " "):
                parts.add(item[len(prefix) + 1:])
            if item.endswith(" by " + prefix):
                parts.add(item[:-len(prefix) - 4])
    return parts - {""}


def obf_credit(product, url):
    bits = urlsplit(url).path.rsplit("/", 1)[-1].split(".")
    all_images = product.get("images") or {}
    published = all_images.get(bits[0], {})
    if len(bits) >= 3 and str(published.get("rev")) != bits[1]:
        return None  # The site now publishes a different crop/photo.
    image = all_images.get(str(published.get("imgid")), {})
    contributor = image.get("uploader")
    credit = f"{contributor} · Open Beauty Facts" if contributor else "Contribuidores Open Beauty Facts"
    return {
        "url": url,
        "sourceUrl": "https://world.openbeautyfacts.org/product/" + product["code"],
        "author": credit,
        "license": "CC BY-SA 3.0",
        "licenseUrl": OBF_LICENSE,
        "source": "Open Beauty Facts",
    }


def plan(catalogue, openfume, products, commons):
    by_id = {p["id"]: p for p in catalogue["perfumes"]}
    for f in (
        {"id": "encre-noire", "brand": "lalique", "name": "Encre Noire", "concentration": "EDT"},
        {"id": "tam-dao", "brand": "diptyque", "name": "Tam Dao", "concentration": "EDP"},
    ):
        by_id.setdefault(f["id"], f)
    brands = catalogue["brands"]
    index = defaultdict(set)
    for perfume in by_id.values():
        house = brands[perfume["brand"]]["name"]
        for alias in names(perfume["name"], house):
            index[brand_match(house), alias].add(perfume["id"])
    products = {p["code"]: p for p in products if p.get("image_front_url")}
    candidates = defaultdict(list)

    def bind(product, credited, *, direct=None):
        p_kind = product_concentration(product)
        ids = set()
        for brand in (product.get("brands") or "").split(","):
            for name in names(product.get("product_name"), brand):
                ids.update(index[brand_match(brand), name])
        if direct:
            # Require the declared open index association and OBF's product name.
            if direct not in ids:
                return
            ids = {direct}
        else:
            ids = {i for i in ids if by_id[i].get("concentration") == p_kind}
        if len(ids) != 1:
            return
        [chosen] = ids
        kind = by_id[chosen].get("concentration")
        if p_kind and kind and p_kind != kind:
            return
        candidates[chosen].append(credited)

    for row in openfume:
        url = row.get("image")
        if not url or urlsplit(url).hostname != "images.openbeautyfacts.org":
            continue
        product = products.get(bottle_code(url))
        if not product:
            continue
        direct = "openfume-" + row["slug"]
        if direct not in by_id:
            # Scento may provide the same named version; match it using OBF's
            # independent product fields in the next loop instead of by slug.
            continue
        expected = CONCENTRATIONS.get(key(row["concentration"]))
        if expected != by_id[direct].get("concentration"):
            continue
        credit = obf_credit(product, url)
        if credit:
            bind(product, credit, direct=direct)

    for product in products.values():
        credit = obf_credit(product, product["image_front_url"])
        if credit:
            bind(product, credit)

    for item in commons:
        if item["id"] not in by_id:
            raise ValueError(f"Unknown Commons target: {item['id']}")
        candidates[item["id"]].insert(0, {k: v for k, v in item.items() if k != "id"})

    assigned = defaultdict(set)
    for bottle, options in candidates.items():
        for option in options:
            identity = ("barcode", option["sourceUrl"]) if option["source"] == "Open Beauty Facts" else photo_id(option["url"])
            assigned[identity].add(bottle)

    results = {}
    for bottle, options in sorted(candidates.items()):
        for option in options:
            identity = ("barcode", option["sourceUrl"]) if option["source"] == "Open Beauty Facts" else photo_id(option["url"])
            if len(assigned[identity]) != 1:
                continue
            if re.fullmatch(r"[a-z0-9][a-z0-9-]*", bottle) is None:
                raise ValueError(f"Unsafe photo key: {bottle}")
            item = by_id[bottle]
            results[bottle] = {
                **option,
                "name": item["name"],
                "brand": brands[item["brand"]]["name"],
                "concentration": item.get("concentration"),
            }
            break
    return results


def download(row, target):
    url = row["url"]
    if urlsplit(url).scheme != "https" or urlsplit(url).hostname not in SOURCE_HOSTS:
        raise ValueError(f"Unexpected image host: {url}")
    curl = which("curl.exe") if sys.platform == "win32" else None
    if curl and urlsplit(url).hostname in COMMONS_HOSTS:
        # Windows curl uses the operating system's trust store.
        raw = run([curl, "--fail", "--silent", "--show-error", "--max-time", "14",
                   "--max-filesize", "8000000", "--user-agent", AGENT, url],
                  capture_output=True, check=True).stdout
    else:
        with urlopen(Request(url, headers={"User-Agent": AGENT}), timeout=14) as response:
            if urlsplit(response.geturl()).hostname not in SOURCE_HOSTS:
                raise ValueError("Unexpected image redirect")
            raw = response.read(8_000_001)
    if len(raw) > 8_000_000:
        raise ValueError("Image too large for staging")
    with Image.open(BytesIO(raw)) as source:
        photo = ImageOps.exif_transpose(source)
        if min(photo.size) < 70:
            raise ValueError("Image is too small")
        photo.thumbnail((440, 440), Image.Resampling.LANCZOS)
        # Resize and encode only; do not remove or invent any image content.
        photo = photo.convert("RGBA" if "A" in photo.getbands() else "RGB")
        photo.save(target, "WEBP", quality=85, method=5)


def stage(plan_file, staging):
    staging.mkdir(parents=True, exist_ok=True)
    records = read(plan_file)

    def run(item):
        bottle, row = item
        target = staging / f"{bottle}.webp"
        receipt = target.with_suffix(".source")
        if target.exists() and receipt.exists() and receipt.read_text(encoding="utf-8") == row["url"]:
            return bottle, None
        try:
            download(row, target)
            receipt.write_text(row["url"], encoding="utf-8")
            return bottle, None
        except Exception as error:
            return bottle, str(error)

    with ThreadPoolExecutor(max_workers=4) as executor:
        failed = {bottle: error for bottle, error in executor.map(run, records.items()) if error}
    print(len(records) - len(failed), "photographs staged,", len(failed), "failed")
    if failed:
        (staging.parent / "download-errors.json").write_text(json.dumps(failed, ensure_ascii=False), encoding="utf-8")


def package(plan_file, staging, reviewed_file, output):
    records, reviewed = read(plan_file), read(reviewed_file)
    with_bottle = {"frasco", "embalagem"}
    if not reviewed or not set(reviewed.values()) <= with_bottle:
        raise ValueError("Review must explicitly classify every accepted photograph")
    assets = output / "photos"
    assets.mkdir(parents=True, exist_ok=True)
    manifest = {}
    previous = read(ASSETS / 'photos.json')['photos'] if (ASSETS / 'photos.json').exists() else {}
    for bottle, depiction in sorted(reviewed.items()):
        row = records[bottle]
        if re.fullmatch(r"[a-z0-9][a-z0-9-]*", bottle) is None:
            raise ValueError(f"Unsafe photo key: {bottle}")
        name = f"{bottle}.webp"
        if (staging / name).with_suffix(".source").read_text(encoding="utf-8") != row["url"]:
            raise ValueError(f"Staged file and source differ for {bottle}")
        image = (staging / name).read_bytes()
        (assets / name).write_bytes(image)
        manifest[bottle] = {
            k: row[k] for k in ("author", "license", "licenseUrl", "source", "sourceUrl", "url")
        } | {"file": name, "depiction": depiction}
        old = previous.get(bottle, {})
        if old.get('rightsReview') or old.get('url') != row['url']:
            manifest[bottle]['rightsReview'] = True
    (output / "photos.json").write_text(
        json.dumps({"schema": 1, "photos": manifest}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8",
    )
    print(len(manifest), "photographs packaged", dict(Counter(reviewed.values())))


if __name__ == "__main__":
    cli = ArgumentParser(description=__doc__)
    steps = cli.add_subparsers(dest="step", required=True)
    p = steps.add_parser("plan")
    for option in ("openfume-index", "obf-products", "output"):
        p.add_argument("--" + option, type=Path, required=True)
    p.add_argument("--commons", type=Path)
    p.add_argument("--catalogue", type=Path, default=ASSETS / "catalogue.json")
    s = steps.add_parser("stage")
    s.add_argument("--plan", type=Path, required=True)
    s.add_argument("--staging", type=Path, required=True)
    o = steps.add_parser("package")
    for option in ("plan", "staging", "reviewed"):
        o.add_argument("--" + option, type=Path, required=True)
    o.add_argument("--output", type=Path, default=ASSETS)
    args = cli.parse_args()
    if args.step == "plan":
        rows = plan(read(args.catalogue), read(args.openfume_index), read(args.obf_products),
                    read(args.commons) if args.commons else [])
        args.output.write_text(json.dumps(rows, ensure_ascii=False, indent=2), encoding="utf-8")
        print(len(rows), "candidate photographs", dict(Counter(r["source"] for r in rows.values())))
    elif args.step == "stage":
        stage(args.plan, args.staging)
    else:
        package(args.plan, args.staging, args.reviewed, args.output)

