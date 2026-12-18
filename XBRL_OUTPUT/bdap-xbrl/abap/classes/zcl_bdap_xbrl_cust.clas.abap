*"----------------------------------------------------------------------
*" Class: ZCL_BDAP_XBRL_CUST
*" Accesso esclusivo alle tabelle di customizing e decodifica.
*"----------------------------------------------------------------------
CLASS zcl_bdap_xbrl_cust DEFINITION
  PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES tt_voce TYPE STANDARD TABLE OF zbdap_voce WITH DEFAULT KEY.
    TYPES tt_calc TYPE STANDARD TABLE OF zbdap_calc WITH DEFAULT KEY.
    TYPES tt_map  TYPE STANDARD TABLE OF zbdap_map  WITH DEFAULT KEY.
    TYPES tt_filt TYPE STANDARD TABLE OF zbdap_filt WITH DEFAULT KEY.
    TYPES tt_chk  TYPE STANDARD TABLE OF zbdap_chk  WITH DEFAULT KEY.
    TYPES tt_rule TYPE STANDARD TABLE OF zbdap_rule WITH DEFAULT KEY.
    TYPES tt_rff  TYPE STANDARD TABLE OF zbdap_rff  WITH DEFAULT KEY.
    TYPES tt_dec  TYPE STANDARD TABLE OF zbdap_dec  WITH DEFAULT KEY.

    METHODS get_conf
      RETURNING VALUE(rs_conf) TYPE zbdap_conf
      RAISING   zcx_bdap_xbrl.

    METHODS get_ente
      IMPORTING iv_bukrs TYPE bukrs
                iv_datum TYPE datum
      RETURNING VALUE(rs_ente) TYPE zbdap_ente
      RAISING   zcx_bdap_xbrl.

    METHODS get_doc
      IMPORTING iv_doc_type TYPE zbdap_doc_type
      RETURNING VALUE(rs_doc) TYPE zbdap_doc
      RAISING   zcx_bdap_xbrl.

    METHODS get_voci
      IMPORTING iv_taxonomy TYPE zbdap_taxonomy_id
                iv_doc_type TYPE zbdap_doc_type
      RETURNING VALUE(rt_voce) TYPE tt_voce
      RAISING   zcx_bdap_xbrl.

    METHODS get_calc
      IMPORTING iv_taxonomy TYPE zbdap_taxonomy_id
      RETURNING VALUE(rt_calc) TYPE tt_calc
      RAISING   zcx_bdap_xbrl.

    METHODS get_map
      IMPORTING iv_bukrs TYPE bukrs
                iv_datum TYPE datum
      RETURNING VALUE(rt_map) TYPE tt_map
      RAISING   zcx_bdap_xbrl.

    METHODS get_src
      IMPORTING iv_doc_type  TYPE zbdap_doc_type
                iv_reader_id TYPE zbdap_reader_id
      RETURNING VALUE(rs_src) TYPE zbdap_src
      RAISING   zcx_bdap_xbrl.

    METHODS get_filt
      IMPORTING iv_doc_type  TYPE zbdap_doc_type
                iv_reader_id TYPE zbdap_reader_id
      RETURNING VALUE(rt_filt) TYPE tt_filt
      RAISING   zcx_bdap_xbrl.

    METHODS get_chk
      RETURNING VALUE(rt_chk) TYPE tt_chk
      RAISING   zcx_bdap_xbrl.

    METHODS get_rule
      IMPORTING iv_bukrs TYPE bukrs
                iv_datum TYPE datum
      RETURNING VALUE(rt_rule) TYPE tt_rule
      RAISING   zcx_bdap_xbrl.

    METHODS get_rff
      IMPORTING iv_bukrs     TYPE bukrs
                iv_rf_method TYPE zbdap_rf_method
      RETURNING VALUE(rt_rff) TYPE tt_rff
      RAISING   zcx_bdap_xbrl.

    METHODS get_dec
      IMPORTING iv_type TYPE zbdap_dec_type
                iv_key  TYPE zbdap_dec_key
      RETURNING VALUE(rv_val) TYPE zbdap_dec_val
      RAISING   zcx_bdap_xbrl.
ENDCLASS.

