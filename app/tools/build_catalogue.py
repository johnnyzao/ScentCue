"""Build the offline catalogue from local, reusable Scento and Openfume exports."""
from argparse import ArgumentParser
from collections import Counter
import csv
from hashlib import sha256
import json
from pathlib import Path
import re
import unicodedata
from urllib.parse import quote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
SCENTO_REV = "086769ecf1add770ea6646bd4d88d39f0e7cddeb"
OPENFUME_URL = "https://stanczykwyatt.github.io/openfume"
CONCENTRATIONS = {
    "eau de parfum": "EDP", "eau de toilette": "EDT", "cologne": "EDC",
    "eau de cologne": "EDC", "extrait": "Extrait", "parfum": "Parfum",
    "perfume oil": "Óleo perfumado", "attar": "Attar", "eau fraiche": "Eau fraîche",
    "solid": "Perfume sólido", "elixir": "Elixir",
}
SEGMENTS = {
    "designer": "Designer", "niche": "Nicho", "heritage": "Casa histórica",
    "artisan": "Artesanal",
}
COUNTRIES = {
    "France": "França", "United States": "Estados Unidos", "Italy": "Itália",
    "United Kingdom": "Reino Unido", "United Arab Emirates": "Emirados Árabes Unidos",
    "Germany": "Alemanha", "Sweden": "Suécia", "Spain": "Espanha", "Japan": "Japão",
    "Switzerland": "Suíça", "India": "Índia", "Oman": "Omã",
    "Saudi Arabia": "Arábia Saudita", "Lebanon": "Líbano", "Turkey": "Turquia",
    "Netherlands": "Países Baixos", "Canada": "Canadá",
}
BRAND_ALIASES = {
    "lataffa": "lattafa", "lattafa perfumes": "lattafa", "christian dior": "dior",
    "hugo boss": "hugo boss", "paco rabanne": "rabanne", "ysl": "yves saint laurent",
    "afnan perfumes": "afnan", "creed boutique": "creed",
    "maison francis kurkdjian paris": "maison francis kurkdjian",
    "goutal": "annick goutal", "mont saint michel": "mont st michel",
    "initio": "initio parfums prives", "jovoy": "jovoy paris",
}
# Small, cited overrides independent of the source's commercial taxonomy.
BRAND_EDITS = {
    "amouage": {"arabian": True, "reference": "https://amouage.com/en-uk/pages/our-story"},
    "xerjoff": {
        "segment": "Nicho", "country": "Itália",
        "reference": "https://www.xerjoff.com/en-de/blogs/our-world/the-story-of-xerjoff",
    },
    "alkemia": {
        "segment": "Artesanal", "country": "Estados Unidos",
        "reference": "https://alkemiaperfumes.com/pages/our-story",
    },
    "mizensir": {
        "segment": "Nicho", "country": "Suíça",
        "reference": "https://www.mizensir.com/en-gb/blogs/interviews-en/alberto-morillas-mizensir-candle",
    },
    "4711": {
        "segment": "Casa histórica", "country": "Alemanha",
        "reference": "https://4711.com/en/pages/marke-und-historie",
    },
    "hey sugar fragrance co": {
        "segment": "Artesanal", "reference": "https://heysugarfragranceco.com/pages/about-us",
    },
    "sapil": {
        "arabian": True, "country": "Emirados Árabes Unidos",
        "reference": "https://in.sapil.com/pages/franchise",
    },
    "memoize london": {
        "segment": "Nicho", "country": "Reino Unido",
        "reference": "https://www.memoizeperfume.com/about-memoize/",
    },
    "morari perfumes": {
        "segment": "Artesanal", "reference": "https://morariperfumes.com/",
    },
    "parfums caron": {
        "segment": "Casa histórica", "country": "França",
        "reference": "https://www.parfumscaron.com/en/pages/120-ans-daudace",
    },
    "aaron terence hughes": {
        "segment": "Nicho", "country": "Reino Unido",
        "reference": "https://aaronterencehughes.co.uk/pages/about",
    },
    "berdoues": {
        "segment": "Casa histórica", "country": "França",
        "reference": "https://berdoues.com/pages/notre-histoire",
    },
    "bdk parfums": {
        "segment": "Nicho", "country": "França",
        "reference": "https://bdkparfums.com/en/pages/maison-bdk",
    },
    "nicolai paris": {
        "segment": "Nicho", "country": "França",
        "reference": "https://nicolaiparis.com/en/pages/our-history",
    },
    "sucreabeille": {
        "segment": "Artesanal", "country": "Estados Unidos",
        "reference": "https://sucreabeille.com/pages/getting-started",
    },
    "swiss arabian": {
        "arabian": True, "country": "Emirados Árabes Unidos",
        "reference": "https://uae.swissarabian.com/pages/our-story-1",
    },
}
LEGACY = {
    ("armaf", "club de nuit intense man", "EDP"): ("armaf", "Club de Nuit Intense Man"),
    ("hermes", "terre d hermes", "EDT"): ("terre", "Terre d’Hermès"),
    ("creed", "aventus", "EDP"): ("aventus", "Aventus"),
    ("lalique", "encre noire", "EDT"): ("encre-noire", "Encre Noire"),
    ("diptyque", "tam dao", "EDP"): ("tam-dao", "Tam Dao"),
}
NOTES = {
    "amber": "Âmbar", "ambrette": "Ambreta", "almond": "Amêndoa",
    "apple": "Maçã", "apricot": "Alperce", "bergamot": "Bergamota",
    "birch": "Bétula", "black currant": "Groselha-preta", "black pepper": "Pimenta-preta",
    "cardamom": "Cardamomo", "cedar": "Cedro", "cedarwood": "Cedro",
    "cherry": "Cereja", "cinnamon": "Canela", "coconut": "Coco",
    "coffee": "Café", "coriander": "Coentro", "fig": "Figo", "frankincense": "Olíbano",
    "ginger": "Gengibre", "grapefruit": "Toranja", "green tea": "Chá verde",
    "honey": "Mel", "incense": "Incenso", "iris": "Íris", "jasmine": "Jasmim",
    "jasmine sambac": "Jasmim sambac", "juniper": "Zimbro", "labdanum": "Ládano",
    "lavender": "Lavanda", "leather": "Couro", "lemon": "Limão", "lime": "Lima",
    "lily of the valley": "Lírio-do-vale", "mandarin": "Mandarina",
    "mint": "Hortelã", "musk": "Almíscar", "myrrh": "Mirra", "nutmeg": "Noz-moscada",
    "oakmoss": "Musgo de carvalho", "orange": "Laranja", "orange blossom": "Flor de laranjeira",
    "oud": "Oud", "peach": "Pêssego", "pear": "Pera", "peony": "Peónia",
    "pineapple": "Abacaxi", "pink pepper": "Pimenta-rosa", "plum": "Ameixa",
    "raspberry": "Framboesa", "rose": "Rosa", "saffron": "Açafrão",
    "sandalwood": "Sândalo", "sea salt": "Sal marinho", "styrax": "Estoraque",
    "tobacco": "Tabaco", "tonka": "Fava tonca", "tonka bean": "Fava tonca",
    "tuberose": "Tuberosa", "vanilla": "Baunilha", "vetiver": "Vetiver",
    "violet": "Violeta", "white musk": "Almíscar branco", "ylang ylang": "Ylang-ylang",
}
PACKS = re.compile(
    r"\b(?:recharges?|refills?|refillable|coffret|geschenkset|miniatur\w*|"
    r"discovery set|sample set|gift set|travel collection|travel kit|atomis[ez]ers?|"
    r"gift card|limited bundle|duo set|anniversary edition .+ and|tester kit)\b",
    re.I,
)
OTHER_PRODUCTS = re.compile(
    r"\b(?:body mist|perfume mist|hair (?:and body )?(?:mist|perfume)|hairdressing|"
    r"perfumed body|body serum|body lotion|body cream|body wash|"
    r"deodorants?|anti perspirant|antiperspirant|shower gel|hand cream|"
    r"eau de linge|linen spray|room spray|diffusers?|scented candles?|"
    r"toothpaste|after shave|aftershave|sunscreen|spf\s*\d+)\b",
    re.I,
)
SIZE = re.compile(
    r"\s*(?:[-–,]\s*|\(\s*)?\b\d+(?:[.,]\d+)?\s*(?:ml|fl\.?\s*oz\.?)\s*\)?\s*$",
    re.I,
)
KIND_SUFFIX = re.compile(
    r"\s*[-–·]?\s*\(?(eau de parfum|eau de toilette|eau de cologne|edp|edt|edc)\)?$",
    re.I,
)


