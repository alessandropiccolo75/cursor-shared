*"----------------------------------------------------------------------
*" Class: ZCL_BDAP_XBRL_READER_S4
*" Lettura dinamica da ZBDAP_SRC / ZBDAP_FILT / ZBDAP_DEC
*"----------------------------------------------------------------------
CLASS zcl_bdap_xbrl_reader_s4 DEFINITION
  PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_bdap_xbrl_reader.
  PRIVATE SECTION.
    METHODS resolve_value
      IMPORTING is_filt   TYPE zbdap_filt
                is_params TYPE zif_bdap_xbrl_reader=>ty_read_params
      RETURNING VALUE(rv_value) TYPE string
      RAISING   zcx_bdap_xbrl.
    METHODS build_where
      IMPORTING it_filt   TYPE zcl_bdap_xbrl_cust=>tt_filt
                is_params TYPE zif_bdap_xbrl_reader=>ty_read_params
      RETURNING VALUE(rv_where) TYPE string
      RAISING   zcx_bdap_xbrl.
    METHODS sanitize_name
      IMPORTING iv_name TYPE csequence
      RETURNING VALUE(rv_name) TYPE string
      RAISING   zcx_bdap_xbrl.
ENDCLASS.

CLASS zcl_bdap_xbrl_reader_s4 IMPLEMENTATION.

  METHOD zif_bdap_xbrl_reader~read_balances.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA ls_src  TYPE zbdap_src.
    DATA lt_filt TYPE zcl_bdap_xbrl_cust=>tt_filt.
    DATA lv_where TYPE string.
    DATA lv_fields TYPE string.
    DATA lv_table TYPE string.
    DATA lt_raw TYPE zif_bdap_xbrl_reader=>tt_account_amount.
    DATA ls_sum TYPE zif_bdap_xbrl_reader=>ty_account_amount.
    DATA lt_sum TYPE zif_bdap_xbrl_reader=>tt_account_amount.
    DATA lv_reader TYPE zbdap_reader_id.

    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    lv_reader = is_params-reader_id.
    IF lv_reader IS INITIAL.
      lv_reader = lo_cust->get_conf( )-active_reader.
    ENDIF.
    ls_src  = lo_cust->get_src( iv_doc_type = is_params-doc_type iv_reader_id = lv_reader ).
    lt_filt = lo_cust->get_filt( iv_doc_type = is_params-doc_type iv_reader_id = lv_reader ).
    lv_where = build_where( it_filt = lt_filt is_params = is_params ).
    lv_table = sanitize_name( ls_src-table_name ).
    lv_fields = |{ sanitize_name( ls_src-account_field ) } AS RACCT, { sanitize_name( ls_src-amount_field ) } AS AMOUNT|.

    SELECT (lv_fields)
      FROM (lv_table)
      INTO CORRESPONDING FIELDS OF TABLE @lt_raw
      WHERE (lv_where).

    LOOP AT lt_raw INTO DATA(ls_raw).
      READ TABLE lt_sum ASSIGNING FIELD-SYMBOL(<ls_sum>) WITH KEY racct = ls_raw-racct.
      IF sy-subrc = 0.
        <ls_sum>-amount = <ls_sum>-amount + ls_raw-amount.
      ELSE.
        ls_sum = ls_raw.
        APPEND ls_sum TO lt_sum.
      ENDIF.
    ENDLOOP.

    rt_amounts = lt_sum.
    IF rt_amounts IS INITIAL.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl
        EXPORTING textid = zcx_bdap_xbrl=>no_source_data.
    ENDIF.
  ENDMETHOD.

  METHOD sanitize_name.
    rv_name = iv_name.
    CONDENSE rv_name NO-GAPS.
    TRANSLATE rv_name TO UPPER CASE.
    IF rv_name IS INITIAL OR rv_name CN 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_'.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl
        EXPORTING textid = zcx_bdap_xbrl=>cust_missing.
    ENDIF.
  ENDMETHOD.

  METHOD resolve_value.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA lv_src TYPE zbdap_dec_val.
    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    IF is_filt-value_src IS INITIAL.
      lv_src = lo_cust->get_dec( iv_type = 'VALSRC' iv_key = 'CONST' ).
    ELSE.
      lv_src = lo_cust->get_dec( iv_type = 'VALSRC' iv_key = CONV zbdap_dec_key( is_filt-value_src ) ).
    ENDIF.
    CASE lv_src.
      WHEN 'SRC_BUKRS'.
        rv_value = is_params-bukrs.
      WHEN 'SRC_GJAHR'.
        rv_value = is_params-gjahr.
      WHEN 'SRC_CAT'.
        rv_value = is_params-categories.
      WHEN 'SRC_WBS'.
        rv_value = is_params-wbs.
      WHEN 'SRC_LEDGER'.
        rv_value = is_params-rldnr.
      WHEN 'SRC_CONST'.
        rv_value = is_filt-low_value.
      WHEN OTHERS.
        RAISE EXCEPTION TYPE zcx_bdap_xbrl
          EXPORTING textid = zcx_bdap_xbrl=>cust_missing.
    ENDCASE.
  ENDMETHOD.

  METHOD build_where.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA lv_val TYPE string.
    DATA lv_part TYPE string.
    DATA lv_in TYPE string.
    DATA lt_cat TYPE STANDARD TABLE OF string WITH DEFAULT KEY.
    DATA lv_sep TYPE c LENGTH 1 VALUE ','.
    DATA lv_opt TYPE zbdap_dec_val.
    DATA lv_field TYPE string.

    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    LOOP AT it_filt INTO DATA(ls_filt).
      lv_val = resolve_value( is_filt = ls_filt is_params = is_params ).
      lv_opt = lo_cust->get_dec( iv_type = 'FILTOPT' iv_key = CONV zbdap_dec_key( ls_filt-filt_opt ) ).
      IF lv_val IS INITIAL AND lv_opt <> 'OPT_IN'.
        CONTINUE.
      ENDIF.
      IF rv_where IS NOT INITIAL.
        rv_where = rv_where && | AND |.
      ENDIF.
      lv_field = sanitize_name( ls_filt-fieldname ).
      CASE lv_opt.
        WHEN 'OPT_EQ'.
          lv_part = |{ lv_field } = '{ lv_val }'|.
        WHEN 'OPT_LIKE'.
          REPLACE ALL OCCURRENCES OF '*' IN lv_val WITH '%'.
          lv_part = |{ lv_field } LIKE '{ lv_val }'|.
        WHEN 'OPT_IN'.
          CLEAR lv_in.
          SPLIT lv_val AT lv_sep INTO TABLE lt_cat.
          LOOP AT lt_cat INTO DATA(lv_cat).
            CONDENSE lv_cat.
            IF lv_cat IS INITIAL.
              CONTINUE.
            ENDIF.
            IF lv_in IS NOT INITIAL.
              lv_in = lv_in && |,|.
            ENDIF.
            lv_in = lv_in && |'{ lv_cat }'|.
          ENDLOOP.
          lv_part = |{ lv_field } IN ({ lv_in })|.
        WHEN OTHERS.
          RAISE EXCEPTION TYPE zcx_bdap_xbrl
            EXPORTING textid = zcx_bdap_xbrl=>cust_missing.
      ENDCASE.
      rv_where = rv_where && lv_part.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