CLASS zcl_bdap_xbrl_cust IMPLEMENTATION.

  METHOD get_conf.
    DATA lt_conf TYPE STANDARD TABLE OF zbdap_conf WITH DEFAULT KEY.
    SELECT conf_id, taxonomy_id, entry_point, namespace, ns_prefix,
           id_scheme, currency, unit_id, decimals, omit_zero, tolerance,
           status_draft, status_final, ctx_prefix, inst_suffix, dur_suffix,
           year_start, year_end, reader_s4, reader_ecc, active_reader, is_active
      FROM zbdap_conf
      INTO CORRESPONDING FIELDS OF TABLE @lt_conf
      UP TO 1 ROWS
      WHERE is_active = @abap_true.
    READ TABLE lt_conf INTO rs_conf INDEX 1.
    IF sy-subrc <> 0 OR rs_conf-taxonomy_id IS INITIAL.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl
        EXPORTING textid = zcx_bdap_xbrl=>cust_missing.
    ENDIF.
  ENDMETHOD.

  METHOD get_ente.
    DATA lt_ente TYPE STANDARD TABLE OF zbdap_ente WITH DEFAULT KEY.
    SELECT bukrs, valid_from, valid_to, codice_bdap, taxonomy_id, entry_point,
           wbs_pattern, rf_method, kunnr_ctrl, lifnr_ctrl, rldnr_default,
           category_default
      FROM zbdap_ente
      INTO CORRESPONDING FIELDS OF TABLE @lt_ente
      UP TO 1 ROWS
      WHERE bukrs = @iv_bukrs
        AND valid_from <= @iv_datum
        AND ( valid_to >= @iv_datum OR valid_to IS INITIAL ).
    READ TABLE lt_ente INTO rs_ente INDEX 1.
    IF sy-subrc <> 0 OR rs_ente-bukrs IS INITIAL.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl
        EXPORTING textid = zcx_bdap_xbrl=>ente_not_found.
    ENDIF.
  ENDMETHOD.

  METHOD get_doc.
    SELECT SINGLE doc_type, file_suffix, has_ce, has_sp, has_rf, source_kind
      FROM zbdap_doc
      INTO CORRESPONDING FIELDS OF @rs_doc
      WHERE doc_type = @iv_doc_type.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl
        EXPORTING textid = zcx_bdap_xbrl=>doc_not_found.
    ENDIF.
  ENDMETHOD.

  METHOD get_voci.
    SELECT taxonomy_id, doc_type, sheet_id, seqnr, parent_seq, node_level,
           xbrl_concept, label_it, label_de, statement, period_type,
           is_leaf, is_total
      FROM zbdap_voce
      INTO TABLE @rt_voce
      WHERE taxonomy_id = @iv_taxonomy
        AND doc_type    = @iv_doc_type
      ORDER BY sheet_id, seqnr.
    IF rt_voce IS INITIAL.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl
        EXPORTING textid = zcx_bdap_xbrl=>cust_missing.
    ENDIF.
  ENDMETHOD.

  METHOD get_calc.
    SELECT taxonomy_id, statement, arc_id, parent_conc, child_conc, weight, arc_order
      FROM zbdap_calc
      INTO TABLE @rt_calc
      WHERE taxonomy_id = @iv_taxonomy.
    IF rt_calc IS INITIAL.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl
        EXPORTING textid = zcx_bdap_xbrl=>cust_missing.
    ENDIF.
  ENDMETHOD.

  METHOD get_map.
    SELECT map_id, bukrs, racct_from, racct_to, hc21_node, xbrl_concept,
           xbrl_voce, sign_rule, period_type, priority, valid_from, valid_to,
           exception_flag, exception_note
      FROM zbdap_map
      INTO TABLE @rt_map
      WHERE ( bukrs = @iv_bukrs OR bukrs = @space )
        AND valid_from <= @iv_datum
        AND ( valid_to >= @iv_datum OR valid_to IS INITIAL )
      ORDER BY priority ASCENDING, bukrs DESCENDING.
    IF rt_map IS INITIAL.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl
        EXPORTING textid = zcx_bdap_xbrl=>cust_missing.
    ENDIF.
  ENDMETHOD.

  METHOD get_src.
    SELECT SINGLE doc_type, reader_id, table_name, account_field, amount_field
      FROM zbdap_src
      INTO CORRESPONDING FIELDS OF @rs_src
      WHERE doc_type  = @iv_doc_type
        AND reader_id = @iv_reader_id.
    IF sy-subrc <> 0 OR rs_src-table_name IS INITIAL.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl
        EXPORTING textid = zcx_bdap_xbrl=>cust_missing.
    ENDIF.
  ENDMETHOD.

  METHOD get_filt.
    SELECT doc_type, reader_id, seqnr, fieldname, sign, filt_opt,
           value_src, low_value, high_value
      FROM zbdap_filt
      INTO TABLE @rt_filt
      WHERE doc_type  = @iv_doc_type
        AND reader_id = @iv_reader_id
      ORDER BY seqnr.
    IF rt_filt IS INITIAL.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl
        EXPORTING textid = zcx_bdap_xbrl=>cust_missing.
    ENDIF.
  ENDMETHOD.

  METHOD get_chk.
    SELECT check_code, severity, blocking, doc_scope, descr,
           chk_type, conc1, conc2, conc3
      FROM zbdap_chk
      INTO TABLE @rt_chk.
    IF rt_chk IS INITIAL.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl
        EXPORTING textid = zcx_bdap_xbrl=>cust_missing.
    ENDIF.
  ENDMETHOD.

  METHOD get_rule.
    SELECT bukrs, rule_id, rule_type, param_json, active, valid_from, valid_to
      FROM zbdap_rule
      INTO TABLE @rt_rule
      WHERE bukrs = @iv_bukrs
        AND active = @abap_true
        AND valid_from <= @iv_datum
        AND ( valid_to >= @iv_datum OR valid_to IS INITIAL ).
  ENDMETHOD.

  METHOD get_rff.
    SELECT bukrs, rf_method, step_id, target_conc, formula, sign_out
      FROM zbdap_rff
      INTO TABLE @rt_rff
      WHERE bukrs     = @iv_bukrs
        AND rf_method = @iv_rf_method
      ORDER BY step_id.
  ENDMETHOD.

  METHOD get_dec.
    SELECT SINGLE dec_val
      FROM zbdap_dec
      INTO @rv_val
      WHERE dec_type = @iv_type
        AND dec_key  = @iv_key.
    IF sy-subrc <> 0 OR rv_val IS INITIAL.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl
        EXPORTING textid = zcx_bdap_xbrl=>cust_missing.
    ENDIF.
  ENDMETHOD.

ENDCLASS.
