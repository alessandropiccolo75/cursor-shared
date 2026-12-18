@EndUserText.label : 'BDAP XBRL - Filtri lettura'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zbdap_filt {
  key mandt         : mandt not null;
  key doc_type      : zbdap_doc_type not null;
  key reader_id     : zbdap_reader_id not null;
  key seqnr         : zbdap_seqnr not null;
  fieldname         : zbdap_fieldname;
  sign              : zbdap_sign_io;
  filt_opt          : zbdap_filt_opt;
  value_src         : zbdap_value_src;
  low_value         : zbdap_note;
  high_value        : zbdap_note;
}
