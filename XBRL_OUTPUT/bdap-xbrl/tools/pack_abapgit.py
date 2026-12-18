#!/usr/bin/env python3
"""Build and verify an abapGit offline package for BDAP/XBRL."""
from __future__ import annotations

import csv
import hashlib
import re
import shutil
import zipfile
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path("/home/apiccolo/workspace/Generazione xbrl e mop")
BDAP = ROOT / "bdap-xbrl"
ABAP = BDAP / "abap"
CUST = BDAP / "customizing"
GIT = ROOT / "bdap-xbrl-abapgit"
SRC = GIT / "src"
ZIP_PATH = ROOT / "bdap-xbrl-abapgit.zip"

DOMAINS = {
    "ZBDAP_CODICE_ENTE": ("CHAR", 18, 0, "Codice ente BDAP"),
    "ZBDAP_TAXONOMY_ID": ("CHAR", 40, 0, "ID tassonomia"),
    "ZBDAP_ENTRY_POINT": ("CHAR", 128, 0, "Entry point XSD"),
    "ZBDAP_RF_METHOD": ("CHAR", 1, 0, "Metodo rendiconto"),
    "ZBDAP_CATEGORY": ("CHAR", 10, 0, "Categoria pianificazione"),
    "ZBDAP_CATEGORY_LIST": ("CHAR", 100, 0, "Lista categorie"),
    "ZBDAP_MAP_ID": ("CHAR", 32, 0, "ID mapping"),
    "ZBDAP_HC21_NODE": ("CHAR", 40, 0, "Nodo HC21"),
    "ZBDAP_XBRL_CONCEPT": ("CHAR", 140, 0, "Concetto XBRL"),
    "ZBDAP_XBRL_VOCE": ("CHAR", 20, 0, "Voce bilancio"),
    "ZBDAP_SIGN_RULE": ("CHAR", 10, 0, "Regola segno"),
    "ZBDAP_PERIOD_TYPE": ("CHAR", 10, 0, "Tipo periodo"),
    "ZBDAP_NOTE": ("CHAR", 255, 0, "Nota"),
    "ZBDAP_NOTE_LONG": ("STRG", 0, 0, "Nota lunga"),
    "ZBDAP_RUN_ID": ("CHAR", 32, 0, "ID elaborazione"),
    "ZBDAP_DOC_TYPE": ("CHAR", 10, 0, "Tipo documento"),
    "ZBDAP_RUN_STATUS": ("CHAR", 10, 0, "Stato elaborazione"),
    "ZBDAP_FILENAME": ("CHAR", 128, 0, "Nome file"),
    "ZBDAP_HASH": ("CHAR", 64, 0, "Hash"),
    "ZBDAP_LINE_ID": ("NUMC", 10, 0, "ID riga"),
    "ZBDAP_CONTEXT_ID": ("CHAR", 20, 0, "Context XBRL"),
    "ZBDAP_AMOUNT": ("CURR", 23, 2, "Importo"),
    "ZBDAP_CHECK_STATUS": ("CHAR", 10, 0, "Stato controllo"),
    "ZBDAP_ADJ_ID": ("CHAR", 32, 0, "ID rettifica"),
    "ZBDAP_ADJ_TYPE": ("CHAR", 20, 0, "Tipo rettifica"),
    "ZBDAP_LOG_ID": ("CHAR", 32, 0, "ID log"),
    "ZBDAP_SEVERITY": ("CHAR", 10, 0, "Severita"),
    "ZBDAP_CHECK_CODE": ("CHAR", 40, 0, "Codice controllo"),
    "ZBDAP_RULE_ID": ("CHAR", 32, 0, "ID regola"),
    "ZBDAP_RULE_TYPE": ("CHAR", 20, 0, "Tipo regola"),
    "ZBDAP_CONF_ID": ("CHAR", 10, 0, "ID configurazione"),
    "ZBDAP_NAMESPACE": ("CHAR", 128, 0, "Namespace XBRL"),
    "ZBDAP_NS_PREFIX": ("CHAR", 16, 0, "Prefisso namespace"),
    "ZBDAP_ID_SCHEME": ("CHAR", 128, 0, "Scheme identifier"),
    "ZBDAP_UNIT_ID": ("CHAR", 8, 0, "Unita XBRL"),
    "ZBDAP_DECIMALS": ("INT1", 3, 0, "Decimali"),
    "ZBDAP_CTX_PART": ("CHAR", 4, 0, "Parte context"),
    "ZBDAP_MMDD": ("CHAR", 4, 0, "Mese giorno"),
    "ZBDAP_READER_ID": ("CHAR", 4, 0, "ID reader"),
    "ZBDAP_SHEET_ID": ("CHAR", 10, 0, "ID foglio"),
    "ZBDAP_SEQNR": ("NUMC", 4, 0, "Sequenza"),
    "ZBDAP_NODE_LEVEL": ("INT1", 3, 0, "Livello nodo"),
    "ZBDAP_LABEL": ("CHAR", 140, 0, "Etichetta voce"),
    "ZBDAP_STATEMENT": ("CHAR", 3, 0, "Prospetto"),
    "ZBDAP_ARC_ID": ("CHAR", 10, 0, "ID arco calcolo"),
    "ZBDAP_WEIGHT": ("DEC", 5, 2, "Peso calcolo"),
    "ZBDAP_ARC_ORDER": ("DEC", 7, 2, "Ordine arco"),
    "ZBDAP_TABNAME": ("CHAR", 30, 0, "Nome tabella"),
    "ZBDAP_FIELDNAME": ("CHAR", 30, 0, "Nome campo"),
    "ZBDAP_SIGN_IO": ("CHAR", 1, 0, "Segno filtro"),
    "ZBDAP_FILT_OPT": ("CHAR", 2, 0, "Operatore filtro"),
    "ZBDAP_VALUE_SRC": ("CHAR", 20, 0, "Origine valore"),
    "ZBDAP_DOC_SCOPE": ("CHAR", 10, 0, "Ambito documento"),
    "ZBDAP_STEP_ID": ("CHAR", 10, 0, "Step rendiconto"),
    "ZBDAP_FORMULA": ("CHAR", 500, 0, "Formula rendiconto"),
    "ZBDAP_SOURCE_KIND": ("CHAR", 10, 0, "Tipo sorgente"),
    "ZBDAP_CHK_TYPE": ("CHAR", 16, 0, "Tipo controllo"),
    "ZBDAP_DEC_TYPE": ("CHAR", 16, 0, "Tipo decodifica"),
    "ZBDAP_DEC_KEY": ("CHAR", 32, 0, "Chiave decodifica"),
    "ZBDAP_DEC_VAL": ("CHAR", 64, 0, "Valore decodifica"),
}

