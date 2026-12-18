#!/usr/bin/env python3
"""Generate customizing seed, ABAP sources and abapGit package for BDAP/XBRL."""
from __future__ import annotations

import csv
import json
import re
import shutil
import zipfile
import xml.etree.ElementTree as ET
from collections import defaultdict
from pathlib import Path

ROOT = Path("/home/apiccolo/workspace/Generazione xbrl e mop")
BDAP = ROOT / "bdap-xbrl"
CUST = BDAP / "customizing"
ABAP = BDAP / "abap"
CAT = BDAP / "testdata" / "catalog"
TAX = ROOT / "taxonomy-cache" / "PCI_2018-11-04" / "2018-11-04"
GIT = ROOT / "bdap-xbrl-abapgit"
SRC = GIT / "src"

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


def sheet_map(z):
    wb = ET.fromstring(z.read("xl/workbook.xml"))
    rels = ET.fromstring(z.read("xl/_rels/workbook.xml.rels"))
    rid = {rel.attrib["Id"]: rel.attrib["Target"] for rel in rels}
    out = []
    for sh in wb.findall("m:sheets/m:sheet", NS):
        t = rid[sh.attrib["{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id"]]
        if not t.startswith("xl/"):
            t = "xl/" + t.lstrip("/")
        out.append((sh.attrib["name"], t))
    return out


def load_sheet(z, path, shared):
    root = ET.fromstring(z.read(path))
    rows = {}
    maxr = 0
    for c in root.findall(".//m:c", NS):
        ref = c.attrib.get("r")
        if not ref:
            continue
        col, row = colrow(ref)
        maxr = max(maxr, row)
        t = c.attrib.get("t")
        v = c.find("m:v", NS)
        val = None
        if t == "s" and v is not None and v.text is not None:
            val = shared[int(v.text)]
        elif v is not None:
            val = v.text
        rows.setdefault(row, {})[col] = val
    return rows, maxr


def write_csv(path: Path, rows, fieldnames):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=fieldnames, delimiter=";")
        w.writeheader()
        for r in rows:
            w.writerow({k: r.get(k, "") for k in fieldnames})


def parse_calc(path: Path):
    root = ET.parse(path).getroot()
    ns = {"l": "http://www.xbrl.org/2003/linkbase"}
    arcs = []
    for link in root.findall("l:calculationLink", ns):
        locs = {}
        for loc in link.findall("l:loc", ns):
            href = loc.attrib["{http://www.w3.org/1999/xlink}href"]
            lab = loc.attrib["{http://www.w3.org/1999/xlink}label"]
            locs[lab] = href.split("#")[-1].replace("itcc-ci_", "")
        for arc in link.findall("l:calculationArc", ns):
            arcs.append(
                {
                    "parent": locs[arc.attrib["{http://www.w3.org/1999/xlink}from"]],
                    "child": locs[arc.attrib["{http://www.w3.org/1999/xlink}to"]],
                    "weight": arc.attrib.get("weight", "1"),
                    "ord": arc.attrib.get("order", "0"),
                }
            )
    return arcs


