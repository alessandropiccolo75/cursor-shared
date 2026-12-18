@EndUserText.label : 'BDAP XBRL - Catalogo controlli'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zbdap_chk {
  key mandt         : mandt not null;
  key check_code    : zbdap_check_code not null;
  severity          : zbdap_severity;
  blocking          : abap_bool;
  doc_scope         : zbdap_doc_scope;
  descr             : zbdap_note;
  chk_type          : zbdap_chk_type;
  conc1             : zbdap_xbrl_concept;
  conc2             : zbdap_xbrl_concept;
  conc3             : zbdap_xbrl_concept;
}