# rollname -> domain or standard data element
STD = {
    "MANDT": "MANDT",
    "BUKRS": "BUKRS",
    "DATUM": "DATUM",
    "GJAHR": "GJAHR",
    "RACCT": "RACCT",
    "WAERS": "WAERS",
    "PS_POSID": "PS_POSID",
    "KUNNR": "KUNNR",
    "LIFNR": "LIFNR",
    "FINS_LEDGER": "FINS_LEDGER",
    "SYUNAME": "SYUNAME",
    "TIMESTAMPL": "TIMESTAMPL",
    "BOOLE_D": "BOOLE_D",
    "BELNR": "BELNR",
    "INT4": "INT4",
    "ABAP_BOOL": "BOOLE_D",
}

TABLES = {
    "ZBDAP_CONF": ("C", "BDAP XBRL - Configurazione globale", [
        ("MANDT", "MANDT", True), ("CONF_ID", "ZBDAP_CONF_ID", True),
        ("TAXONOMY_ID", "ZBDAP_TAXONOMY_ID", False), ("ENTRY_POINT", "ZBDAP_ENTRY_POINT", False),
        ("NAMESPACE", "ZBDAP_NAMESPACE", False), ("NS_PREFIX", "ZBDAP_NS_PREFIX", False),
        ("ID_SCHEME", "ZBDAP_ID_SCHEME", False), ("CURRENCY", "WAERS", False),
        ("UNIT_ID", "ZBDAP_UNIT_ID", False), ("DECIMALS", "ZBDAP_DECIMALS", False),
        ("OMIT_ZERO", "BOOLE_D", False), ("TOLERANCE", "ZBDAP_AMOUNT", False),
        ("STATUS_DRAFT", "ZBDAP_RUN_STATUS", False), ("STATUS_FINAL", "ZBDAP_RUN_STATUS", False),
        ("CTX_PREFIX", "ZBDAP_CTX_PART", False), ("INST_SUFFIX", "ZBDAP_CTX_PART", False),
        ("DUR_SUFFIX", "ZBDAP_CTX_PART", False), ("YEAR_START", "ZBDAP_MMDD", False),
        ("YEAR_END", "ZBDAP_MMDD", False), ("READER_S4", "ZBDAP_READER_ID", False),
        ("READER_ECC", "ZBDAP_READER_ID", False), ("ACTIVE_READER", "ZBDAP_READER_ID", False),
        ("IS_ACTIVE", "BOOLE_D", False),
    ]),
    "ZBDAP_DOC": ("C", "BDAP XBRL - Tipi documento", [
        ("MANDT", "MANDT", True), ("DOC_TYPE", "ZBDAP_DOC_TYPE", True),
        ("FILE_SUFFIX", "ZBDAP_DOC_TYPE", False), ("HAS_CE", "BOOLE_D", False),
        ("HAS_SP", "BOOLE_D", False), ("HAS_RF", "BOOLE_D", False),
        ("SOURCE_KIND", "ZBDAP_SOURCE_KIND", False),
    ]),
    "ZBDAP_ENTE": ("C", "BDAP XBRL - Configurazione ente", [
        ("MANDT", "MANDT", True), ("BUKRS", "BUKRS", True), ("VALID_FROM", "DATUM", True),
        ("VALID_TO", "DATUM", False), ("CODICE_BDAP", "ZBDAP_CODICE_ENTE", False),
        ("TAXONOMY_ID", "ZBDAP_TAXONOMY_ID", False), ("ENTRY_POINT", "ZBDAP_ENTRY_POINT", False),
        ("WBS_PATTERN", "PS_POSID", False), ("RF_METHOD", "ZBDAP_RF_METHOD", False),
        ("KUNNR_CTRL", "KUNNR", False), ("LIFNR_CTRL", "LIFNR", False),
        ("RLDNR_DEFAULT", "FINS_LEDGER", False), ("CATEGORY_DEFAULT", "ZBDAP_CATEGORY", False),
        ("CREATED_BY", "SYUNAME", False), ("CREATED_ON", "TIMESTAMPL", False),
        ("CHANGED_BY", "SYUNAME", False), ("CHANGED_ON", "TIMESTAMPL", False),
    ]),
    "ZBDAP_VOCE": ("C", "BDAP XBRL - Catalogo voci", [
        ("MANDT", "MANDT", True), ("TAXONOMY_ID", "ZBDAP_TAXONOMY_ID", True),
        ("DOC_TYPE", "ZBDAP_DOC_TYPE", True), ("SHEET_ID", "ZBDAP_SHEET_ID", True),
        ("SEQNR", "ZBDAP_SEQNR", True), ("PARENT_SEQ", "ZBDAP_SEQNR", False),
        ("NODE_LEVEL", "ZBDAP_NODE_LEVEL", False), ("XBRL_CONCEPT", "ZBDAP_XBRL_CONCEPT", False),
        ("LABEL_IT", "ZBDAP_LABEL", False), ("LABEL_DE", "ZBDAP_LABEL", False),
        ("STATEMENT", "ZBDAP_STATEMENT", False), ("PERIOD_TYPE", "ZBDAP_PERIOD_TYPE", False),
        ("IS_LEAF", "BOOLE_D", False), ("IS_TOTAL", "BOOLE_D", False),
    ]),
    "ZBDAP_CALC": ("C", "BDAP XBRL - Calculation linkbase", [
        ("MANDT", "MANDT", True), ("TAXONOMY_ID", "ZBDAP_TAXONOMY_ID", True),
        ("STATEMENT", "ZBDAP_STATEMENT", True), ("ARC_ID", "ZBDAP_ARC_ID", True),
        ("PARENT_CONC", "ZBDAP_XBRL_CONCEPT", False), ("CHILD_CONC", "ZBDAP_XBRL_CONCEPT", False),
        ("WEIGHT", "ZBDAP_WEIGHT", False), ("ARC_ORDER", "ZBDAP_ARC_ORDER", False),
    ]),
    "ZBDAP_MAP": ("C", "BDAP XBRL - Mapping contabile", [
        ("MANDT", "MANDT", True), ("MAP_ID", "ZBDAP_MAP_ID", True), ("RACCT_FROM", "RACCT", True),
        ("BUKRS", "BUKRS", False), ("RACCT_TO", "RACCT", False), ("HC21_NODE", "ZBDAP_HC21_NODE", False),
        ("XBRL_CONCEPT", "ZBDAP_XBRL_CONCEPT", False), ("XBRL_VOCE", "ZBDAP_XBRL_VOCE", False),
        ("SIGN_RULE", "ZBDAP_SIGN_RULE", False), ("PERIOD_TYPE", "ZBDAP_PERIOD_TYPE", False),
        ("PRIORITY", "INT4", False), ("VALID_FROM", "DATUM", False), ("VALID_TO", "DATUM", False),
        ("EXCEPTION_FLAG", "BOOLE_D", False), ("EXCEPTION_NOTE", "ZBDAP_NOTE", False),
    ]),
    "ZBDAP_SRC": ("C", "BDAP XBRL - Sorgenti dati", [
        ("MANDT", "MANDT", True), ("DOC_TYPE", "ZBDAP_DOC_TYPE", True), ("READER_ID", "ZBDAP_READER_ID", True),
        ("TABLE_NAME", "ZBDAP_TABNAME", False), ("ACCOUNT_FIELD", "ZBDAP_FIELDNAME", False),
        ("AMOUNT_FIELD", "ZBDAP_FIELDNAME", False),
    ]),
    "ZBDAP_FILT": ("C", "BDAP XBRL - Filtri lettura", [
        ("MANDT", "MANDT", True), ("DOC_TYPE", "ZBDAP_DOC_TYPE", True),
        ("READER_ID", "ZBDAP_READER_ID", True), ("SEQNR", "ZBDAP_SEQNR", True),
        ("FIELDNAME", "ZBDAP_FIELDNAME", False), ("SIGN", "ZBDAP_SIGN_IO", False),
        ("FILT_OPT", "ZBDAP_FILT_OPT", False), ("VALUE_SRC", "ZBDAP_VALUE_SRC", False),
        ("LOW_VALUE", "ZBDAP_NOTE", False), ("HIGH_VALUE", "ZBDAP_NOTE", False),
    ]),
    "ZBDAP_CHK": ("C", "BDAP XBRL - Catalogo controlli", [
        ("MANDT", "MANDT", True), ("CHECK_CODE", "ZBDAP_CHECK_CODE", True),
        ("SEVERITY", "ZBDAP_SEVERITY", False), ("BLOCKING", "BOOLE_D", False),
        ("DOC_SCOPE", "ZBDAP_DOC_SCOPE", False), ("DESCR", "ZBDAP_NOTE", False),
        ("CHK_TYPE", "ZBDAP_CHK_TYPE", False), ("CONC1", "ZBDAP_XBRL_CONCEPT", False),
        ("CONC2", "ZBDAP_XBRL_CONCEPT", False), ("CONC3", "ZBDAP_XBRL_CONCEPT", False),
    ]),
    "ZBDAP_RULE": ("C", "BDAP XBRL - Regole ente", [
        ("MANDT", "MANDT", True), ("BUKRS", "BUKRS", True), ("RULE_ID", "ZBDAP_RULE_ID", True),
        ("RULE_TYPE", "ZBDAP_RULE_TYPE", False), ("PARAM_JSON", "ZBDAP_NOTE_LONG", False),
        ("ACTIVE", "BOOLE_D", False), ("VALID_FROM", "DATUM", False), ("VALID_TO", "DATUM", False),
    ]),
    "ZBDAP_RFF": ("C", "BDAP XBRL - Formule rendiconto", [
        ("MANDT", "MANDT", True), ("BUKRS", "BUKRS", True), ("RF_METHOD", "ZBDAP_RF_METHOD", True),
        ("STEP_ID", "ZBDAP_STEP_ID", True), ("TARGET_CONC", "ZBDAP_XBRL_CONCEPT", False),
        ("FORMULA", "ZBDAP_FORMULA", False), ("SIGN_OUT", "ZBDAP_SIGN_RULE", False),
    ]),
    "ZBDAP_DEC": ("C", "BDAP XBRL - Decodifica", [
        ("MANDT", "MANDT", True), ("DEC_TYPE", "ZBDAP_DEC_TYPE", True), ("DEC_KEY", "ZBDAP_DEC_KEY", True),
        ("DEC_VAL", "ZBDAP_DEC_VAL", False), ("DESCR", "ZBDAP_NOTE", False),
    ]),
    "ZBDAP_RUN": ("A", "BDAP XBRL - Elaborazione", [
        ("MANDT", "MANDT", True), ("RUN_ID", "ZBDAP_RUN_ID", True),
        ("BUKRS", "BUKRS", False), ("GJAHR", "GJAHR", False), ("DOC_TYPE", "ZBDAP_DOC_TYPE", False),
        ("STATUS", "ZBDAP_RUN_STATUS", False), ("TAXONOMY_ID", "ZBDAP_TAXONOMY_ID", False),
        ("CODICE_BDAP", "ZBDAP_CODICE_ENTE", False), ("CATEGORIES", "ZBDAP_CATEGORY_LIST", False),
        ("WBS_PATTERN", "PS_POSID", False), ("RF_METHOD", "ZBDAP_RF_METHOD", False),
        ("VERSION_NO", "INT4", False), ("FILE_NAME", "ZBDAP_FILENAME", False),
        ("FILE_HASH", "ZBDAP_HASH", False), ("FINALIZED_BY", "SYUNAME", False),
        ("FINALIZED_ON", "TIMESTAMPL", False), ("CREATED_BY", "SYUNAME", False),
        ("CREATED_ON", "TIMESTAMPL", False), ("CHANGED_BY", "SYUNAME", False),
        ("CHANGED_ON", "TIMESTAMPL", False),
    ]),
    "ZBDAP_VALUE": ("A", "BDAP XBRL - Valori elaborazione", [
        ("MANDT", "MANDT", True), ("RUN_ID", "ZBDAP_RUN_ID", True), ("LINE_ID", "ZBDAP_LINE_ID", True),
        ("XBRL_CONCEPT", "ZBDAP_XBRL_CONCEPT", False), ("XBRL_VOCE", "ZBDAP_XBRL_VOCE", False),
        ("CONTEXT_ID", "ZBDAP_CONTEXT_ID", False), ("PERIOD_TYPE", "ZBDAP_PERIOD_TYPE", False),
        ("AMOUNT_SAP", "ZBDAP_AMOUNT", False), ("AMOUNT_ADJ", "ZBDAP_AMOUNT", False),
        ("AMOUNT_FINAL", "ZBDAP_AMOUNT", False), ("AMOUNT_COMP", "ZBDAP_AMOUNT", False),
        ("IS_LEAF", "BOOLE_D", False), ("IS_TOTAL", "BOOLE_D", False),
        ("CHECK_STATUS", "ZBDAP_CHECK_STATUS", False), ("RACCT", "RACCT", False),
        ("SHEET_ID", "ZBDAP_SHEET_ID", False), ("SEQNR", "ZBDAP_SEQNR", False),
        ("PARENT_SEQ", "ZBDAP_SEQNR", False), ("LABEL", "ZBDAP_LABEL", False),
    ]),
    "ZBDAP_ADJUST": ("A", "BDAP XBRL - Rettifiche", [
        ("MANDT", "MANDT", True), ("RUN_ID", "ZBDAP_RUN_ID", True), ("ADJ_ID", "ZBDAP_ADJ_ID", True),
        ("XBRL_VOCE", "ZBDAP_XBRL_VOCE", False), ("XBRL_CONCEPT", "ZBDAP_XBRL_CONCEPT", False),
        ("AMOUNT", "ZBDAP_AMOUNT", False), ("ADJ_TYPE", "ZBDAP_ADJ_TYPE", False),
        ("MOTIVATION", "ZBDAP_NOTE", False), ("DOC_REF", "BELNR", False),
        ("CREATED_BY", "SYUNAME", False), ("CREATED_ON", "TIMESTAMPL", False),
    ]),
    "ZBDAP_LOG": ("A", "BDAP XBRL - Log controlli", [
        ("MANDT", "MANDT", True), ("RUN_ID", "ZBDAP_RUN_ID", True), ("LOG_ID", "ZBDAP_LOG_ID", True),
        ("SEVERITY", "ZBDAP_SEVERITY", False), ("CHECK_CODE", "ZBDAP_CHECK_CODE", False),
        ("MESSAGE_TEXT", "ZBDAP_NOTE", False), ("XBRL_VOCE", "ZBDAP_XBRL_VOCE", False),
        ("BLOCKING", "BOOLE_D", False), ("CREATED_ON", "TIMESTAMPL", False),
    ]),
}

