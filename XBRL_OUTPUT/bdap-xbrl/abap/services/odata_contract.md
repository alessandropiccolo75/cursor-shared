# Contratto OData (logico)

Release S/4 / RAP / Gateway: **da verificare on-system**.  
Non si presume RAP. Predisporre V2 Gateway se RAP non disponibile.

## Entity Sets

| Entity | Chiave | Campi principali |
|--------|--------|------------------|
| Run | RunId | Bukrs, Gjahr, DocType, Status, Categories, Wbs, RfMethod |
| VoceBilancio | RunId, LineId | XbrlVoce, Concept, AmountSap, AmountAdj, AmountFinal, AmountComp, CheckStatus |
| DettaglioConto | RunId, Racct | Amount, XbrlVoce |
| Rettifica | RunId, AdjId | Voce, Amount, Type, Motivation |
| Controllo | RunId, LogId | Severity, CheckCode, Message, Blocking |
| Documento | RunId | FileName, MimeType, Content (media) |

## Actions / Function Imports

| Operazione | Input | Output |
|------------|-------|--------|
| CreaRun | parametri selezione | Run |
| ApriRun | RunId | Run |
| Salva | Run | Run |
| Ricalcola | RunId | VoceBilancio[] |
| AggiungiRettifica | Rettifica | VoceBilancio[] |
| Controlla | RunId | Controllo[] |
| Finalizza | RunId | Documento (xbrl+zip) |
| Download | RunId, Format=XBRL\|ZIP | media |

Tutte le operations richiamano `ZCL_BDAP_XBRL` / classi collegate.
