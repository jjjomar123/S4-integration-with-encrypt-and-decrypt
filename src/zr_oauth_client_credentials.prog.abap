*&---------------------------------------------------------------------*
*& Report ZR_OAUTH_CLIENT_CREDENTIALS
*&---------------------------------------------------------------------*
*& Update OAuth Client Cedentials for OAuth Token retrieval (Workato)
*&---------------------------------------------------------------------*
REPORT zr_oauth_client_credentials.

PARAMETERS: p_inf TYPE zi_de_intf_id OBLIGATORY,
            p_cid TYPE cbo_text64 OBLIGATORY,
            p_csc TYPE cbo_text64 OBLIGATORY.

START-OF-SELECTION.

  NEW zcl_api_token( p_inf )->set_oauth_cc(
    EXPORTING
      iv_client_id     = p_cid                 " OAuth Client ID
      iv_client_secret = p_csc                 " OAuth Client Secret
    RECEIVING
      rv_failed        = DATA(lv_failed)                 " Indicator: Update Failed
  ).

END-OF-SELECTION.

  IF lv_failed IS INITIAL.
    MESSAGE 'Client credentials stored successfully' TYPE 'I' DISPLAY LIKE 'S'.
  ELSE.
    MESSAGE 'Error storing credentials' TYPE 'I' DISPLAY LIKE 'E'.
  ENDIF.
