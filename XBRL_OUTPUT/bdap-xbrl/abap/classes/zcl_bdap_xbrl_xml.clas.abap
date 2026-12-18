*"----------------------------------------------------------------------
*" Class: ZCL_BDAP_XBRL_XML
*" Serializzazione da ZBDAP_CONF
*"----------------------------------------------------------------------
CLASS zcl_bdap_xbrl_xml DEFINITION
  PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_fact,
             concept    TYPE zbdap_xbrl_concept,
             context_id TYPE zbdap_context_id,
             amount     TYPE zbdap_amount,
           END OF ty_fact.
    TYPES tt_fact TYPE STANDARD TABLE OF ty_fact WITH DEFAULT KEY.

    METHODS build_xbrl
      IMPORTING iv_codice TYPE zbdap_codice_ente
                iv_gjahr  TYPE gjahr
                it_facts  TYPE tt_fact
      RETURNING VALUE(rv_xml) TYPE string
      RAISING   zcx_bdap_xbrl.

    METHODS build_filename
      IMPORTING iv_gjahr  TYPE gjahr
                iv_codice TYPE zbdap_codice_ente
                iv_suffix TYPE zbdap_doc_type
      RETURNING VALUE(rv_name) TYPE zbdap_filename.

    METHODS build_zip
      IMPORTING iv_xml      TYPE string
                iv_filename TYPE zbdap_filename
      RETURNING VALUE(rv_zip) TYPE xstring
      RAISING   zcx_bdap_xbrl.

    METHODS context_id
      IMPORTING iv_gjahr  TYPE gjahr
                iv_period TYPE zbdap_period_type
      RETURNING VALUE(rv_ctx) TYPE zbdap_context_id
      RAISING   zcx_bdap_xbrl.
  PRIVATE SECTION.
    METHODS format_amount
      IMPORTING iv_amount TYPE zbdap_amount
                iv_dec    TYPE zbdap_decimals
      RETURNING VALUE(rv_text) TYPE string.
ENDCLASS.

