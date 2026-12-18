*"----------------------------------------------------------------------
*" Class: ZCL_BDAP_XBRL_READER_ECC
*" Usa le stesse tabelle di customizing; la sorgente ECC va configurata in ZBDAP_SRC.
*"----------------------------------------------------------------------
CLASS zcl_bdap_xbrl_reader_ecc DEFINITION
  PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_bdap_xbrl_reader.
ENDCLASS.

CLASS zcl_bdap_xbrl_reader_ecc IMPLEMENTATION.
  METHOD zif_bdap_xbrl_reader~read_balances.
    DATA lo_s4 TYPE REF TO zcl_bdap_xbrl_reader_s4.
    lo_s4 = NEW zcl_bdap_xbrl_reader_s4( ).
    rt_amounts = lo_s4->zif_bdap_xbrl_reader~read_balances( is_params ).
  ENDMETHOD.
ENDCLASS.
