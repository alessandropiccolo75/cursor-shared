*"----------------------------------------------------------------------
*" Tabelle: ZBDAP_RUN – Testata elaborazione
*" Stato: SORGENTE CREATO – non attivato (senza ADT)
*"----------------------------------------------------------------------
@EndUserText.label : 'BDAP XBRL - Elaborazione'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #A
@AbapCatalog.dataMaintenance : #RESTRICTED
define table zbdap_run {
  key mandt        : mandt not null;
  key run_id       : zbdap_run_id not null;
  bukrs            : bukrs;
  gjahr            : gjahr;
  doc_type         : zbdap_doc_type;
  status           : zbdap_run_status;
  taxonomy_id      : zbdap_taxonomy_id;
  codice_bdap      : zbdap_codice_ente;
  categories       : zbdap_category_list;
  wbs_pattern      : ps_posid;
  rf_method        : zbdap_rf_method;
  version_no       : int4;
  file_name        : zbdap_filename;
  file_hash        : zbdap_hash;
  finalized_by     : syuname;
  finalized_on     : timestampl;
  created_by       : syuname;
  created_on       : timestampl;
  changed_by       : syuname;
  changed_on       : timestampl;
}
