*"----------------------------------------------------------------------
*" Tabelle: ZBDAP_ENTE – Configurazione per ente
*" Stato: SORGENTE CREATO – non attivato (senza ADT)
*" Chiavi DDIC definitive da confermare in attivazione
*"----------------------------------------------------------------------
@EndUserText.label : 'BDAP XBRL - Configurazione ente'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zbdap_ente {
  key mandt        : mandt not null;
  key bukrs        : bukrs not null;
  key valid_from   : datum not null;
  valid_to         : datum;
  codice_bdap      : zbdap_codice_ente;
  taxonomy_id      : zbdap_taxonomy_id;
  entry_point      : zbdap_entry_point;
  wbs_pattern      : ps_posid;
  rf_method        : zbdap_rf_method;
  kunnr_ctrl       : kunnr;
  lifnr_ctrl       : lifnr;
  rldnr_default    : fins_ledger;
  category_default : zbdap_category;
  created_by       : syuname;
  created_on       : timestampl;
  changed_by       : syuname;
  changed_on       : timestampl;
}
