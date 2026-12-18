*"----------------------------------------------------------------------
*" Class: ZCL_BDAP_XBRL_STORE
*"----------------------------------------------------------------------
CLASS zcl_bdap_xbrl_store DEFINITION
  PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS create_run
      IMPORTING is_run TYPE zbdap_run
      RETURNING VALUE(rv_run_id) TYPE zbdap_run_id
      RAISING   zcx_bdap_xbrl.
    METHODS read_run
      IMPORTING iv_run_id TYPE zbdap_run_id
      RETURNING VALUE(rs_run) TYPE zbdap_run
      RAISING   zcx_bdap_xbrl.
    METHODS save_values
      IMPORTING iv_run_id TYPE zbdap_run_id
                it_lines  TYPE zcl_bdap_xbrl_mapping=>tt_mapped
      RAISING   zcx_bdap_xbrl.
    METHODS read_values
      IMPORTING iv_run_id TYPE zbdap_run_id
      RETURNING VALUE(rt_lines) TYPE zcl_bdap_xbrl_mapping=>tt_mapped
      RAISING   zcx_bdap_xbrl.
    METHODS read_prev_final
      IMPORTING iv_bukrs    TYPE bukrs
                iv_gjahr    TYPE gjahr
                iv_doc_type TYPE zbdap_doc_type
      RETURNING VALUE(rt_comp) TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt
      RAISING   zcx_bdap_xbrl.
    METHODS save_adjust
      IMPORTING is_adj TYPE zbdap_adjust
      RAISING   zcx_bdap_xbrl.
    METHODS read_adjust
      IMPORTING iv_run_id TYPE zbdap_run_id
      RETURNING VALUE(rt_adj) TYPE STANDARD TABLE OF zbdap_adjust
      RAISING   zcx_bdap_xbrl.
    METHODS save_log
      IMPORTING iv_run_id TYPE zbdap_run_id
                it_log    TYPE zcl_bdap_xbrl_check=>tt_log
      RAISING   zcx_bdap_xbrl.
    METHODS lock_run
      IMPORTING iv_run_id TYPE zbdap_run_id
      RAISING   zcx_bdap_xbrl.
    METHODS finalize_run
      IMPORTING iv_run_id   TYPE zbdap_run_id
                iv_filename TYPE zbdap_filename
                iv_xml      TYPE string
      RAISING   zcx_bdap_xbrl.
ENDCLASS.

