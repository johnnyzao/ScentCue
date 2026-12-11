"""Build the bilingual support site into public/ or a clean deployment directory."""
import argparse
import gzip
import json
import re
import shutil
from html import escape
from pathlib import Path
from urllib.parse import urlsplit

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
LANGUAGES = ("pt-PT", "en")
PAGE_KEYS = ("home", "support", "privacy", "terms", "licenses", "delete")


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def origin(raw):
    url = urlsplit(raw)
    if (
        url.scheme != "https"
        or not url.hostname
        or url.username
        or url.password
        or url.path not in ("", "/")
        or url.query
        or url.fragment
        or re.fullmatch(r"[a-zA-Z0-9.-]+(?::[0-9]+)?", url.netloc) is None
    ):
        raise ValueError("backendOrigin deve ser uma origem HTTPS.")
    return f"https://{url.netloc}"


def email(raw):
    if re.fullmatch(r"[^@\s;:?#<>\"]+@[^@\s;:?#<>\"]+\.[^@\s;:?#<>\"]+", raw) is None:
        raise ValueError("supportEmail deve ser um endereço de email válido.")
    return raw


def check_config(config):
    if config.get("mode") != "production":
        if config:
            raise ValueError("Para configurar o site usa mode: production.")
        return
    for key in ("controllerName", "controllerAddress", "supportEmail", "effectiveDate", "backendOrigin", "publishableKey"):
        if not isinstance(config.get(key), str) or not config[key].strip():
            raise ValueError(f"Falta preencher {key}.")
    origin(config["backendOrigin"])
    email(config["supportEmail"])
    if not config["publishableKey"].startswith("sb_publishable_"):
        raise ValueError("Usa apenas a chave pública Supabase sb_publishable_…")
    if not re.fullmatch(r"\d{4}-\d{2}-\d{2}", config["effectiveDate"]):
        raise ValueError("effectiveDate deve ter formato AAAA-MM-DD.")
    for lang in LANGUAGES:
        for key in ("providers", "retention"):
            if not isinstance(config.get(lang, {}).get(key), str) or not config[lang][key].strip():
                raise ValueError(f"Falta preencher {lang}.{key}.")


def paragraph(text):
    return f"<p>{escape(text)}</p>"


def anchor(href, text, download=False):
    attr = " download" if download else ""
    return f'<a href="{escape(href, quote=True)}"{attr}>{escape(text)}</a>'


def section(title, content):
    return f"<section><h2>{escape(title)}</h2>{content}</section>"


def contact_link(content, config):
    contact = config.get("supportEmail")
    if contact is None:
        return paragraph(content["contactUnavailable"])
    return f"<p>{anchor('mailto:' + contact, content['contactLabel'])}</p>"


def metadata(content, config, lang, page):
    if not config:
        return ""
    labels = content["links"]
    title = labels["operator"] if page == "privacy" else labels["termsOperator"]
    info = section(
        title,
        paragraph(config["controllerName"])
        + paragraph(config["controllerAddress"])
        + paragraph(f'{labels["effective"]} {config["effectiveDate"]}'),
    )
    if page == "privacy":
        info += section(labels["provider"], paragraph(config[lang]["providers"]))
        info += section(labels["retention"], paragraph(config[lang]["retention"]))
    return info


def delete_form(form, config):
    messages = " ".join(
        f'data-{key}="{escape(form[key], quote=True)}"'
        for key in ("pending", "success", "again")
    )
    label_email, label_password, label_confirm = (
        escape(form[key]) for key in ("email", "password", "confirm")
    )
    return f"""
<section class="request">
<h2>{escape(form['heading'])}</h2>
<p id="unavailable">{escape(form['unavailable'])}</p>
<form id="delete-form" method="post" hidden {messages} data-login-error="{escape(form['loginError'], quote=True)}"
      data-backend="{escape(config.get('backendOrigin', ''), quote=True)}"
      data-key="{escape(config.get('publishableKey', ''), quote=True)}">
  <fieldset>
    <div><label for="email">{label_email}</label>
    <input id="email" type="email" autocomplete="username" required maxlength="254"></div>
    <div><label for="password">{label_password}</label>
    <input id="password" type="password" autocomplete="current-password" required maxlength="128"></div>
    <label class="confirmation"><input id="confirm" type="checkbox" required> {label_confirm}</label>
    <button type="submit">{escape(form['submit'])}</button>
  </fieldset>
</form>
<p id="request-status" tabindex="-1" role="status" aria-live="polite"></p>
</section>
"""


def body(page, content, config, lang):
    labels = content["links"]
    raw = content[page]
    common = "".join(section(title, paragraph(copy)) for title, copy in raw["sections"])
    if page == "home":
        return '<ul class="directory">' + "".join(
            f'<li>{anchor(content[key]["file"], content[key]["label"])}</li>'
            for key in PAGE_KEYS if key != "home"
        ) + "</ul>"
    if page == "privacy":
        return (
            metadata(content, config, lang, page)
            + common
            + "<p>" + anchor("https://www.cnpd.pt/", labels["privacyAuthority"]) + "</p>"
            + "<p>" + anchor(content["delete"]["file"], content["delete"]["label"]) + "</p>"
            + contact_link(content, config)
        )
    if page == "terms":
        return metadata(content, config, lang, page) + common + contact_link(content, config)
    if page == "licenses":
        return common + '<ul class="downloads">' + "".join(
            f"<li>{anchor(path, caption, download)}</li>"
            for path, caption, download in (
                ("../data/catalogue.json.gz", labels["catalogue"], True),
                ("../data/NOTICE.txt", labels["notice"], False),
                ("../data/photos.json", labels["photos"], False),
                ("../assets/newsreader-OFL.txt", "Newsreader · SIL OFL", False),
                ("../assets/manrope-OFL.txt", "Manrope · SIL OFL", False),
            )
        ) + "</ul>"
    if page == "delete":
        return (
            common
            + delete_form(content["delete"]["form"], config)
            + "<p>" + anchor(content["privacy"]["file"], content["privacy"]["label"]) + "</p>"
            + contact_link(content, config)
        )
    return common + contact_link(content, config)