CLASSES = {
    "ZCL_BDAP_XBRL": ("BDAP XBRL Orchestrator", "0", ABAP / "classes/zcl_bdap_xbrl.clas.abap"),
    "ZCL_BDAP_XBRL_CUST": ("BDAP XBRL Customizing", "0", ABAP / "classes/zcl_bdap_xbrl_cust.clas.abap"),
    "ZCL_BDAP_XBRL_READER_S4": ("BDAP XBRL Reader S4", "0", ABAP / "classes/zcl_bdap_xbrl_reader_s4.clas.abap"),
    "ZCL_BDAP_XBRL_READER_ECC": ("BDAP XBRL Reader ECC", "0", ABAP / "classes/zcl_bdap_xbrl_reader_ecc.clas.abap"),
    "ZCL_BDAP_XBRL_MAPPING": ("BDAP XBRL Mapping", "0", ABAP / "classes/zcl_bdap_xbrl_mapping.clas.abap"),
    "ZCL_BDAP_XBRL_CALC": ("BDAP XBRL Calculation", "0", ABAP / "classes/zcl_bdap_xbrl_calc.clas.abap"),
    "ZCL_BDAP_XBRL_RF": ("BDAP XBRL Cashflow", "0", ABAP / "classes/zcl_bdap_xbrl_rf.clas.abap"),
    "ZCL_BDAP_XBRL_CHECK": ("BDAP XBRL Checks", "0", ABAP / "classes/zcl_bdap_xbrl_check.clas.abap"),
    "ZCL_BDAP_XBRL_XML": ("BDAP XBRL XML", "0", ABAP / "classes/zcl_bdap_xbrl_xml.clas.abap"),
    "ZCL_BDAP_XBRL_STORE": ("BDAP XBRL Store", "0", ABAP / "classes/zcl_bdap_xbrl_store.clas.abap"),
    "ZCL_BDAP_XBRL_ADJUST": ("BDAP XBRL Adjust", "0", ABAP / "classes/zcl_bdap_xbrl_adjust.clas.abap"),
    "ZCX_BDAP_XBRL": ("BDAP XBRL Exception", "40", ABAP / "classes/zcx_bdap_xbrl.clas.abap"),
}

