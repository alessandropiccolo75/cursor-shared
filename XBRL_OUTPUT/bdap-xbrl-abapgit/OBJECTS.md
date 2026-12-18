# OBJECTS – BDAP/XBRL abapGit offline

Package: **ZBDAP_XBRL**  
Target: S/4HANA S4D / mandante 100  
Master language: **I** | Folder logic: **PREFIX** | Starting folder: **/src/**

I CSV di customizing sono in `customizing/` fuori da `/src/`: abapGit non li importa come oggetti. Caricarli con `ZBDAP_XBRL_LOAD`.

## Package

| Oggetto | Tipo | Descrizione |
|---------|------|-------------|
| ZBDAP_XBRL | DEVC | Pacchetto radice |

## Domini e data element

Tutti i `ZBDAP_*` usati dalle tabelle, incluso `ZBDAP_XBRL_CONCEPT` CHAR 140, `ZBDAP_LABEL` CHAR 140, `ZBDAP_FORMULA` CHAR 500, `ZBDAP_DEC_*`.

## Tabelle

Customizing (delivery C): `ZBDAP_CONF`, `ZBDAP_DOC`, `ZBDAP_ENTE`, `ZBDAP_VOCE`, `ZBDAP_CALC`, `ZBDAP_MAP`, `ZBDAP_SRC`, `ZBDAP_FILT`, `ZBDAP_CHK`, `ZBDAP_RULE`, `ZBDAP_RFF`, `ZBDAP_DEC`.

Applicative (delivery A): `ZBDAP_RUN`, `ZBDAP_VALUE`, `ZBDAP_ADJUST`, `ZBDAP_LOG`.

## Classi / interfaccia

| Oggetto | Ruolo |
|---------|-------|
| ZIF_BDAP_XBRL_READER | Contratto lettura saldi |
| ZCL_BDAP_XBRL_CUST | Accesso customizing e decodifica |
| ZCL_BDAP_XBRL_READER_S4 | SELECT dinamico da ZBDAP_SRC/FILT |
| ZCL_BDAP_XBRL_READER_ECC | Stesso contratto, sorgente da customizing |
| ZCL_BDAP_XBRL_MAPPING | Mapping e segni da ZBDAP_MAP/DEC |
| ZCL_BDAP_XBRL_CALC | Albero voci e totali da linkbase |
| ZCL_BDAP_XBRL_RF | Formule da ZBDAP_RFF |
| ZCL_BDAP_XBRL_CHECK | Controlli da ZBDAP_CHK |
| ZCL_BDAP_XBRL_ADJUST | Rettifiche solo foglie |
| ZCL_BDAP_XBRL_STORE | Persistenza run/snapshot |
| ZCL_BDAP_XBRL_XML | XBRL/ZIP da ZBDAP_CONF |
| ZCL_BDAP_XBRL | Orchestratore |
| ZCX_BDAP_XBRL | Eccezioni T100 |

## Programmi / transazione / messaggi

| Oggetto | Tipo |
|---------|------|
| ZBDAP_XBRL_GUI | PROG – GUI gerarchica |
| ZBDAP_XBRL_LOAD | PROG – caricamento CSV |
| ZBDAP_XBRL | TRAN |
| ZBDAP_XBRL | MSAG 001–014 IT/DE |

## Ordine di attivazione

1. DEVC, DOMA, DTEL  
2. TABL  
3. MSAG  
4. INTF, CLAS, ZCX  
5. PROG, TRAN  
6. Caricare `customizing/*.csv` con `ZBDAP_XBRL_LOAD`  
7. Eseguire `ZBDAP_XBRL`  