def nav_link(key, page, content):
    current = ' aria-current="page"' if key == page else ""
    item = content[key]
    return f'<a href="{item["file"]}"{current}>{escape(item["label"])}</a>'


def page_html(page, all_content, config, lang):
    content = all_content[lang]
    other = "en" if lang == "pt-PT" else "pt-PT"
    alternate = f"../{other}/{all_content[other][page]['file']}"
    title = content[page]["title"]
    nav = "".join(nav_link(key, page, content) for key in PAGE_KEYS)
    preview = "" if config else f'<aside class="preview">{escape(content["preview"])}</aside>'
    noindex = "" if config else '<meta name="robots" content="noindex,nofollow">'
    script = '  <script src="../assets/delete-account.js" defer></script>' if page == "delete" else ""
    connect = origin(config["backendOrigin"]) if config and page == "delete" else "'none'"
    return f"""<!doctype html>
<html lang="{lang}">
<head>
  <meta charset="utf-8">
  <meta name="referrer" content="no-referrer">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'self'; style-src 'self'; font-src 'self'; img-src 'self'; connect-src {connect}; form-action 'none'; base-uri 'none'; object-src 'none'">
  {noindex}
  <title>{escape(title)} · Scent Cue</title>
  <link rel="icon" href="../assets/curva-day.svg" type="image/svg+xml">
  <link rel="stylesheet" href="../assets/site.css">
  <link rel="alternate" hreflang="{other}" href="{alternate}">
{script}
</head>
<body>
  <a class="skip" href="#content">{escape(content['skip'])}</a>
  <header class="masthead">
    <div class="frame masthead-row">
      <a href="index.html" class="brand"><img src="../assets/curva-day.svg" alt="" width="34" height="34"><span>Scent Cue</span></a>
      <a class="language" href="{alternate}" lang="{other}" hreflang="{other}">{all_content[other]['languageName']}</a>
    </div>
    <nav class="frame" aria-label="{escape(content['navLabel'])}">{nav}</nav>
  </header>
  <main id="content" class="frame">
    {preview}
    <article>
      <h1>{escape(title)}</h1>
      <p class="intro">{escape(content[page]['intro'])}</p>
      {body(page, content, config, lang)}
    </article>
  </main>
  <footer class="frame">{escape(content['footer'])} · Scent Cue</footer>
</body>
</html>
"""


def build(output, config):
    all_content = read_json(HERE / "site-content.json")
    for folder in (*LANGUAGES, "assets", "data"):
        (output / folder).mkdir(parents=True, exist_ok=True)
    for lang in LANGUAGES:
        for page in PAGE_KEYS:
            name = all_content[lang][page]["file"]
            (output / lang / name).write_text(
                page_html(page, all_content, config, lang), encoding="utf-8", newline="\n"
            )
    settings = "" if config else '<meta name="robots" content="noindex,nofollow">'
    (output / "index.html").write_text(f"""<!doctype html>
<html lang="pt-PT">
<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'self'; font-src 'self'; img-src 'self'; base-uri 'none'">
{settings}
<title>Scent Cue · Informação / Information</title>
<link rel="stylesheet" href="assets/site.css">
<main class="frame"><article>
<h1>Scent Cue</h1><ul class="directory">
<li><a href="pt-PT/index.html" hreflang="pt-PT">Português</a></li>
<li><a href="en/index.html" lang="en" hreflang="en">English</a></li>
</ul>
</article></main>
</html>
""", encoding="utf-8", newline="\n")
    for name in ("site.css", "delete-account.js"):
        shutil.copyfile(HERE / "site-assets" / name, output / "assets" / name)
    for name in ("newsreader.ttf", "manrope.ttf", "newsreader-OFL.txt", "manrope-OFL.txt"):
        shutil.copyfile(PROJECT / "app" / "assets" / "fonts" / name, output / "assets" / name)
    shutil.copyfile(PROJECT / "identity" / "assets" / "brand" / "scent-cue" / "curva-day.svg", output / "assets" / "curva-day.svg")
    catalogue = PROJECT / "app" / "assets" / "catalogue"
    (output / "data" / "catalogue.json.gz").write_bytes(
        gzip.compress((catalogue / "catalogue.json").read_bytes(), compresslevel=9, mtime=0)
    )
    for name in ("NOTICE.txt", "photos.json"):
        shutil.copyfile(catalogue / name, output / "data" / name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", type=Path)
    parser.add_argument("--output", type=Path, default=PROJECT / "public")
    args = parser.parse_args()
    settings = read_json(args.config) if args.config is not None else {}
    check_config(settings)
    build(args.output, settings)
