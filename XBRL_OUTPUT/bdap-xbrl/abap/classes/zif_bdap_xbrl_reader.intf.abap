*"----------------------------------------------------------------------
*" Interface: ZIF_BDAP_XBRL_READER
*"----------------------------------------------------------------------
INTERFACE zif_bdap_xbrl_reader PUBLIC.

  TYPES: BEGIN OF ty_account_amount,
           racct  TYPE racct,
           amount TYPE zbdap_amount,
         END OF ty_account_amount.
  TYPES tt_account_amount TYPE STANDARD TABLE OF ty_account_amount WITH DEFAULT KEY.

  TYPES: BEGIN OF ty_read_params,
           bukrs      TYPE bukrs,
           gjahr      TYPE gjahr,
           doc_type   TYPE zbdap_doc_type,
           rldnr      TYPE fins_ledger,
           categories TYPE zbdap_category_list,
           wbs        TYPE ps_posid,
           reader_id  TYPE zbdap_reader_id,
         END OF ty_read_params.

  METHODS read_balances
    IMPORTING is_params TYPE ty_read_params
    RETURNING VALUE(rt_amounts) TYPE tt_account_amount
    RAISING   zcx_bdap_xbrl.

ENDINTERFACE.