MESSAGES = [
    ("001", "Nessun dato sorgente trovato", "Keine Quelldaten gefunden"),
    ("002", "Configurazione ente non trovata", "Buchungskreis-Konfiguration nicht gefunden"),
    ("003", "Controlli bloccanti non superati", "Sperrende Pruefungen fehlgeschlagen"),
    ("004", "Errore di persistenza", "Persistenzfehler"),
    ("005", "Elaborazione non trovata", "Verarbeitung nicht gefunden"),
    ("006", "Elaborazione bloccata da altro utente", "Verarbeitung durch anderen Benutzer gesperrt"),
    ("007", "Motivazione rettifica obbligatoria", "Begruendung der Korrektur erforderlich"),
    ("008", "Generazione ZIP non riuscita", "ZIP-Erzeugung fehlgeschlagen"),
    ("009", "Customizing mancante o incompleto", "Customizing fehlt oder unvollstaendig"),
    ("010", "File generato: &1", "Datei erzeugt: &1"),
    ("011", "Bozza salvata: &1", "Entwurf gespeichert: &1"),
    ("012", "Tipo documento non trovato", "Belegart nicht gefunden"),
    ("013", "Rettifica ammessa solo su foglia", "Korrektur nur auf Blatt erlaubt"),
    ("014", "Elaborazione gia finalizzata", "Verarbeitung bereits finalisiert"),
]


