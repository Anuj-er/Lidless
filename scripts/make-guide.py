"""Build a self-contained help page from the project's user-facing Markdown."""
import base64
from html import escape
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
PAGES = {"SUPPORT.md": "Support", "PRIVACY.md": "Privacy", "TERMS.md": "Terms",
         "SECURITY.md": "Security", "../LICENSE": "License"}
REPO = "https://github.com/Anuj-er/Lidless"
anchors = set()
targets = set()


def anchor(label):
    if label in anchors:
        raise ValueError("Duplicate section " + label)
    anchors.add(label)
    return label


def link(match):
    title, href = match.groups()
    page, _, fragment = href.partition("#")
    if page in PAGES:
        href = "#" + PAGES[page].lower() + ("-" + fragment if fragment else "")
        targets.add(href[1:])
    elif page == "../README.md":
        href = REPO + "#" + fragment
    elif not href.startswith("https://"):
        raise ValueError("Unsupported guide link " + href)
    return f'<a href="{href}">{title}</a>'


def inline(text):
    text = escape(" ".join(text.split()))
    text = re.sub(r"\[([^]]+)\]\(([^)]+)\)", link, text)
    text = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", text)
    return re.sub(r"`([^`]+)`", r"<code>\1</code>", text)


def section(file, label):
    source = (ROOT / "docs" / file).read_text(encoding="utf-8")
    slug = anchor(label.lower())
    yield f'<article id="{slug}">'
    if file == "../LICENSE":
        yield "<h1>MIT license</h1><pre>" + escape(source) + "</pre>"
    else:
        # The guide uses only headings, paragraphs, numbered steps and fenced commands.
        for block in re.split(r"\n\s*\n", source.strip()):
            if block.startswith("## "):
                title = block[3:]
                name = anchor(slug + "-" + re.sub(r"[^\w -]", "", title.lower()).replace(" ", "-"))
                yield f'<h2 id="{name}">{escape(title)}</h2>'
            elif block.startswith("# "):
                yield f"<h1>{escape(block[2:])}</h1>"
            elif block.startswith("```") and block.endswith("```"):
                yield "<pre>" + escape("\n".join(block.splitlines()[1:-1])) + "</pre>"
            elif block.startswith("1. "):
                items = re.split(r"(?m)^\d+\. ", block)[1:]
                yield "<ol>" + "".join(f"<li>{inline(i)}</li>" for i in items) + "</ol>"
            else:
                yield f"<p>{inline(block)}</p>"
    yield '<a class="back" href="#top">Back to top ↑</a></article>'


def main(output):
    logo = (ROOT / "assets/logo.svg").read_bytes()
    logo = re.sub(rb"<animate\b.*?/>", b"", logo, flags=re.S)
    nav = "".join(f'<a href="#{v.lower()}">{v}</a>' for v in PAGES.values())
    body = "\n".join(line for key, label in PAGES.items() for line in section(key, label))
    if targets - anchors:
        raise ValueError(f"Broken guide links {targets - anchors}")
    template = (ROOT / "assets/guide.html").read_text(encoding="utf-8")
    html = template.replace("{{icon}}", base64.b64encode(logo).decode("ascii"))
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(html.replace("{{nav}}", nav).replace("{{body}}", body), encoding="utf-8")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
