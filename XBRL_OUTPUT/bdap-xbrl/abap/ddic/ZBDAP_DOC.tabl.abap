@EndUserText.label : 'BDAP XBRL - Tipi documento'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zbdap_doc {
  key mandt       : mandt not null;
  key doc_type    : zbdap_doc_type not null;
  file_suffix     : zbdap_doc_type;
  has_ce          : abap_bool;
  has_sp          : abap_bool;
  has_rf          : abap_bool;
  source_kind     : zbdap_source_kind;
}