def write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text.replace("\r\n", "\n"), encoding="utf-8")


def xml_head(serializer: str) -> str:
    return (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        f'<abapGit version="v1.0.0" serializer="{serializer}" serializer_version="v1.0.0">\n'
        ' <asx:abap xmlns:asx="http://www.sap.com/abapxml" version="1.0">\n'
        "  <asx:values>\n"
    )


def xml_tail() -> str:
    return "  </asx:values>\n </asx:abap>\n</abapGit>\n"


def pad_len(n: int) -> str:
    return f"{n:04d}"


def gen_doma(name: str) -> str:
    dtype, leng, dec, text = DOMAINS[name]
    out = leng if dtype != "STRG" else 0
    return (
        xml_head("LCL_OBJECT_DOMA")
        + "   <DD01V>\n"
        + f"    <DOMNAME>{name}</DOMNAME>\n"
        + "    <DDLANGUAGE>I</DDLANGUAGE>\n"
        + f"    <DATATYPE>{dtype}</DATATYPE>\n"
        + f"    <LENG>{pad_len(leng)}</LENG>\n"
        + f"    <OUTPUTLEN>{pad_len(out if dtype != 'CURR' else leng)}</OUTPUTLEN>\n"
        + f"    <DECIMALS>{pad_len(dec)}</DECIMALS>\n"
        + f"    <DDTEXT>{escape(text)}</DDTEXT>\n"
        + "   </DD01V>\n"
        + xml_tail()
    )