def key(value):
    decomposed = unicodedata.normalize("NFKD", str(value or "")).casefold()
    letters = "".join(c if c.isalnum() else " " for c in decomposed if not unicodedata.combining(c))
    return " ".join(letters.split())


def brand_key(value):
    clean = key(value)
    return BRAND_ALIASES.get(clean, clean)


def norm_name(name, concentration):
    if concentration in {"EDP", "EDT", "EDC"}:
        match = KIND_SUFFIX.search(name)
        if match and CONCENTRATIONS.get(key(match[1]), match[1].upper()) == concentration:
            name = name[:match.start()].strip() or name
    return key(name)


def text_name(value):
    text = " ".join(str(value or "").split())
    return SIZE.sub("", text).strip(" -–,") or text


def labels(values):
    result = []
    for value in values or []:
        label = NOTES.get(key(value), str(value).replace("-", " ").strip())
        label = label[:1].upper() + label[1:]
        if label and label.casefold() not in {x.casefold() for x in result}:
            result.append(label)
    return result


def safe_scento_url(value):
    url = urlsplit(value)
    if url.scheme != "https" or url.hostname not in {"www.scento.com", "scento.com"}:
        raise ValueError(f"Unexpected Scento source URL: {value}")
    return value


def add_reviewed_notes(items):
    for item in items:
        if item['id'] == 'openfume-chanel-coco-mademoiselle' and item.get('concentration') == 'EDP':
            item['notes'] = ['Laranja','Jasmim','Rosa','Patchouli','Vetiver']
            item['pyramid'] = {'top':['Laranja'],'heart':['Jasmim','Rosa'],'base':['Patchouli','Vetiver']}
            item['noteSource'] = 'https://www.chanel.com/pt/perfumes/p/116420/coco-mademoiselle-eau-de-parfum-vaporizador/'


