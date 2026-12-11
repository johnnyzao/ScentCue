"""Audit exact-edition photographs. Never count cartons or 3D studies as bottles."""
from argparse import ArgumentParser
import csv
from hashlib import sha256
import json
from pathlib import Path
import re
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / 'assets/catalogue'


def read(path):
    return json.loads(path.read_text(encoding='utf-8-sig'))


def audit():
    catalogue = read(ASSETS / 'catalogue.json')
    editions = {p['id']: (catalogue['brands'][p['brand']]['name'],
                           p['name'], p.get('concentration', ''))
                for p in catalogue['perfumes']}
    editions.setdefault('encre-noire', ('Lalique', 'Encre Noire', 'EDT'))
    editions.setdefault('tam-dao', ('Diptyque', 'Tam Dao', 'EDP'))
    photos = read(ASSETS / 'photos.json')['photos']
    reviewed = read(ROOT / 'tools/bottle_photo_review.json')
    if reviewed != {k: v['depiction'] for k, v in photos.items()}:
        raise ValueError('Photo review and manifest differ')
    if photos != read(ROOT.parent / 'public/data/photos.json')['photos']:
        raise ValueError('Missing public credits')
    hashes, sources = set(), set()
    for key, photo in photos.items():
        name = photo['file']
        if key not in editions or name != f'{key}.webp' or not re.fullmatch(r'[a-z0-9-]+[.]webp', name):
            raise ValueError(f'Unmatched photograph {key}')
        if not photo['author'].strip() or not photo['license'].strip():
            raise ValueError(f'No credit on {key}')
        for field in ('sourceUrl', 'url', 'licenseUrl'):
            uri = urlparse(photo[field])
            if uri.scheme != 'https' or not uri.hostname:
                raise ValueError(f'Invalid {field} on {key}')
        blob = (ASSETS / 'photos' / name).read_bytes()
        digest = sha256(blob).digest()
        if blob[8:12] != b'WEBP' or digest in hashes or photo['url'] in sources:
            raise ValueError(f'Invalid or repeated photo {key}')
        hashes.add(digest)
        sources.add(photo['url'])
    if {p.name for p in (ASSETS / 'photos').glob('*.webp')} != {p['file'] for p in photos.values()}:
        raise ValueError('Unattributed assets')
    pending = []
    bottles = 0
    for key, version in editions.items():
        photo = photos.get(key, {})
        if photo.get('depiction') == 'frasco':
            bottles += 1
            if not photo.get('rightsReview'):
                continue
            status = 'verificar direitos'
        else:
            status = 'só embalagem' if photo else 'sem foto'
        pending.append((key, *version, status, photo.get('sourceUrl', '')))
    print(f'{len(editions)} editions, {bottles} bottles, {len(photos)-bottles} packages, '
          f'{len(editions)-bottles} missing bottles, {sum(bool(p.get("rightsReview")) for p in photos.values())} rights checks')
    return pending


if __name__ == '__main__':
    cli = ArgumentParser(description=__doc__)
    cli.add_argument('--csv', type=Path, help='Create a worklist for image sourcing')
    cli.add_argument('--release', action='store_true', help='Fail if any version lacks a cleared bottle photo')
    args = cli.parse_args()
    missing = audit()
    if args.csv:
        with args.csv.open('x', encoding='utf-8-sig', newline='') as stream:
            writer = csv.writer(stream)
            writer.writerow(('id','marca','perfume','concentração','estado','fonte'))
            for row in missing:
                writer.writerow("'" + v if v.lstrip().startswith(('=', '+', '@', '-')) else v for v in row)
    if args.release and missing:
        raise SystemExit('Photography release check blocked. See --csv for outstanding editions.')