def gen_dtel(name: str) -> str:
    text = DOMAINS[name][3]
    short = text[:10]
    med = text[:20]
    long = text[:40]
    return (
        xml_head("LCL_OBJECT_DTEL")
        + "   <DD04V>\n"
        + f"    <ROLLNAME>{name}</ROLLNAME>\n"
        + "    <DDLANGUAGE>I</DDLANGUAGE>\n"
        + f"    <DOMNAME>{name}</DOMNAME>\n"
        + "    <HEADLEN>55</HEADLEN>\n"
        + "    <SCRLEN1>10</SCRLEN1>\n"
        + "    <SCRLEN2>20</SCRLEN2>\n"
        + "    <SCRLEN3>40</SCRLEN3>\n"
        + f"    <DDTEXT>{escape(text)}</DDTEXT>\n"
        + f"    <REPTEXT>{escape(long)}</REPTEXT>\n"
        + f"    <SCRTEXT_S>{escape(short)}</SCRTEXT_S>\n"
        + f"    <SCRTEXT_M>{escape(med)}</SCRTEXT_M>\n"
        + f"    <SCRTEXT_L>{escape(long)}</SCRTEXT_L>\n"
        + "   </DD04V>\n"
        + "   <I18N_LANGS>\n    <LANGU>D</LANGU>\n   </I18N_LANGS>\n"
        + "   <DD04_TEXTS>\n    <item>\n"
        + "     <DDLANGUAGE>D</DDLANGUAGE>\n"
        + f"     <DDTEXT>{escape(text)}</DDTEXT>\n"
        + f"     <REPTEXT>{escape(long)}</REPTEXT>\n"
        + f"     <SCRTEXT_S>{escape(short)}</SCRTEXT_S>\n"
        + f"     <SCRTEXT_M>{escape(med)}</SCRTEXT_M>\n"
        + f"     <SCRTEXT_L>{escape(long)}</SCRTEXT_L>\n"
        + "    </item>\n   </DD04_TEXTS>\n"
        + xml_tail()
    )


def gen_tabl(name: str) -> str:
    delivery, text, fields = TABLES[name]
    parts = [
        xml_head("LCL_OBJECT_TABL"),
        "   <DD02V>\n",
        f"    <TABNAME>{name}</TABNAME>\n",
        "    <DDLANGUAGE>I</DDLANGUAGE>\n",
        "    <TABCLASS>TRANSP</TABCLASS>\n",
        "    <CLIDEP>X</CLIDEP>\n",
        f"    <DDTEXT>{escape(text)}</DDTEXT>\n",
        "    <MAINFLAG>X</MAINFLAG>\n",
        f"    <CONTFLAG>{delivery}</CONTFLAG>\n",
        "    <EXCLASS>1</EXCLASS>\n",
        "   </DD02V>\n",
        "   <DD09L>\n",
        f"    <TABNAME>{name}</TABNAME>\n",
        "    <AS4LOCAL>A</AS4LOCAL>\n",
        "    <TABKAT>0</TABKAT>\n",
        "    <TABART>APPL0</TABART>\n",
        "    <BUFALLOW>N</BUFALLOW>\n",
        "   </DD09L>\n",
        "   <DD03P_TABLE>\n",
    ]
    for field, roll, key in fields:
        parts.append("    <DD03P>\n")
        parts.append(f"     <FIELDNAME>{field}</FIELDNAME>\n")
        parts.append(f"     <KEYFLAG>{'X' if key else ''}</KEYFLAG>\n")
        parts.append(f"     <ROLLNAME>{roll}</ROLLNAME>\n")
        parts.append("     <ADMINFIELD>0</ADMINFIELD>\n")
        parts.append(f"     <NOTNULL>{'X' if key else ''}</NOTNULL>\n")
        parts.append("     <COMPTYPE>E</COMPTYPE>\n")
        parts.append("    </DD03P>\n")
    parts.append("   </DD03P_TABLE>\n")
    parts.append(xml_tail())
    return "".join(parts)


def gen_clas(name: str, desc: str, category: str) -> str:
    return (
        xml_head("LCL_OBJECT_CLAS")
        + "   <VSEOCLASS>\n"
        + f"    <CLSNAME>{name}</CLSNAME>\n"
        + "    <LANGU>I</LANGU>\n"
        + f"    <DESCRIPT>{escape(desc)}</DESCRIPT>\n"
        + "    <STATE>1</STATE>\n"
        + "    <CLSCCINCL>X</CLSCCINCL>\n"
        + "    <FIXPT>X</FIXPT>\n"
        + "    <UNICODE>X</UNICODE>\n"
        + f"    <CATEGORY>{category}</CATEGORY>\n"
        + "    <EXPOSURE>2</EXPOSURE>\n"
        + "    <FINAL>X</FINAL>\n"
        + "   </VSEOCLASS>\n"
        + xml_tail()
    )


def gen_intf() -> str:
    return (
        xml_head("LCL_OBJECT_INTF")
        + "   <VSEOINTERF>\n"
        + "    <CLSNAME>ZIF_BDAP_XBRL_READER</CLSNAME>\n"
        + "    <LANGU>I</LANGU>\n"
        + "    <DESCRIPT>BDAP XBRL Reader interface</DESCRIPT>\n"
        + "    <EXPOSURE>2</EXPOSURE>\n"
        + "    <STATE>1</STATE>\n"
        + "    <UNICODE>X</UNICODE>\n"
        + "   </VSEOINTERF>\n"
        + xml_tail()
    )