def build(scento_dir, openfume_index):
    houses_path = scento_dir / "houses.csv"
    perfumes_path = scento_dir / "perfumes.jsonl"
    houses = list(csv.DictReader(houses_path.read_text(encoding="utf-8-sig").splitlines()))
    scento = [json.loads(line) for line in perfumes_path.read_text(encoding="utf-8-sig").splitlines() if line.strip()]
    openfume = json.loads(openfume_index.read_text(encoding="utf-8-sig"))
    brands, house_aliases, records, suppressed = {}, {}, {}, Counter()

    def brand(display, official=None):
        token = brand_key(display)
        if token in house_aliases:
            return house_aliases[token]
        pk = (official["id"] if official else token.replace(" ", "-"))
        if pk in brands:
            raise ValueError(f"Brand ID collision: {pk}")
        fields = {"name": display}
        if official:
            if official["type"] in SEGMENTS:
                fields["segment"] = SEGMENTS[official["type"]]
            if official["country"]:
                fields["country"] = COUNTRIES[official["country"]]
            if official["type"] == "arabian":
                fields["arabian"] = True
        fields.update(BRAND_EDITS.get(token, {}))
        brands[pk] = fields
        house_aliases[token] = pk
        return pk

    for house in houses:
        brand(house["name"], house)

    source_house_ids = {row["id"]: house_aliases[brand_key(row["name"])] for row in houses}

    def add(row, source):
        external = source == "Openfume"
        display_brand = row["brand" if external else "house"]
        raw = str(row["name"] or "").strip()
        name = text_name(raw)
        kind = key(row["concentration"])
        concentration = CONCENTRATIONS.get(kind)
        searchable = key(raw)
        if not name or not display_brand.strip():
            suppressed["invalid"] += 1
            return
        if PACKS.search(searchable) or searchable.startswith("sample "):
            suppressed["packs_or_refills"] += 1
            return
        if OTHER_PRODUCTS.search(searchable) or kind == "body mist":
            suppressed["non_perfumes"] += 1
            return
        if external and not concentration and not row["notes"] and not row["year"]:
            suppressed["unconfirmed_type"] += 1
            return
        if external and not concentration and key(name) == key(display_brand):
            suppressed["incomplete_name"] += 1
            return
        # These are verified naming cleanups, not assumptions about concentration.
        if external and brand_key(display_brand) == "armaf":
            if key(name) == "club de nuit intense man edt men new in box":
                name = "Club de Nuit Intense Man"
            elif key(name) == "odyssey bahamas by armaf eau de parfum spray tropical collection for men":
                name = "Odyssey Bahamas"
            elif key(name) == "odyssey limoni fresh edition by armaf for":
                name = "Odyssey Limoni Fresh Edition"
        if external and key(name) == "hermes terre d hermes eau intense vetiver":
            name = "Terre d’Hermès Eau Intense Vétiver"
        b = brand(display_brand) if external else source_house_ids[row["house_id"]]
        identity = (b, norm_name(name, concentration), concentration)
        if identity in records:
            suppressed["same_version"] += 1
            return
        legacy = LEGACY.get(identity)
        pk = legacy[0] if legacy else ("openfume-" + row["slug"] if external else "scento-" + row["id"])
        rank = row.get("popularity_rank") if not external else None
        payload = {
            "id": pk, "brand": b, "name": legacy[1] if legacy else name,
            "source": source,
            "url": OPENFUME_URL + "/fragrance/" + quote(row["slug"], safe="-") + "/" if external
            else safe_scento_url(row["url"]),
        }
        if concentration:
            payload["concentration"] = concentration
        if row.get("year"):
            payload["year"] = row["year"]
        notes = labels(row["notes"])
        if notes:
            payload["notes"] = notes
        # Only Scento separates the phases; Openfume notes stay a plain list.
        pyramid = {} if external else {
            tier: labels(row[field]) for tier, field in
            (("top", "top_notes"), ("heart", "heart_notes"), ("base", "base_notes"))
        }
        if any(pyramid.values()):
            payload["pyramid"] = {tier: values for tier, values in pyramid.items() if values}
        records[identity] = (payload, rank)

    for row in sorted(scento, key=lambda x: (x.get("popularity_rank") or 10**8, x["id"])):
        add(row, "Scento")
    for row in openfume:
        add(row, "Openfume")

    known = {(house, name) for house, name, kind in records if kind}
    known.update((house, name) for house, name, _ in LEGACY)
    for identity in list(records):
        if identity[2] is None and identity[:2] in known:
            del records[identity]
            suppressed["unversioned_duplicate"] += 1
    items = [payload for payload, _ in sorted(
        records.values(), key=lambda item: (
            item[1] or 10**8, key(brands[item[0]["brand"]]["name"]), key(item[0]["name"]), item[0]["id"]
        )
    )]
    if len({item["id"] for item in items}) != len(items):
        raise ValueError("Duplicate catalogue IDs")
    add_reviewed_notes(items)
    used = {item["brand"] for item in items}
    return {
        "schema": 1,
        "version": "2026-12-11",
        "sources": {
            "Scento": {
                "revision": SCENTO_REV, "license": "CC BY 4.0", "read": len(scento),
                "perfumesSha256": sha256(perfumes_path.read_bytes()).hexdigest(),
                "housesSha256": sha256(houses_path.read_bytes()).hexdigest(),
            },
            "Openfume": {
                "index": OPENFUME_URL + "/search-index.json", "license": "ODbL 1.0",
                "read": len(openfume), "sha256": sha256(openfume_index.read_bytes()).hexdigest(),
            },
        },
        "suppressed": dict(suppressed),
        "brands": {pk: brands[pk] for pk in sorted(used)},
        "perfumes": items,
    }


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--scento-dir", type=Path, required=True)
    parser.add_argument("--openfume-index", type=Path, required=True)
    parser.add_argument("--output", type=Path, default=ROOT / "assets/catalogue/catalogue.json")
    args = parser.parse_args()
    data = build(args.scento_dir, args.openfume_index)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    print(len(data["perfumes"]), "perfumes,", len(data["brands"]), "brands")
    print(dict(Counter(row["source"] for row in data["perfumes"])))
    print(data["suppressed"])

