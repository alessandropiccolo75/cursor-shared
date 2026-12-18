*"----------------------------------------------------------------------
*" ABAP Unit: ZCL_BDAP_XBRL_TEST
*" Eseguibile solo on-system dopo attivazione
*"----------------------------------------------------------------------
CLASS ltc_prevbud DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS test_filename FOR TESTING.
    METHODS test_rf_utilizzo_fondi_a FOR TESTING.
ENDCLASS.

CLASS ltc_prevbud IMPLEMENTATION.
  METHOD test_filename.
    DATA(lo_xml) = NEW zcl_bdap_xbrl_xml( ).
    DATA(lv) = lo_xml->build_filename(
      iv_gjahr = '2026'
      iv_codice_bdap = '227543112942993401'
      iv_doc_type = 'PREVBUD' ).
    cl_abap_unit_assert=>assert_equals(
      act = lv
      exp = '2026227543112942993401PREVBUD.xbrl' ).
  ENDMETHOD.

  METHOD test_rf_utilizzo_fondi_a.
    DATA(lo_rf) = NEW zcl_bdap_xbrl_rf( ).
    DATA(lv) = lo_rf->calc_utilizzo_fondi( VALUE #(
      method = 'A'
      accruals_e210017200 = '18164.77'
      delta_fondo_quiescenza = '102.25'
      delta_fondo_tfr = '415.84' ) ).
    cl_abap_unit_assert=>assert_equals(
      act = lv
      exp = '17646.68' ).
  ENDMETHOD.
ENDCLASS.
