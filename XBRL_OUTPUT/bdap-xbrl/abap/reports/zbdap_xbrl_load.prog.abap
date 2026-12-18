*"----------------------------------------------------------------------
*" Report: ZBDAP_XBRL_LOAD
*" Carica CSV di customizing mappando le colonne per nome campo.
*"----------------------------------------------------------------------
REPORT zbdap_xbrl_load.

PARAMETERS p_file TYPE string OBLIGATORY.
PARAMETERS p_tab  TYPE tabname OBLIGATORY.

START-OF-SELECTION.
  DATA lt_raw TYPE TABLE OF string.
  DATA lv_line TYPE string.
  DATA lt_fields TYPE TABLE OF string.
  DATA lt_header TYPE TABLE OF string.
  DATA lv_sep TYPE c LENGTH 1 VALUE ';'.
  DATA lr_tab TYPE REF TO data.
  DATA lr_line TYPE REF TO data.
  DATA lv_name TYPE string.
  FIELD-SYMBOLS <lt> TYPE STANDARD TABLE.
  FIELD-SYMBOLS <ls> TYPE any.
  FIELD-SYMBOLS <lv> TYPE any.

  cl_gui_frontend_services=>gui_upload(
    EXPORTING filename = p_file
    CHANGING  data_tab = lt_raw ).

  CREATE DATA lr_tab TYPE TABLE OF (p_tab).
  ASSIGN lr_tab->* TO <lt>.
  CREATE DATA lr_line TYPE (p_tab).
  ASSIGN lr_line->* TO <ls>.

  LOOP AT lt_raw INTO lv_line.
    IF sy-tabix = 1.
      SPLIT lv_line AT lv_sep INTO TABLE lt_header.
      CONTINUE.
    ENDIF.
    CLEAR <ls>.
    SPLIT lv_line AT lv_sep INTO TABLE lt_fields.
    LOOP AT lt_header INTO lv_name.
      CONDENSE lv_name NO-GAPS.
      TRANSLATE lv_name TO UPPER CASE.
      READ TABLE lt_fields INTO DATA(lv_val) INDEX sy-tabix.
      ASSIGN COMPONENT lv_name OF STRUCTURE <ls> TO <lv>.
      IF sy-subrc = 0.
        <lv> = lv_val.
      ENDIF.
    ENDLOOP.
    APPEND <ls> TO <lt>.
  ENDLOOP.

  MODIFY (p_tab) FROM TABLE <lt>.
  COMMIT WORK.
  MESSAGE |Record caricati: { lines( <lt> ) }| TYPE 'S'.