CLASS zcl_bdap_xbrl_xml IMPLEMENTATION.

  METHOD build_filename.
    rv_name = |{ iv_gjahr }{ iv_codice }{ iv_suffix }.xbrl|.
  ENDMETHOD.

  METHOD format_amount.
    rv_text = |{ iv_amount DECIMALS = iv_dec }|.
    REPLACE ALL OCCURRENCES OF ',' IN rv_text WITH '.'.
    CONDENSE rv_text NO-GAPS.
  ENDMETHOD.

  METHOD context_id.
    DATA ls_conf TYPE zbdap_conf.
    DATA lv_per TYPE zbdap_dec_val.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    ls_conf = lo_cust->get_conf( ).
    lv_per = lo_cust->get_dec( iv_type = 'PERIOD' iv_key = CONV zbdap_dec_key( iv_period ) ).
    IF lv_per = 'PER_INST'.
      rv_ctx = |{ ls_conf-ctx_prefix }{ iv_gjahr }{ ls_conf-inst_suffix }|.
    ELSE.
      rv_ctx = |{ ls_conf-ctx_prefix }{ iv_gjahr }{ ls_conf-dur_suffix }|.
    ENDIF.
  ENDMETHOD.

  METHOD build_xbrl.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA ls_conf TYPE zbdap_conf.
    DATA lv_prev TYPE gjahr.
    DATA lt_lines TYPE string_table.
    DATA lv_year TYPE gjahr.
    DATA lv_kind TYPE zbdap_period_type.
    DATA lt_seen TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.
    DATA lv_key TYPE string.
    DATA lv_inst TYPE zbdap_dec_val.
    DATA lv_dur TYPE zbdap_dec_val.

    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    ls_conf = lo_cust->get_conf( ).
    lv_prev = iv_gjahr - 1.
    lv_inst = lo_cust->get_dec( iv_type = 'PERIOD' iv_key = 'I' ).
    lv_dur  = lo_cust->get_dec( iv_type = 'PERIOD' iv_key = 'D' ).

    APPEND |<?xml version="1.0" encoding="UTF-8"?>| TO lt_lines.
    APPEND |<xbrli:xbrl xmlns:xbrli="http://www.xbrl.org/2003/instance" | &&
           |xmlns:iso4217="http://www.xbrl.org/2003/iso4217" | &&
           |xmlns:{ ls_conf-ns_prefix }="{ ls_conf-namespace }" | &&
           |xmlns:linkbase="http://www.xbrl.org/2003/linkbase" | &&
           |xmlns:xlink="http://www.w3.org/1999/xlink">| TO lt_lines.
    APPEND |  <linkbase:schemaRef xlink:type="simple" | &&
           |xlink:arcrole="http://www.w3.org/1999/xlink/properties/linkbase" | &&
           |xlink:href="{ ls_conf-entry_point }" />| TO lt_lines.

    DO 2 TIMES.
      lv_year = COND #( WHEN sy-index = 1 THEN iv_gjahr ELSE lv_prev ).
      DO 2 TIMES.
        lv_kind = COND #( WHEN sy-index = 1 THEN 'I' ELSE 'D' ).
        APPEND |  <xbrli:context id="{ context_id( iv_gjahr = lv_year iv_period = lv_kind ) }">| TO lt_lines.
        APPEND |    <xbrli:entity>| TO lt_lines.
        APPEND |      <xbrli:identifier scheme="{ ls_conf-id_scheme }">{ iv_codice }</xbrli:identifier>| TO lt_lines.
        APPEND |    </xbrli:entity>| TO lt_lines.
        APPEND |    <xbrli:period>| TO lt_lines.
        IF lo_cust->get_dec( iv_type = 'PERIOD' iv_key = CONV zbdap_dec_key( lv_kind ) ) = lv_inst.
          APPEND |      <xbrli:instant>{ lv_year }-{ ls_conf-year_end+0(2) }-{ ls_conf-year_end+2(2) }</xbrli:instant>| TO lt_lines.
        ELSE.
          APPEND |      <xbrli:startDate>{ lv_year }-{ ls_conf-year_start+0(2) }-{ ls_conf-year_start+2(2) }</xbrli:startDate>| TO lt_lines.
          APPEND |      <xbrli:endDate>{ lv_year }-{ ls_conf-year_end+0(2) }-{ ls_conf-year_end+2(2) }</xbrli:endDate>| TO lt_lines.
        ENDIF.
        APPEND |    </xbrli:period>| TO lt_lines.
        APPEND |  </xbrli:context>| TO lt_lines.
      ENDDO.
    ENDDO.

    APPEND |  <xbrli:unit id="{ ls_conf-unit_id }"><xbrli:measure>iso4217:{ ls_conf-currency }</xbrli:measure></xbrli:unit>| TO lt_lines.

    LOOP AT it_facts INTO DATA(ls_fact).
      IF ls_conf-omit_zero = abap_true AND ls_fact-amount = 0.
        CONTINUE.
      ENDIF.
      lv_key = |{ ls_fact-concept }\|{ ls_fact-context_id }\|{ ls_conf-unit_id }|.
      INSERT lv_key INTO TABLE lt_seen.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      APPEND |  <{ ls_conf-ns_prefix }:{ ls_fact-concept } decimals="{ ls_conf-decimals }" unitRef="{ ls_conf-unit_id }" contextRef="{ ls_fact-context_id }">{ format_amount( iv_amount = ls_fact-amount iv_dec = ls_conf-decimals ) }</{ ls_conf-ns_prefix }:{ ls_fact-concept }>| TO lt_lines.
    ENDLOOP.

    APPEND |</xbrli:xbrl>| TO lt_lines.
    CONCATENATE LINES OF lt_lines INTO rv_xml SEPARATED BY cl_abap_char_utilities=>newline.
  ENDMETHOD.

  METHOD build_zip.
    DATA lo_zip TYPE REF TO cl_abap_zip.
    DATA lv_x TYPE xstring.
    TRY.
        lo_zip = NEW cl_abap_zip( ).
        lv_x = cl_abap_codepage=>convert_to( source = iv_xml ).
        lo_zip->add( name = iv_filename content = lv_x ).
        rv_zip = lo_zip->save( ).
      CATCH cx_root INTO DATA(lx).
        RAISE EXCEPTION TYPE zcx_bdap_xbrl
          EXPORTING textid = zcx_bdap_xbrl=>zip_failed
                    previous = lx.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
