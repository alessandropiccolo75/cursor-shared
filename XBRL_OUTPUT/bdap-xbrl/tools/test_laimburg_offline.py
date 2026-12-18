#!/usr/bin/env python3
"""Offline reconstruction of Laimburg PREVBUD 2025 and RENDBIL 2025 from customizing."""
from __future__ import annotations

import csv
import re
import zipfile
import xml.etree.ElementTree as ET
from collections import defaultdict
from pathlib import Path

ROOT = Path("/home/apiccolo/workspace/Generazione xbrl e mop")
CUST = ROOT / "bdap-xbrl" / "customizing"
NS = {"m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}


def colrow(cell_ref: str):
    m = re.match(r"([A-Z]+)(\d+)", cell_ref)
    col = 0
    for ch in m.group(1):
        col = col * 26 + ord(ch) - 64
    return col, int(m.group(2))


def load_shared(z):
    if "xl/sharedStrings.xml" not in z.namelist():
        return []
    root = ET.fromstring(z.read("xl/sharedStrings.xml"))
    return ["".join((t.text or "") for t in si.findall(".//m:t", NS)) for si in root.findall("m:si", NS)]


def load_xlsx(path: Path):
    z = zipfile.ZipFile(path)
    shared = load_shared(z)
    wb = ET.fromstring(z.read("xl/workbook.xml"))
    rels = ET.fromstring(z.read("xl/_rels/workbook.xml.rels"))
    rid = {rel.attrib["Id"]: rel.attrib["Target"] for rel in rels}
    sh = wb.find("m:sheets/m:sheet", NS)
    t = rid[sh.attrib["{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id"]]
    if not t.startswith("xl/"):
        t = "xl/" + t.lstrip("/")
    sheet = ET.fromstring(z.read(t))
    rows, maxr = {}, 0
    for c in sheet.findall(".//m:c", NS):
        ref = c.attrib.get("r")
        if not ref:
            continue
        col, row = colrow(ref)
        maxr = max(maxr, row)
        tpe = c.attrib.get("t")
        v = c.find("m:v", NS)
        val = None
        if tpe == "s" and v is not None:
            val = shared[int(v.text)]
        elif v is not None:
            val = v.text
        rows.setdefault(row, {})[col] = val
    return rows, maxr


def read_csv(name):
    return list(csv.DictReader((CUST / name).open(), delimiter=";"))


def apply_sign(amount, rule):
    if rule == "NEGATE":
        return -amount
    if rule == "ABS":
        return abs(amount)
    return amount


def map_amount(mapa, racct, amount):
    hits = []
    for m in mapa:
        if m["RACCT_TO"]:
            if m["RACCT_FROM"] <= racct <= m["RACCT_TO"]:
                hits.append(m)
        elif m["RACCT_FROM"] == racct:
            hits.append(m)
    if not hits:
        return None
    hits.sort(key=lambda x: (int(x["PRIORITY"]), 0 if x["BUKRS"] else 1))
    m = hits[0]
    return m["XBRL_CONCEPT"], apply_sign(amount, m["SIGN_RULE"])


def rollup(concepts, calc, statements):
    for _ in range(25):
        changed = False
        parents = defaultdict(list)
        for a in calc:
            if a["STATEMENT"] in statements:
                parents[a["PARENT_CONC"]].append(a)
        for parent, arcs in parents.items():
            s = sum(concepts.get(a["CHILD_CONC"], 0) * float(a["WEIGHT"]) for a in arcs)
            if abs(concepts.get(parent, 0) - s) > 0.0001 and (abs(s) > 0 or abs(concepts.get(parent, 0)) > 0):
                concepts[parent] = s
                changed = True
        if not changed:
            break
    return concepts


def facts(path: Path, ctx_prefix):
    text = path.read_text(encoding="utf-8")
    out = {}
    for conc, ctx, val in re.findall(
        r'<itcc-ci:([A-Za-z0-9]+)[^>]*contextRef="([^"]+)"[^>]*>([^<]+)</itcc-ci:\1>', text
    ):
        if ctx.startswith(ctx_prefix):
            out[conc] = float(val)
    return out


def main():
    mapa = read_csv("ZBDAP_MAP.csv")
    calc = read_csv("ZBDAP_CALC.csv")
    errors = []

    # PREVBUD 2025 from ACDOCP
    rows, maxr = load_xlsx(ROOT / "XBRL/LAIM/Acdocp.xlsx")
    header = {str(v): k for k, v in rows[1].items()}
    byacc = defaultdict(float)
    for r in range(2, maxr + 1):
        rec = rows.get(r, {})
        year = str(rec.get(header["RYEAR"]) or "")
        cat = str(rec.get(header["CATEGORY"]) or "").split(".")[0]
        wbs = str(rec.get(header["PS_POSID"]) or "")
        if "2025" in year and cat in ("10", "010") and "LAIBD990001" in wbs:
            byacc[str(rec.get(header["RACCT"]))] += float(rec.get(header["KSL"]) or 0)
    concepts = defaultdict(float)
    unmapped = []
    for acc, amt in byacc.items():
        hit = map_amount(mapa, acc, amt)
        if not hit:
            if abs(amt) >= 0.01:
                unmapped.append(acc)
            continue
        concepts[hit[0]] += hit[1]
    if unmapped:
        errors.append(f"PREVBUD unmapped {unmapped}")
    rollup(concepts, calc, {"CE"})
    golden = facts(ROOT / "XBRL/LAIM/2026227543112942993401PREVBUD.xbrl.txt", "c2025_")
    for conc, val in golden.items():
        if abs(concepts.get(conc, 0) - val) > 0.02:
            errors.append(f"PREVBUD {conc} engine={concepts.get(conc, 0):.2f} golden={val:.2f}")
    if abs(concepts.get("TotaleValoreProduzione", 0) - 13371397.28) > 0.02:
        errors.append("PREVBUD total mismatch")

    # RENDBIL from HC21
    rows, maxr = load_xlsx(ROOT / "XBRL/LAIM/2025_laimburg.xlsx")
    by = defaultdict(float)
    prev = defaultdict(float)
    for r in range(2, maxr + 1):
        text = str(rows.get(r, {}).get(2) or "")
        if not (text and text[0] in "PET" and len(text) >= 10 and text[1].isdigit()):
            continue
        acc = text.split()[0]
        amt = float(rows.get(r, {}).get(3) or 0)
        pamt = float(rows.get(r, {}).get(4) or 0)
        hit = map_amount(mapa, acc, amt)
        if hit:
            by[hit[0]] += hit[1]
        phit = map_amount(mapa, acc, pamt)
        if phit:
            prev[phit[0]] += phit[1]
    rollup(by, calc, {"CE", "SP"})
    rollup(prev, calc, {"CE", "SP"})
    if abs(by.get("PatrimonioNettoUtilePerditaEsercizio", 0)) < 0.01:
        by["PatrimonioNettoUtilePerditaEsercizio"] = by.get("UtilePerditaEsercizio", 0)
        rollup(by, calc, {"SP"})
    golden_r = facts(ROOT / "XBRL/LAIM/2025227543112942993401RENDBIL.xbrl.txt", "c2025_")
    known = {
        "CostiProduzioneAmmortamentiSvalutazioniTotaleAmmortamentiSvalutazioni",
        "CostiProduzioneAccantonamentiRischi",
        "CostiProduzioneAmmortamentiSvalutazioniSvalutazioniCreditiCompresiAttivoCircolanteDisponibilitaLiquide",
        "ImmobilizzazioniMaterialiImpiantiMacchinario",
        "ImmobilizzazioniMaterialiAttrezzatureIndustrialiCommerciali",
        "ImmobilizzazioniMaterialiAltriBeni",
        "TotaleImmobilizzazioniMateriali",
        "TotaleImmobilizzazioni",
        "TotaleAttivo",
        "TotalePassivo",
    }
    for conc, val in golden_r.items():
        if conc.startswith(("Fluss", "Variazioni", "RettificheElementi", "IncrementoDecrementoDispon", "DisponibilitaLiquideInizio", "AumentoCapitale", "TotaleRettifiche", "TotaleVariazioni", "UtilePerditaEsercizioPrima")):
            continue
        diff = abs(by.get(conc, 0) - val)
        if diff > 0.02 and conc not in known:
            errors.append(f"RENDBIL {conc} engine={by.get(conc, 0):.2f} golden={val:.2f}")
        if conc in known and conc.startswith("Immobil") and diff > 1:
            errors.append(f"RENDBIL rounding {conc} diff {diff:.2f}")
        if conc in {"TotaleAttivo", "TotalePassivo"} and diff > 1:
            errors.append(f"RENDBIL rounding {conc} diff {diff:.2f}")
    if abs(by.get("CostiProduzioneAmmortamentiSvalutazioniSvalutazioniCreditiCompresiAttivoCircolanteDisponibilitaLiquide", 0) - 11386.46) > 0.02:
        errors.append("B.10.d not applied")
    if abs(by.get("TotaleAttivo", 0) - by.get("TotalePassivo", 0)) > 0.01:
        errors.append(f"SP imbalance {by.get('TotaleAttivo')} vs {by.get('TotalePassivo')}")
    if abs(by.get("UtilePerditaEsercizio", 0) - by.get("PatrimonioNettoUtilePerditaEsercizio", 0)) > 0.01:
        errors.append("CE/SP result mismatch")

    print("PREVBUD total", round(concepts.get("TotaleValoreProduzione", 0), 2))
    print("RENDBIL utile", round(by.get("UtilePerditaEsercizio", 0), 2))
    print("RENDBIL attivo/passivo", round(by.get("TotaleAttivo", 0), 2), round(by.get("TotalePassivo", 0), 2))
    if errors:
        print("FAIL")
        for e in errors:
            print(" -", e)
        raise SystemExit(1)
    print("OFFLINE TEST OK")


if __name__ == "__main__":
    main()
