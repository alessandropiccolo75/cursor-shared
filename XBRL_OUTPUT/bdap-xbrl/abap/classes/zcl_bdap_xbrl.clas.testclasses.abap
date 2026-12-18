CLASS ltc_filename DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS filename_concat FOR TESTING.
ENDCLASS.

CLASS ltc_filename IMPLEMENTATION.
  METHOD filename_concat.
    DATA(lo_xml) = NEW zcl_bdap_xbrl_xml( ).
    DATA(lv) = lo_xml->build_filename(
      iv_gjahr  = '2026'
      iv_codice = '000000000000000001'
      iv_suffix = 'TESTDOC' ).
    cl_abap_unit_assert=>assert_equals(
      act = lv
      exp = '2026000000000000000001TESTDOC.xbrl' ).
  ENDMETHOD.
ENDCLASS.
