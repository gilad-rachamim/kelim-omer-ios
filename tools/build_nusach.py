"""בונה את Sources/nusach.json מטקסט של ספריא, מילה במילה (בלי להקליד טקסט קודש ביד). הרצה: python -I tools/build_nusach.py"""
import json, re, urllib.parse, urllib.request
from pathlib import Path

API = "https://www.sefaria.org/api/texts/{}?context=0&commentary=0&pad=0&lang=he"


def fetch(ref):
    url = API.format(urllib.parse.quote(ref.replace(" ", "_"), safe=",_"))
    req = urllib.request.Request(url, headers={"User-Agent": "kelim-client"})
    d = json.load(urllib.request.urlopen(req, timeout=60))
    return d["he"], d["heVersionTitle"], d["heLicense"]


def plain(s):
    s = re.sub(r"<br\s*/?>", " ", s)
    s = re.sub(r"<[^>]+>", "", s)
    return re.sub(r"\s+", " ", s.replace("‏", "")).strip()


def bare(s):
    """אותיות בלבד, לזיהוי שורות (סדר הניקוד בספריא משתנה)."""
    return re.sub(r"[^א-ת ]", "", plain(s))


def metsudah(ref, key, name):
    t, version, lic = fetch(ref)
    b = next(i for i, x in enumerate(t) if bare(x).startswith("ברוך אתה"))
    first = next(i for i, x in enumerate(t) if "<br>1." in x)
    assert first == b + 1
    days, sefirot = [], []
    for n in range(1, 50):
        parts = t[first + n - 1].split("<br>")
        line = plain(parts[1])
        assert line.startswith(f"{n}. "), (n, line)
        days.append(line.split(" ", 1)[1])
        if len(parts) > 2 and parts[2].strip():
            words = plain(re.sub(r"<b>.*?</b>", "", parts[2])).split(" ")
            sefirot.append(" ".join(words[:-1]))
    note = "<small>"
    return {"id": key, "name": name, "before": [plain(x) for x in t[1:b] if not x.startswith(note)],
            "blessing": plain(t[b]), "days": days, "after": [plain(x) for x in t[first + 49:]],
            "source": f"{version} ({lic}), Sefaria"}, sefirot


def mizrach():
    t, version, lic = fetch("Siddur Edot HaMizrach, Counting of the Omer")
    b = next(i for i, x in enumerate(t) if "עַל סְפִירַת" in x and bare(x).startswith("ברוך אתה"))
    first = b + 1  # שלישיות: תאריך, ספירה, כוונה
    days = [plain(t[first + 3 * n + 1]) for n in range(49)]
    return {"id": "mizrach", "name": "עדות המזרח", "before": [plain(t[1])], "blessing": plain(t[b]), "days": days,
            "after": [plain(x) for x in t[first + 147:]], "source": f"{version} ({lic}), Sefaria"}


ashkenaz, _ = metsudah("Siddur Ashkenaz, Weekday, Maariv, Sefirat HaOmer", "ashkenaz", "אשכנז")
sfard, sefirot = metsudah("Siddur Sefard, Weekday Maariv, Sefirat HaOmer", "sfard", "ספרד")
all_ = [ashkenaz, sfard, mizrach()]
assert len(sefirot) == 49
for x in all_:
    assert len(x["days"]) == 49 and len(set(x["days"])) == 49, x["id"]
    assert all("עמר" in bare(d) and ("יום" in bare(d) or "ימים" in bare(d)) for d in x["days"]), x["id"]
out = Path(__file__).resolve().parent.parent / "Sources/nusach.json"
out.write_text(json.dumps({"sefirot": sefirot, "nusachim": all_}, ensure_ascii=False, indent=1), encoding="utf-8", newline="\n")
for x in all_:
    print(x["id"], x["blessing"], "|", x["days"][0], "|", x["days"][32], "|", x["days"][48], "|", len(x["before"]), len(x["after"]), x["source"])
print(sefirot[0], sefirot[32], sefirot[48])