def gen_msag() -> str:
    parts = [
        xml_head("LCL_OBJECT_MSAG"),
        "   <T100A>\n    <ARBGB>ZBDAP_XBRL</ARBGB>\n    <MASTERLANG>I</MASTERLANG>\n    <STEXT>BDAP XBRL Messages</STEXT>\n   </T100A>\n",
        "   <T100>\n",
    ]
    for lang, idx in (("I", 1), ("D", 2)):
        for msg in MESSAGES:
            parts.append("    <T100>\n")
            parts.append(f"     <SPRSL>{lang}</SPRSL>\n")
            parts.append("     <ARBGB>ZBDAP_XBRL</ARBGB>\n")
            parts.append(f"     <MSGNR>{msg[0]}</MSGNR>\n")
            parts.append(f"     <TEXT>{escape(msg[idx])}</TEXT>\n")
            parts.append("    </T100>\n")
    parts.append("   </T100>\n")
    parts.append(xml_tail())
    return "".join(parts)


def gen_prog(name: str, desc: str) -> str:
    return (
        xml_head("LCL_OBJECT_PROG")
        + "   <PROGDIR>\n"
        + f"    <NAME>{name}</NAME>\n"
        + "    <SUBC>1</SUBC>\n"
        + "    <RLOAD>I</RLOAD>\n"
        + "    <FIXPT>X</FIXPT>\n"
        + "    <UCCHECK>X</UCCHECK>\n"
        + "   </PROGDIR>\n"
        + "   <TPOOL>\n"
        + "    <item>\n     <ID>R</ID>\n"
        + f"     <ENTRY>{escape(desc)}</ENTRY>\n"
        + f"     <LENGTH>{len(desc):03d}</LENGTH>\n"
        + "    </item>\n"
        + "   </TPOOL>\n"
        + xml_tail()
    )


def gen_tran() -> str:
    return (
        xml_head("LCL_OBJECT_TRAN")
        + "   <TSTC>\n    <TCODE>ZBDAP_XBRL</TCODE>\n    <PGMNA>ZBDAP_XBRL_GUI</PGMNA>\n    <DYPNO>1000</DYPNO>\n   </TSTC>\n"
        + "   <TSTCC>\n    <TCODE>ZBDAP_XBRL</TCODE>\n   </TSTCC>\n"
        + "   <TSTCT>\n    <TCODE>ZBDAP_XBRL</TCODE>\n    <SPRSL>I</SPRSL>\n    <TTEXT>BDAP XBRL Generation</TTEXT>\n   </TSTCT>\n"
        + xml_tail()
    )


def gen_devc() -> str:
    return (
        xml_head("LCL_OBJECT_DEVC")
        + "   <DEVC>\n    <CTEXT>BDAP XBRL Generation</CTEXT>\n    <COMP_POSID>BC</COMP_POSID>\n   </DEVC>\n"
        + xml_tail()
    )


def build() -> None:
    if GIT.exists():
        shutil.rmtree(GIT)
    SRC.mkdir(parents=True)
    write(
        GIT / ".abapgit.xml",
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<asx:abap xmlns:asx="http://www.sap.com/abapxml" version="1.0">\n'
        " <asx:values>\n  <DATA>\n"
        "   <MASTER_LANGUAGE>I</MASTER_LANGUAGE>\n"
        "   <STARTING_FOLDER>/src/</STARTING_FOLDER>\n"
        "   <FOLDER_LOGIC>PREFIX</FOLDER_LOGIC>\n"
        "  </DATA>\n </asx:values>\n</asx:abap>\n",
    )
    write(SRC / "zbdap_xbrl.devc.xml", gen_devc())
    for doma in DOMAINS:
        write(SRC / f"{doma.lower()}.doma.xml", gen_doma(doma))
        write(SRC / f"{doma.lower()}.dtel.xml", gen_dtel(doma))
    for tabl in TABLES:
        write(SRC / f"{tabl.lower()}.tabl.xml", gen_tabl(tabl))
    write(SRC / "zif_bdap_xbrl_reader.intf.abap", (ABAP / "classes/zif_bdap_xbrl_reader.intf.abap").read_text(encoding="utf-8"))
    write(SRC / "zif_bdap_xbrl_reader.intf.xml", gen_intf())
    for name, (desc, cat, path) in CLASSES.items():
        write(SRC / f"{name.lower()}.clas.abap", path.read_text(encoding="utf-8"))
        write(SRC / f"{name.lower()}.clas.xml", gen_clas(name, desc, cat))
    write(SRC / "zcl_bdap_xbrl.clas.testclasses.abap", (ABAP / "classes/zcl_bdap_xbrl.clas.testclasses.abap").read_text(encoding="utf-8"))
    write(SRC / "zbdap_xbrl.msag.xml", gen_msag())
    write(SRC / "zbdap_xbrl_gui.prog.abap", (ABAP / "reports/zbdap_xbrl_gui.prog.abap").read_text(encoding="utf-8"))
    write(SRC / "zbdap_xbrl_gui.prog.xml", gen_prog("ZBDAP_XBRL_GUI", "BDAP XBRL Generation"))
    write(SRC / "zbdap_xbrl_load.prog.abap", (ABAP / "reports/zbdap_xbrl_load.prog.abap").read_text(encoding="utf-8"))
    write(SRC / "zbdap_xbrl_load.prog.xml", gen_prog("ZBDAP_XBRL_LOAD", "BDAP XBRL Customizing Load"))
    write(SRC / "zbdap_xbrl.tran.xml", gen_tran())

    cust_out = GIT / "customizing"
    cust_out.mkdir()
    for csv_file in sorted(CUST.glob("*.csv")):
        shutil.copy2(csv_file, cust_out / csv_file.name)
    shutil.copy2(CUST / "manifest.json", cust_out / "manifest.json")


