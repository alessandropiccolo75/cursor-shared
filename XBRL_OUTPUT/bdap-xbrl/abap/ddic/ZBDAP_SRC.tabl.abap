@EndUserText.label : 'BDAP XBRL - Sorgenti dati'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zbdap_src {
  key mandt         : mandt not null;
  key doc_type      : zbdap_doc_type not null;
  key reader_id     : zbdap_reader_id not null;
  table_name        : zbdap_tabname;
  account_field     : zbdap_fieldname;
  amount_field      : zbdap_fieldname;
}
