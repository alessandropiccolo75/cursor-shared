*"----------------------------------------------------------------------
*" Tabelle: ZBDAP_ADJUST – Rettifiche manuali (solo foglie)
*"----------------------------------------------------------------------
@EndUserText.label : 'BDAP XBRL - Rettifiche'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #A
@AbapCatalog.dataMaintenance : #RESTRICTED
define table zbdap_adjust {
  key mandt          : mandt not null;
  key run_id         : zbdap_run_id not null;
  key adj_id         : zbdap_adj_id not null;
  xbrl_voce          : zbdap_xbrl_voce;
  xbrl_concept       : zbdap_xbrl_concept;
  amount             : zbdap_amount;
  adj_type           : zbdap_adj_type;
  motivation         : zbdap_note;
  doc_ref            : belnr_d;
  created_by         : syuname;
  created_on         : timestampl;
}