def verify() -> list[str]:
    errors = []
    abapgit = (GIT / ".abapgit.xml").read_text(encoding="utf-8")
    for token in ("MASTER_LANGUAGE>I<", "STARTING_FOLDER>/src/<", "FOLDER_LOGIC>PREFIX<"):
        if token not in abapgit:
            errors.append(f".abapgit.xml missing {token}")

    # every xml well formed-ish and paired
    src_files = list(SRC.iterdir())
    names = {p.name for p in src_files}
    for p in src_files:
        if p.suffix == ".xml":
            text = p.read_text(encoding="utf-8")
            if "<abapGit " not in text or "</abapGit>" not in text:
                errors.append(f"bad xml {p.name}")
            if p.name != "package.devc.xml" and not p.name.endswith(".devc.xml"):
                # object xml should have matching source where required
                pass
        if p.name != p.name.lower():
            errors.append(f"filename not lower: {p.name}")

    required_pairs = []
    for doma in DOMAINS:
        required_pairs += [f"{doma.lower()}.doma.xml", f"{doma.lower()}.dtel.xml"]
    for tabl in TABLES:
        required_pairs.append(f"{tabl.lower()}.tabl.xml")
    for name in CLASSES:
        required_pairs += [f"{name.lower()}.clas.abap", f"{name.lower()}.clas.xml"]
    required_pairs += [
        "zif_bdap_xbrl_reader.intf.abap",
        "zif_bdap_xbrl_reader.intf.xml",
        "zbdap_xbrl.msag.xml",
        "zbdap_xbrl_gui.prog.abap",
        "zbdap_xbrl_gui.prog.xml",
        "zbdap_xbrl_load.prog.abap",
        "zbdap_xbrl_load.prog.xml",
        "zbdap_xbrl.tran.xml",
        "zbdap_xbrl.devc.xml",
        "zcl_bdap_xbrl.clas.testclasses.abap",
    ]
    for req in required_pairs:
        if req not in names:
            errors.append(f"missing {req}")

    # concept length
    if DOMAINS["ZBDAP_XBRL_CONCEPT"][1] < 133:
        errors.append("concept domain too short")

    # hardcoded business refs in ABAP sources
    banned = re.compile(r"\b(LAIM|LAIBD990001|227543112942993401|PREVBUD|RENDBIL)\b")
    for p in SRC.glob("*.abap"):
        if p.name.endswith("testclasses.abap"):
            continue
        text = p.read_text(encoding="utf-8")
        for m in banned.finditer(text):
            errors.append(f"hardcoded {m.group(1)} in {p.name}")

    # customizing present and concept lengths fit
    voce = list(csv.DictReader((GIT / "customizing/ZBDAP_VOCE.csv").open(), delimiter=";"))
    if len(voce) < 500:
        errors.append("voce catalog incomplete")
    for row in voce:
        if len(row.get("XBRL_CONCEPT") or "") > 140:
            errors.append("concept longer than domain")
            break
    for needed in ("ZBDAP_DEC.csv", "ZBDAP_MAP.csv", "ZBDAP_RFF.csv", "ZBDAP_CHK.csv"):
        if not (GIT / "customizing" / needed).exists():
            errors.append(f"missing customizing {needed}")
    return errors


def make_zip() -> None:
    if ZIP_PATH.exists():
        ZIP_PATH.unlink()
    with zipfile.ZipFile(ZIP_PATH, "w", zipfile.ZIP_DEFLATED) as zf:
        for path in sorted(GIT.rglob("*")):
            if path.is_file():
                zf.write(path, path.relative_to(GIT).as_posix())


def verify_zip() -> list[str]:
    errors = []
    with zipfile.ZipFile(ZIP_PATH) as zf:
        names = zf.namelist()
        if ".abapgit.xml" not in names:
            errors.append("zip missing .abapgit.xml")
        if not any(n.startswith("src/") for n in names):
            errors.append("zip missing src/")
        if any(n.startswith("bdap-xbrl-abapgit/") for n in names):
            errors.append("zip has extra root folder")
        # abapGit PREFIX expects src contents
        xmls = [n for n in names if n.startswith("src/") and n.endswith(".xml")]
        if len(xmls) < 50:
            errors.append("too few xml objects")
        bad = zf.testzip()
        if bad:
            errors.append(f"corrupt {bad}")
    return errors


if __name__ == "__main__":
    build()
    errs = verify()
    make_zip()
    errs += verify_zip()
    print("objects", len(list(SRC.iterdir())))
    print("zip", ZIP_PATH, ZIP_PATH.stat().st_size)
    if errs:
        print("VERIFY FAIL")
        for e in errs:
            print(" -", e)
        raise SystemExit(1)
    print("VERIFY OK")
