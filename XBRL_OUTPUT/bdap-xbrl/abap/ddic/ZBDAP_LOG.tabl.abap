*"----------------------------------------------------------------------
*" Tabelle: ZBDAP_LOG – Controlli ed errori
*"----------------------------------------------------------------------
@EndUserText.label : 'BDAP XBRL - Log controlli'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #A
@AbapCatalog.dataMaintenance : #RESTRICTED
define table zbdap_log {
  key mandt       : mandt not null;
  key run_id      : zbdap_run_id not null;
  key log_id      : zbdap_log_id not null;
  severity        : zbdap_severity;
  check_code      : zbdap_check_code;
  message_text    : zbdap_note;
  xbrl_voce       : zbdap_xbrl_voce;
  blocking        : abap_bool;
  created_on      : timestampl;
}