CLASS zcl_bdap_xbrl_store IMPLEMENTATION.

  METHOD create_run.
    DATA ls_run TYPE zbdap_run.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    ls_run = is_run.
    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    IF ls_run-status IS INITIAL.
      ls_run-status = lo_cust->get_conf( )-status_draft.
    ENDIF.
    TRY.
        ls_run-run_id = cl_system_uuid=>create_uuid_c32_static( ).
      CATCH cx_uuid_error.
        ls_run-run_id = |{ sy-datum }{ sy-uzeit }{ sy-uname }|.
    ENDTRY.
    GET TIME STAMP FIELD ls_run-created_on.
    INSERT zbdap_run FROM @ls_run.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl EXPORTING textid = zcx_bdap_xbrl=>store_failed.
    ENDIF.
    rv_run_id = ls_run-run_id.
    COMMIT WORK.
  ENDMETHOD.

  METHOD read_run.
    SELECT SINGLE run_id, bukrs, gjahr, doc_type, status, taxonomy_id, codice_bdap,
                  categories, wbs_pattern, rf_method, version_no, file_name, file_hash,
                  finalized_by, finalized_on, created_by, created_on, changed_by, changed_on
      FROM zbdap_run
      INTO CORRESPONDING FIELDS OF @rs_run
      WHERE run_id = @iv_run_id.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl EXPORTING textid = zcx_bdap_xbrl=>run_not_found.
    ENDIF.
  ENDMETHOD.

  METHOD save_values.
    DELETE FROM zbdap_value WHERE run_id = @iv_run_id.
    DATA lt_val TYPE STANDARD TABLE OF zbdap_value WITH DEFAULT KEY.
    DATA lv_line TYPE i.
    LOOP AT it_lines INTO DATA(ls).
      lv_line = lv_line + 1.
      APPEND VALUE #(
        run_id = iv_run_id
        line_id = lv_line
        xbrl_concept = ls-xbrl_concept
        xbrl_voce = ls-xbrl_voce
        period_type = ls-period_type
        amount_sap = ls-amount_sap
        amount_adj = ls-amount_adj
        amount_final = ls-amount_xbrl
        amount_comp = ls-amount_comp
        is_leaf = ls-is_leaf
        is_total = ls-is_total
        check_status = ls-check_status
        racct = ls-racct
        sheet_id = ls-sheet_id
        seqnr = ls-seqnr
        parent_seq = ls-parent_seq
        label = ls-label
      ) TO lt_val.
    ENDLOOP.
    IF lt_val IS NOT INITIAL.
      INSERT zbdap_value FROM TABLE @lt_val.
    ENDIF.
    COMMIT WORK.
  ENDMETHOD.

  METHOD read_values.
    SELECT xbrl_concept, xbrl_voce, period_type, amount_sap, amount_adj,
           amount_final AS amount_xbrl, amount_comp, is_leaf, is_total,
           check_status, racct, sheet_id, seqnr, parent_seq, label
      FROM zbdap_value
      INTO CORRESPONDING FIELDS OF TABLE @rt_lines
      WHERE run_id = @iv_run_id
      ORDER BY sheet_id, seqnr.
  ENDMETHOD.

  METHOD read_prev_final.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA lv_prev TYPE gjahr.
    DATA lv_final TYPE zbdap_run_status.
    DATA lv_run TYPE zbdap_run_id.
    DATA lt_run TYPE STANDARD TABLE OF zbdap_run WITH DEFAULT KEY.
    DATA ls_c TYPE zcl_bdap_xbrl_mapping=>ty_concept_amt.

    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    lv_final = lo_cust->get_conf( )-status_final.
    lv_prev = iv_gjahr - 1.
    SELECT run_id, bukrs, gjahr, doc_type, status
      FROM zbdap_run
      INTO CORRESPONDING FIELDS OF TABLE @lt_run
      UP TO 1 ROWS
      WHERE bukrs = @iv_bukrs
        AND gjahr = @lv_prev
        AND doc_type = @iv_doc_type
        AND status = @lv_final.
    READ TABLE lt_run INTO DATA(ls_run) INDEX 1.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    lv_run = ls_run-run_id.
    SELECT xbrl_concept, amount_final
      FROM zbdap_value
      INTO TABLE @DATA(lt_val)
      WHERE run_id = @lv_run
        AND xbrl_concept <> @space.
    LOOP AT lt_val INTO DATA(ls_val).
      ls_c-xbrl_concept = ls_val-xbrl_concept.
      ls_c-amount = ls_val-amount_final.
      INSERT ls_c INTO TABLE rt_comp.
    ENDLOOP.
  ENDMETHOD.

  METHOD save_adjust.
    INSERT zbdap_adjust FROM @is_adj.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl EXPORTING textid = zcx_bdap_xbrl=>store_failed.
    ENDIF.
    COMMIT WORK.
  ENDMETHOD.

  METHOD read_adjust.
    SELECT run_id, adj_id, xbrl_voce, xbrl_concept, amount, adj_type,
           motivation, doc_ref, created_by, created_on
      FROM zbdap_adjust
      INTO TABLE @rt_adj
      WHERE run_id = @iv_run_id.
  ENDMETHOD.

  METHOD save_log.
    DELETE FROM zbdap_log WHERE run_id = @iv_run_id.
    DATA lt_log TYPE STANDARD TABLE OF zbdap_log WITH DEFAULT KEY.
    DATA lv_id TYPE i.
    LOOP AT it_log INTO DATA(ls).
      lv_id = lv_id + 1.
      APPEND VALUE #(
        run_id = iv_run_id
        log_id = lv_id
        severity = ls-severity
        check_code = ls-check_code
        message_text = ls-message_text
        blocking = ls-blocking
      ) TO lt_log.
    ENDLOOP.
    IF lt_log IS NOT INITIAL.
      INSERT zbdap_log FROM TABLE @lt_log.
    ENDIF.
    COMMIT WORK.
  ENDMETHOD.

  METHOD lock_run.
    CALL FUNCTION 'ENQUEUE_E_TABLE'
      EXPORTING tabname = 'ZBDAP_RUN'
                varkey  = CONV rstable-varkey( iv_run_id )
      EXCEPTIONS foreign_lock = 1 OTHERS = 2.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl EXPORTING textid = zcx_bdap_xbrl=>lock_failed.
    ENDIF.
  ENDMETHOD.

  METHOD finalize_run.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA lv_final TYPE zbdap_run_status.
    DATA lv_ts TYPE timestampl.
    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    lv_final = lo_cust->get_conf( )-status_final.
    GET TIME STAMP FIELD lv_ts.
    UPDATE zbdap_run SET status = @lv_final,
                         file_name = @iv_filename,
                         finalized_by = @sy-uname,
                         finalized_on = @lv_ts
      WHERE run_id = @iv_run_id.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl EXPORTING textid = zcx_bdap_xbrl=>store_failed.
    ENDIF.
    COMMIT WORK.
  ENDMETHOD.

ENDCLASS.