def excel_catalog():
    files = {
        "PREVBUD": ROOT / "XBRL/LAIM/2027227543112942993401PREVBUD.xlsx",
        "RENDBIL": ROOT / "XBRL/LAIM/2025227543112942993401RENDBIL.xlsx",
    }
    rows_out = []
    for doc, path in files.items():
        with zipfile.ZipFile(path) as z:
            shared = load_shared(z)
            for sname, spath in sheet_map(z):
                if sname.startswith("Linee"):
                    continue
                sheet_id = sname[:1] if sname[:1].isdigit() else sname[:10]
                rows, maxr = load_sheet(z, spath, shared)
                seq = 0
                stack = []  # (indent, seq)
                for r in range(1, maxr + 1):
                    cols = rows.get(r, {})
                    concept_raw = cols.get(1) or ""
                    label = cols.get(2) or ""
                    if not isinstance(label, str):
                        label = str(label)
                    indent = len(label) - len(label.lstrip(" "))
                    label_s = label.strip()
                    concept = ""
                    if isinstance(concept_raw, str) and concept_raw.startswith("itcc-ci_"):
                        concept = concept_raw[len("itcc-ci_") :]
                    if not label_s and not concept:
                        continue
                    seq += 1
                    while stack and stack[-1][0] >= indent:
                        stack.pop()
                    parent = stack[-1][1] if stack else 0
                    stack.append((indent, seq))
                    stmt = "CE"
                    if "Stato patrimoniale" in sname:
                        stmt = "SP"
                    elif sname.startswith("3"):
                        stmt = "RFD"
                    elif sname.startswith("4") or "Rendiconto" in sname:
                        stmt = "RFI"
                    period = "D" if stmt in ("CE", "RFD", "RFI") else "I"
                    if stmt in ("RFD", "RFI") and concept and (
                        "DisponibilitaLiquide" in concept or "InizioEsercizio" in concept
                    ):
                        period = "I"
                    rows_out.append(
                        {
                            "TAXONOMY_ID": "itcc-ci-2018-11-04",
                            "DOC_TYPE": doc,
                            "SHEET_ID": sheet_id,
                            "SEQNR": f"{seq:04d}",
                            "PARENT_SEQ": f"{parent:04d}" if parent else "",
                            "NODE_LEVEL": str(max(1, indent // 4 + 1)),
                            "XBRL_CONCEPT": concept,
                            "LABEL_IT": label_s[:140],
                            "LABEL_DE": label_s[:140],
                            "STATEMENT": stmt,
                            "PERIOD_TYPE": period,
                            "IS_LEAF": "",
                            "IS_TOTAL": "",
                            "INDENT": indent,
                        }
                    )
    return rows_out


def mark_leaves(voci, calc_parents):
    for v in voci:
        c = v["XBRL_CONCEPT"]
        if not c:
            v["IS_LEAF"] = ""
            v["IS_TOTAL"] = ""
            continue
        if c in calc_parents:
            v["IS_LEAF"] = ""
            v["IS_TOTAL"] = "X"
        else:
            v["IS_LEAF"] = "X"
            v["IS_TOTAL"] = ""


def hc21_accounts():
    path = ROOT / "XBRL/LAIM/2025_laimburg.xlsx"
    out = []
    with zipfile.ZipFile(path) as z:
        shared = load_shared(z)
        rows, maxr = load_sheet(z, sheet_map(z)[0][1], shared)
        for r in range(2, maxr + 1):
            cols = rows.get(r, {})
            text = str(cols.get(2) or "")
            if len(text) >= 10 and text[0] in "PET" and text[1].isdigit():
                acc = text.split()[0]
                out.append({"pos": str(cols.get(1) or ""), "racct": acc, "text": text})
    return out


def acdocp_accounts():
    path = ROOT / "XBRL/LAIM/Acdocp.xlsx"
    accs = set()
    with zipfile.ZipFile(path) as z:
        shared = load_shared(z)
        rows, maxr = load_sheet(z, sheet_map(z)[0][1], shared)
        header = rows[1]
        inv = {v: k for k, v in header.items()}
        for r in range(2, maxr + 1):
            accs.add(str(rows.get(r, {}).get(inv["RACCT"]) or ""))
    accs.discard("")
    return accs


# HC21 node -> XBRL leaf concept (common civilistico)
NODE_MAP = {
    "A-1A": "ValoreProduzioneRicaviVenditePrestazioni",
    "A-1B": "ValoreProduzioneRicaviVenditePrestazioni",
    "A-1C": "ValoreProduzioneRicaviVenditePrestazioni",
    "A-1D": "ValoreProduzioneRicaviVenditePrestazioni",
    "A-2": "ValoreProduzioneVariazioniRimanenzeProdottiCorsoLavorazioneSemilavoratiFiniti",
    "A-3": "ValoreProduzioneVariazioniLavoriCorsoOrdinazione",
    "A-4": "ValoreProduzioneIncrementiImmobilizzazioniLavoriInterni",
    "A-5A": "ValoreProduzioneAltriRicaviProventiAltri",
    "A-5B": "ValoreProduzioneAltriRicaviProventiContributiContoEsercizio",
    "A-5C": "ValoreProduzioneAltriRicaviProventiAltri",
    "A-5D": "ValoreProduzioneAltriRicaviProventiAltri",
    "B-6": "CostiProduzioneMateriePrimeSussidiarieConsumoMerci",
    "B-7": "CostiProduzioneServizi",
    "B-8": "CostiProduzioneGodimentoBeniTerzi",
    "B-9A": "CostiProduzionePersonaleSalariStipendi",
    "B-9B": "CostiProduzionePersonaleOneriSociali",
    "B-9C": "CostiProduzionePersonaleTrattamentoFineRapporto",
    "B-9D": "CostiProduzionePersonaleTrattamentoQuiescenzaSimili",
    "B-9E": "CostiProduzionePersonaleAltriCosti",
    "B-10A": "CostiProduzioneAmmortamentiSvalutazioniAmmortamentoImmobilizzazioniImmateriali",
    "B-10B": "CostiProduzioneAmmortamentiSvalutazioniAmmortamentoImmobilizzazioniMateriali",
    "B-10C": "CostiProduzioneAmmortamentiSvalutazioniAltreSvalutazioniImmobilizzazioni",
    "B-10D": "CostiProduzioneAmmortamentiSvalutazioniSvalutazioniCreditiCompresiAttivoCircolanteDisponibilitaLiquide",
    "B-11": "CostiProduzioneVariazioniRimanenzeMateriePrimeSussidiarieConsumoMerci",
    "B-12": "CostiProduzioneAccantonamentiRischi",
    "B-13": "CostiProduzioneAltriAccantonamenti",
    "B-14A": "CostiProduzioneOneriDiversiGestione",
    "B-14B": "CostiProduzioneOneriDiversiGestione",
    "B-14C": "CostiProduzioneOneriDiversiGestione",
    "C-16": "ProventiOneriFinanziariAltriProventiFinanziariProventiDiversiPrecedentiAltri",
    "C-17": "ProventiOneriFinanziariInteressiAltriOneriFinanziariAltri",
    "20": "ImposteRedditoEsercizioCorrentiDifferiteAnticipateImposteCorrenti",
    "BI-3": "ImmobilizzazioniImmaterialiDirittiBrevettoIndustrialeDirittiUtilizzazioneOpereIngegno",
    "BI-7": "ImmobilizzazioniImmaterialiAltre",
    "BIII-1DBIS": "ImmobilizzazioniFinanziariePartecipazioniAltreImprese",
    "CI-1": "RimanenzeMateriePrimeSussidiarieConsumo",
    "CI-2": "RimanenzeProdottiCorsoLavorazioneSemilavorati",
    "CI-3": "RimanenzeLavoriCorsoOrdinazione",
    "CI-4": "RimanenzeProdottiFinitiMerci",
    "CII-1": "CreditiVersoClientiEsigibiliEntroEsercizioSuccessivo",
    "CII-5BIS": "CreditiCreditiTributariEsigibiliEntroEsercizioSuccessivo",
    "CII-5QUAT": "CreditiVersoAltriEsigibiliEntroEsercizioSuccessivo",
    "CII-6": "CreditiVersoAltriEsigibiliEntroEsercizioSuccessivo",
    "CII-7": "CreditiVersoAltriEsigibiliEntroEsercizioSuccessivo",
    "CIV-1": "DisponibilitaLiquideDepositiBancariPostali",
    "CIV-3": "DisponibilitaLiquideDanaroValoriCassa",
    "AA-D": "AttivoRateiRisconti",
    "A-I": "PatrimonioNettoCapitale",
    "A-VII": "PatrimonioNettoUtiliPerditePortatiNuovo",
    "A-IX": "PatrimonioNettoUtilePerditaEsercizio",
    "B-1": "FondiRischiOneriTrattamentoQuiescenzaObblighiSimili",
    "PP-C": "TrattamentoFineRapportoLavoroSubordinato",
    "D-6": "DebitiAccontiEsigibiliEntroEsercizioSuccessivo",
    "D-7": "DebitiDebitiVersoFornitoriEsigibiliEntroEsercizioSuccessivo",
    "D-12": "DebitiDebitiTributariEsigibiliEntroEsercizioSuccessivo",
    "D-13": "DebitiDebitiVersoIstitutiPrevidenzaSicurezzaSocialeEsigibiliEntroEsercizioSuccessivo",
    "D-14C": "DebitiAltriDebitiEsigibiliEntroEsercizioSuccessivo",
    "D-14D": "DebitiAltriDebitiEsigibiliEntroEsercizioSuccessivo",
    "E-1": "PassivoRateiRisconti",
    "E-2": "PassivoRateiRisconti",
    "E-3": "PassivoRateiRisconti",
}

# Account overrides (Laimburg) – stored as customizing, not code
ACCOUNT_OVERRIDE = {
    # B.10.d svalutazione crediti
    "E240000200": (
        "CostiProduzioneAmmortamentiSvalutazioniSvalutazioniCreditiCompresiAttivoCircolanteDisponibilitaLiquide",
        "KEEP",
        "HC21 B-12 riclassificato in B.10.d",
    ),
    # cambi
    "E310004310": ("ProventiOneriFinanziariUtiliPerditeCambi", "NEGATE", "Perdite su cambi in 17-bis"),
    "E320004710": ("ProventiOneriFinanziariUtiliPerditeCambi", "NEGATE", "Utili su cambi in 17-bis"),
    # crediti controllante
    "P130019105": (
        "CreditiVersoControllantiEsigibiliEntroEsercizioSuccessivo",
        "KEEP",
        "Crediti verso Provincia/controllante",
    ),
    # cassa: marche in cassa; denaro in depositi (regola storica Laimburg)
    "P130062010": ("DisponibilitaLiquideDanaroValoriCassa", "KEEP", "Marche da bollo"),
    "P130062000": ("DisponibilitaLiquideDepositiBancariPostali", "KEEP", "Denaro in cassa esposto nei depositi"),
}

# BII reclass by account (gross + fondo)
BII_IMPIANTI = {
    "P120002900",
    "P120003000",
    "P220000900",
    "P220001000",
}
BII_ATTREZZ = {
    "P120003100",
    "P120003200",
    "P120003300",
    "P220001100",
    "P220001200",
    "P220001300",
}


def sign_for(concept: str, racct: str, node: str = "") -> str:
    if racct in ACCOUNT_OVERRIDE:
        return ACCOUNT_OVERRIDE[racct][1]
    concept = concept or ""
    # Credito SAP (negativo) da esporre positivo in XBRL
    negate_prefixes = (
        "ValoreProduzione",
        "ProventiOneriFinanziariAltriProventi",
        "PatrimonioNetto",
        "FondiRischi",
        "TrattamentoFineRapporto",
        "Debiti",
        "PassivoRatei",
    )
    if concept.startswith(negate_prefixes):
        return "NEGATE"
    return "KEEP"


def build_map(hc_accs, acdocp_accs):
    rows = []
    map_id = 0
    seen = set()

    def add(bukrs, racct, node, concept, sign, note, prio):
        nonlocal map_id
        key = (bukrs, racct, concept)
        if key in seen or not racct or not concept:
            return
        seen.add(key)
        map_id += 1
        rows.append(
            {
                "MAP_ID": f"{map_id:08d}",
                "BUKRS": bukrs,
                "RACCT_FROM": racct,
                "RACCT_TO": "",
                "HC21_NODE": node,
                "XBRL_VOCE": (node or "")[:20],
                "XBRL_CONCEPT": concept,
                "SIGN_RULE": sign,
                "PERIOD_TYPE": "I" if racct.startswith("P") or racct.startswith("T") else "D",
                "PRIORITY": str(prio),
                "VALID_FROM": "20000101",
                "VALID_TO": "99991231",
                "EXCEPTION_FLAG": "X" if note else "",
                "EXCEPTION_NOTE": note[:255],
            }
        )

    pos_by_acc = {a["racct"]: a["pos"] for a in hc_accs}

    for a in hc_accs:
        racct, pos = a["racct"], a["pos"]
        if racct in ACCOUNT_OVERRIDE:
            concept, sign, note = ACCOUNT_OVERRIDE[racct]
            add("LAIM", racct, pos, concept, sign, note, 1)
            continue
        if racct in BII_IMPIANTI:
            add("LAIM", racct, pos, "ImmobilizzazioniMaterialiImpiantiMacchinario", "KEEP", "Riclassifica BII impianti", 1)
            continue
        if racct in BII_ATTREZZ:
            add("LAIM", racct, pos, "ImmobilizzazioniMaterialiAttrezzatureIndustrialiCommerciali", "KEEP", "Riclassifica BII attrezzature", 1)
            continue
        if pos in ("BII-3", "BII-4"):
            add("LAIM", racct, pos, "ImmobilizzazioniMaterialiAltriBeni", "KEEP", "Riclassifica BII altri beni", 1)
            continue
        concept = NODE_MAP.get(pos)
        if concept:
            add("LAIM", racct, pos, concept, sign_for(concept, racct, pos), "", 10)

    # PREVBUD / ACDOCP accounts: reuse CE mapping if present, else node unknown -> skip (check will catch)
    mapped = {r["RACCT_FROM"] for r in rows}
    for racct in sorted(acdocp_accs):
        if racct in mapped:
            continue
        # fallback by account prefix using known PREVBUD ranges stored as customizing rows with RACCT_TO
        # leave unmapped; PREVBUD seed below adds explicit ranges as interval maps
        pass

    # Interval maps for budget accounts observed in ACDOCP (common, bukrs blank = all)
    intervals = [
        ("E120000000", "E120004300", "ValoreProduzioneRicaviVenditePrestazioni", "NEGATE", "A-1"),
        ("E130000000", "E130019300", "ValoreProduzioneAltriRicaviProventiContributiContoEsercizio", "NEGATE", "A-5B"),
        ("E210000000", "E210002699", "CostiProduzioneMateriePrimeSussidiarieConsumoMerci", "KEEP", "B-6"),
        ("E210003200", "E210013299", "CostiProduzioneServizi", "KEEP", "B-7"),
        ("E210014900", "E210016299", "CostiProduzioneGodimentoBeniTerzi", "KEEP", "B-8"),
        ("E210016300", "E210016999", "CostiProduzionePersonaleSalariStipendi", "KEEP", "B-9A"),
        ("E210017000", "E210017199", "CostiProduzionePersonaleOneriSociali", "KEEP", "B-9B"),
        ("E210017200", "E210017299", "CostiProduzionePersonaleTrattamentoFineRapporto", "KEEP", "B-9C"),
        ("E210017800", "E210018099", "CostiProduzionePersonaleAltriCosti", "KEEP", "B-9E"),
        ("E210018000", "E210018000", "CostiProduzionePersonaleAltriCosti", "KEEP", "B-9E budget"),
        ("E210021700", "E210021799", "CostiProduzioneOneriDiversiGestione", "KEEP", "B-14"),
        ("E240000700", "E240000799", "CostiProduzioneAltriAccantonamenti", "KEEP", "B-13"),
    ]
    for fr, to, concept, sign, node in intervals:
        map_id += 1
        rows.append(
            {
                "MAP_ID": f"{map_id:08d}",
                "BUKRS": "",
                "RACCT_FROM": fr,
                "RACCT_TO": to if to != fr else "",
                "HC21_NODE": node,
                "XBRL_VOCE": (node or "")[:20],
                "XBRL_CONCEPT": concept,
                "SIGN_RULE": sign,
                "PERIOD_TYPE": "D",
                "PRIORITY": "50",
                "VALID_FROM": "20000101",
                "VALID_TO": "99991231",
                "EXCEPTION_FLAG": "",
                "EXCEPTION_NOTE": "Intervallo comune PREVBUD/CE",
            }
        )
    return rows


def write_customizing():
    CUST.mkdir(parents=True, exist_ok=True)
    CAT.mkdir(parents=True, exist_ok=True)

    calc = []
    parents = set()
    for stmt, fname in [
        ("CE", "itcc-ci-cal-ce-2018-11-04.xml"),
        ("SP", "itcc-ci-cal-sp-2018-11-04.xml"),
        ("RFI", "itcc-ci-cal-rfind-2018-11-04.xml"),
        ("RFD", "itcc-ci-cal-rfdir-2018-11-04.xml"),
    ]:
        for i, arc in enumerate(parse_calc(TAX / fname), 1):
            parents.add(arc["parent"])
            calc.append(
                {
                    "TAXONOMY_ID": "itcc-ci-2018-11-04",
                    "STATEMENT": stmt,
                    "ARC_ID": f"{stmt}{i:04d}",
                    "PARENT_CONC": arc["parent"],
                    "CHILD_CONC": arc["child"],
                    "WEIGHT": arc["weight"],
                    "ARC_ORDER": arc["ord"],
                }
            )

    voci = excel_catalog()
    mark_leaves(voci, parents)
    write_csv(
        CUST / "ZBDAP_VOCE.csv",
        voci,
        [
            "TAXONOMY_ID",
            "DOC_TYPE",
            "SHEET_ID",
            "SEQNR",
            "PARENT_SEQ",
            "NODE_LEVEL",
            "XBRL_CONCEPT",
            "LABEL_IT",
            "LABEL_DE",
            "STATEMENT",
            "PERIOD_TYPE",
            "IS_LEAF",
            "IS_TOTAL",
        ],
    )
    write_csv(
        CUST / "ZBDAP_CALC.csv",
        calc,
        ["TAXONOMY_ID", "STATEMENT", "ARC_ID", "PARENT_CONC", "CHILD_CONC", "WEIGHT", "ARC_ORDER"],
    )

    hc = hc21_accounts()
    maps = build_map(hc, acdocp_accounts())
    write_csv(
        CUST / "ZBDAP_MAP.csv",
        maps,
        [
            "MAP_ID",
            "BUKRS",
            "RACCT_FROM",
            "RACCT_TO",
            "HC21_NODE",
            "XBRL_VOCE",
            "XBRL_CONCEPT",
            "SIGN_RULE",
            "PERIOD_TYPE",
            "PRIORITY",
            "VALID_FROM",
            "VALID_TO",
            "EXCEPTION_FLAG",
            "EXCEPTION_NOTE",
        ],
    )

    write_csv(
        CUST / "ZBDAP_CONF.csv",
        [
            {
                "CONF_ID": "ACTIVE",
                "TAXONOMY_ID": "itcc-ci-2018-11-04",
                "ENTRY_POINT": "itcc-ci-ese-2018-11-04.xsd",
                "NAMESPACE": "http://www.infocamere.it/itnn/fr/itcc/ci/2018-11-04",
                "NS_PREFIX": "itcc-ci",
                "ID_SCHEME": "http://www.rgs.mef.gov.it/xbrl/idente/codicebdap",
                "CURRENCY": "EUR",
                "UNIT_ID": "EUR",
                "DECIMALS": "2",
                "OMIT_ZERO": "X",
                "TOLERANCE": "0.01",
                "STATUS_DRAFT": "DRAFT",
                "STATUS_FINAL": "FINAL",
                "CTX_PREFIX": "c",
                "INST_SUFFIX": "_i",
                "DUR_SUFFIX": "_d",
                "YEAR_START": "0101",
                "YEAR_END": "1231",
                "READER_S4": "S4",
                "READER_ECC": "ECC",
                "ACTIVE_READER": "S4",
            }
        ],
        [
            "CONF_ID",
            "TAXONOMY_ID",
            "ENTRY_POINT",
            "NAMESPACE",
            "NS_PREFIX",
            "ID_SCHEME",
            "CURRENCY",
            "UNIT_ID",
            "DECIMALS",
            "OMIT_ZERO",
            "TOLERANCE",
            "STATUS_DRAFT",
            "STATUS_FINAL",
            "CTX_PREFIX",
            "INST_SUFFIX",
            "DUR_SUFFIX",
            "YEAR_START",
            "YEAR_END",
            "READER_S4",
            "READER_ECC",
            "ACTIVE_READER",
        ],
    )

    write_csv(
        CUST / "ZBDAP_DOC.csv",
        [
            {
                "DOC_TYPE": "PREVBUD",
                "FILE_SUFFIX": "PREVBUD",
                "HAS_CE": "X",
                "HAS_SP": "",
                "HAS_RF": "",
                "SOURCE_KIND": "PLAN",
            },
            {
                "DOC_TYPE": "RENDBIL",
                "FILE_SUFFIX": "RENDBIL",
                "HAS_CE": "X",
                "HAS_SP": "X",
                "HAS_RF": "X",
                "SOURCE_KIND": "ACTUAL",
            },
        ],
        ["DOC_TYPE", "FILE_SUFFIX", "HAS_CE", "HAS_SP", "HAS_RF", "SOURCE_KIND"],
    )

    write_csv(
        CUST / "ZBDAP_ENTE.csv",
        [
            {
                "BUKRS": "LAIM",
                "VALID_FROM": "20000101",
                "VALID_TO": "99991231",
                "CODICE_BDAP": "227543112942993401",
                "TAXONOMY_ID": "itcc-ci-2018-11-04",
                "ENTRY_POINT": "itcc-ci-ese-2018-11-04.xsd",
                "WBS_PATTERN": "LAIBD990001",
                "RF_METHOD": "A",
                "KUNNR_CTRL": "1594",
                "LIFNR_CTRL": "1594",
                "RLDNR_DEFAULT": "0L",
                "CATEGORY_DEFAULT": "10",
            }
        ],
        [
            "BUKRS",
            "VALID_FROM",
            "VALID_TO",
            "CODICE_BDAP",
            "TAXONOMY_ID",
            "ENTRY_POINT",
            "WBS_PATTERN",
            "RF_METHOD",
            "KUNNR_CTRL",
            "LIFNR_CTRL",
            "RLDNR_DEFAULT",
            "CATEGORY_DEFAULT",
        ],
    )

    write_csv(
        CUST / "ZBDAP_SRC.csv",
        [
            {
                "DOC_TYPE": "PREVBUD",
                "READER_ID": "S4",
                "TABLE_NAME": "ACDOCP",
                "ACCOUNT_FIELD": "RACCT",
                "AMOUNT_FIELD": "KSL",
            },
            {
                "DOC_TYPE": "RENDBIL",
                "READER_ID": "S4",
                "TABLE_NAME": "ACDOCA",
                "ACCOUNT_FIELD": "RACCT",
                "AMOUNT_FIELD": "HSL",
            },
        ],
        ["DOC_TYPE", "READER_ID", "TABLE_NAME", "ACCOUNT_FIELD", "AMOUNT_FIELD"],
    )

    filts = []
    seq = 0
    for doc, fields in [
        ("PREVBUD", [("RLDNR", "EQ", "ENTE_LEDGER"), ("RBUKRS", "EQ", "RUN_BUKRS"), ("RYEAR", "EQ", "RUN_GJAHR"), ("CATEGORY", "IN", "RUN_CAT"), ("PS_POSID", "EQ", "RUN_WBS")]),
        ("RENDBIL", [("RLDNR", "EQ", "ENTE_LEDGER"), ("RBUKRS", "EQ", "RUN_BUKRS"), ("GJAHR", "EQ", "RUN_GJAHR")]),
    ]:
        for field, opt, src in fields:
            seq += 1
            filts.append(
                {
                    "DOC_TYPE": doc,
                    "READER_ID": "S4",
                    "SEQNR": f"{seq:04d}",
                    "FIELDNAME": field,
                    "SIGN": "I",
                    "FILT_OPT": opt,
                    "VALUE_SRC": src,
                    "LOW_VALUE": "",
                    "HIGH_VALUE": "",
                }
            )
    write_csv(
        CUST / "ZBDAP_FILT.csv",
        filts,
        ["DOC_TYPE", "READER_ID", "SEQNR", "FIELDNAME", "SIGN", "FILT_OPT", "VALUE_SRC", "LOW_VALUE", "HIGH_VALUE"],
    )

    write_csv(
        CUST / "ZBDAP_CHK.csv",
        [
            {"CHECK_CODE": "XML_WELLFORMED", "SEVERITY": "E", "BLOCKING": "X", "DOC_SCOPE": "*", "DESCR": "XML ben formato"},
            {"CHECK_CODE": "SCHEMA_REF", "SEVERITY": "E", "BLOCKING": "X", "DOC_SCOPE": "*", "DESCR": "schemaRef coerente"},
            {"CHECK_CODE": "CONTEXT", "SEVERITY": "E", "BLOCKING": "X", "DOC_SCOPE": "*", "DESCR": "Contesti N/N-1"},
            {"CHECK_CODE": "CALC_LINK", "SEVERITY": "E", "BLOCKING": "X", "DOC_SCOPE": "*", "DESCR": "Quadratura calculation linkbase"},
            {"CHECK_CODE": "SP_BALANCE", "SEVERITY": "E", "BLOCKING": "X", "DOC_SCOPE": "RENDBIL", "DESCR": "Totale attivo = totale passivo"},
            {"CHECK_CODE": "CE_SP_RESULT", "SEVERITY": "E", "BLOCKING": "X", "DOC_SCOPE": "RENDBIL", "DESCR": "Utile CE = utile SP"},
            {"CHECK_CODE": "PREVBUD_BAL", "SEVERITY": "E", "BLOCKING": "X", "DOC_SCOPE": "PREVBUD", "DESCR": "Pareggio budget se richiesto"},
            {"CHECK_CODE": "UNMAPPED", "SEVERITY": "E", "BLOCKING": "X", "DOC_SCOPE": "*", "DESCR": "Conto con saldo senza mapping"},
            {"CHECK_CODE": "RF_CASH", "SEVERITY": "E", "BLOCKING": "X", "DOC_SCOPE": "RENDBIL", "DESCR": "Inizio + variazione = fine liquidita"},
            {"CHECK_CODE": "B10D_HIST", "SEVERITY": "W", "BLOCKING": "", "DOC_SCOPE": "RENDBIL", "DESCR": "Scostamento B.10.d vs storico B.12"},
            {"CHECK_CODE": "ADJ_PRESENT", "SEVERITY": "W", "BLOCKING": "", "DOC_SCOPE": "*", "DESCR": "Rettifiche manuali presenti"},
        ],
        ["CHECK_CODE", "SEVERITY", "BLOCKING", "DOC_SCOPE", "DESCR"],
    )

    write_csv(
        CUST / "ZBDAP_RULE.csv",
        [
            {
                "BUKRS": "LAIM",
                "RULE_ID": "B10D",
                "RULE_TYPE": "RECLASS",
                "PARAM_JSON": "E240000200->B10d",
                "ACTIVE": "X",
                "VALID_FROM": "20000101",
                "VALID_TO": "99991231",
            },
            {
                "BUKRS": "LAIM",
                "RULE_ID": "CLOSE",
                "RULE_TYPE": "CLOSURE",
                "PARAM_JSON": "A-IX se zero usa utile CE",
                "ACTIVE": "X",
                "VALID_FROM": "20000101",
                "VALID_TO": "99991231",
            },
            {
                "BUKRS": "LAIM",
                "RULE_ID": "RF_A",
                "RULE_TYPE": "RF_METHOD",
                "PARAM_JSON": "A",
                "ACTIVE": "X",
                "VALID_FROM": "20000101",
                "VALID_TO": "99991231",
            },
        ],
        ["BUKRS", "RULE_ID", "RULE_TYPE", "PARAM_JSON", "ACTIVE", "VALID_FROM", "VALID_TO"],
    )

    # RF formula customizing
    write_csv(
        CUST / "ZBDAP_RFF.csv",
        [
            {"BUKRS": "LAIM", "RF_METHOD": "A", "STEP_ID": "FOND", "TARGET_CONC": "FlussiFinanziariDerivantiAttivitaOperativaMetodoIndirettoAltreRettificheUtilizzoFondi", "FORMULA": "ACCRUAL-DELTA_B-DELTA_C", "SIGN_OUT": "NEGATE"},
            {"BUKRS": "LAIM", "RF_METHOD": "A", "STEP_ID": "INV", "TARGET_CONC": "FlussiFinanziariDerivantiAttivitaInvestimentoImmobilizzazioniMaterialiInvestimenti", "FORMULA": "DELTA_BII+AMM_BII", "SIGN_OUT": "NEGATE"},
            {"BUKRS": "LAIM", "RF_METHOD": "A", "STEP_ID": "TAX", "TARGET_CONC": "FlussiFinanziariDerivantiAttivitaOperativaMetodoIndirettoAltreRettificheImposteRedditoPagate", "FORMULA": "TAX_CE-DELTA_TAX_LIAB", "SIGN_OUT": "NEGATE"},
        ],
        ["BUKRS", "RF_METHOD", "STEP_ID", "TARGET_CONC", "FORMULA", "SIGN_OUT"],
    )

    meta = {
        "voci": len(voci),
        "calc": len(calc),
        "map": len(maps),
        "hc_accounts": len(hc),
    }
    (CUST / "manifest.json").write_text(json.dumps(meta, indent=2), encoding="utf-8")
    print("customizing", meta)
    return meta


if __name__ == "__main__":
    write_customizing()
