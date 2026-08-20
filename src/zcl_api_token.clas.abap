class ZCL_API_TOKEN definition
  public
  final
  create public .

public section.

  data MV_USE_BEARER type ABAP_BOOL .

  methods CONSTRUCTOR
    importing
      !IV_INTF_ID type ZI_DE_INTF_ID .
  methods SET_OAUTH_CC
    importing
      !IV_CLIENT_ID type CBO_TEXT64
      !IV_CLIENT_SECRET type CBO_TEXT64
    returning
      value(RV_FAILED) type ABAP_BOOL .
  methods GET_TOKEN
    returning
      value(RV_TOKEN) type STRING .
  PROTECTED SECTION.
private section.

  types:
    BEGIN OF ty_token,
             infid TYPE zi_de_intf_id,
             edate TYPE zi_de_token_end_date,
             etime TYPE zi_de_token_end_time,
             token TYPE zi_de_api_token,
             autho TYPE zi_de_bearer_token,
           END OF ty_token .
  types:
    tt_token TYPE STANDARD TABLE OF ty_token .

  data MV_INTF_ID type ZI_DE_INTF_ID .
  data MT_TOKEN type TT_TOKEN .
  data MV_DESTINATION type RFCDEST .
  data MO_HTTP_CLIENT type ref to IF_HTTP_CLIENT .
  data MO_REST_CLIENT type ref to CL_REST_HTTP_CLIENT .
  data MC_ENCRYPTION_KEY type XSTRING value '7BAB7376AB80995FF08CD0DF4CC0281D' ##NO_TEXT.

  methods _GET_BEARER_TOKEN
    importing
      !IV_INTF_ID type ZI_DE_INTF_ID
    returning
      value(RV_TOKEN) type STRING .
  methods _GET_VALID_TOKEN
    importing
      !IV_INTF_ID type ZI_DE_INTF_ID
    returning
      value(RV_TOKEN) type STRING .
  methods _GET_HTTP_CLIENT
    returning
      value(RO_HTTP_CLIENT) type ref to IF_HTTP_CLIENT .
  methods _GET_REST_CLIENT
    importing
      !IO_HTTP_CLIENT type ref to IF_HTTP_CLIENT
    returning
      value(RO_REST_CLIENT) type ref to CL_REST_HTTP_CLIENT .
  methods _GET_API_TOKEN
    importing
      !IV_INTF_ID type ZI_DE_INTF_ID
    returning
      value(RV_TOKEN) type ZI_DE_API_TOKEN .
  methods _GET_OAUTH_CC
    exporting
      !EV_CLIENT_ID type CBO_TEXT64
      !EV_CLIENT_SECRET type CBO_TEXT64 .
  methods _ENCRYPT_DATA
    importing
      !IV_DATA type STRING
    returning
      value(RV_CIPHERTEXT) type XSTRING .
  methods _DECRYPT_DATA
    importing
      value(IV_CIPHERTEXT) type XSTRING
    returning
      value(EV_DATA) type STRING .
  methods _SET_REQUEST_HDR
    importing
      !IO_REST_CLIENT type ref to CL_REST_HTTP_CLIENT .
  methods _SAVE_NEW_TOKEN
    importing
      !IV_TOKEN type ZI_DE_BEARER_TOKEN
      !IV_EXPIRATION type I .
ENDCLASS.



CLASS ZCL_API_TOKEN IMPLEMENTATION.


  METHOD constructor.

    "Save interface ID
    mv_intf_id = iv_intf_id.

    "Get valid tokens
    SELECT infid, edate, etime, token, autho
      FROM zapi_token
     WHERE infid NE @space
      INTO TABLE @mt_token.
    IF sy-subrc = 0.
      SORT mt_token BY infid.
    ENDIF.

    "Determine if a bearer token is to be used (instead of API token)
    DATA(lv_name) = CONV rvari_vnam( iv_intf_id && '_INT_USE_OAUTH' ).
    SELECT SINGLE low FROM tvarvc
     WHERE name = @lv_name
       AND type = 'P'
       AND numb = 0000
      INTO @mv_use_bearer.
    IF sy-subrc <> 0 OR mv_use_bearer IS INITIAL.
      mv_use_bearer = abap_false.
    ENDIF.

    "Get RFC destination for API
    CLEAR lv_name.
    lv_name = iv_intf_id && '_INT_DESTINATION'.
    SELECT SINGLE low FROM tvarvc
     WHERE name = @lv_name
       AND type = 'P'
       AND numb = 0000
      INTO @mv_destination.
    IF sy-subrc <> 0 OR mv_destination IS INITIAL.
      "Not found -> will result in error
    ENDIF.

  ENDMETHOD.


  METHOD get_token.

    IF mv_use_bearer IS INITIAL.
      rv_token = _get_api_token( mv_intf_id ).
    ELSE.
      rv_token = _get_bearer_token( mv_intf_id ).
    ENDIF.

  ENDMETHOD.


  METHOD set_oauth_cc.

    "Encrypt credentials
    DATA(ls_oauth) = VALUE zapi_oauth(
        mandt         = sy-mandt
        infid         = mv_intf_id
        client_id     = _encrypt_data( CONV #( iv_client_id ) )
        client_secret = _encrypt_data( CONV #( iv_client_secret ) )
    ).

    "Save credentials to DB
    MODIFY zapi_oauth FROM ls_oauth.
    IF sy-subrc <> 0.
      rv_failed = abap_true.
    ENDIF.

  ENDMETHOD.


  METHOD _decrypt_data.

    DATA: lt_binary TYPE STANDARD TABLE OF x255,
          lv_length TYPE i.

    TRY.
        "Decrypt data
        cl_sec_sxml_writer=>decrypt(
          EXPORTING
            ciphertext = iv_ciphertext
            key        = mc_encryption_key
            algorithm  = cl_sec_sxml_writer=>co_aes128_algorithm
          IMPORTING
            plaintext  = DATA(lv_decrypted) ).
      CATCH cx_sec_sxml_encrypt_error INTO DATA(lx_error).
        DATA(lv_error) = lx_error->get_longtext( ).
        RETURN.
    ENDTRY.

    "Convert xstring to binary
    CLEAR: lv_length, lt_binary.
    CALL FUNCTION 'SCMS_XSTRING_TO_BINARY'
      EXPORTING
        buffer        = lv_decrypted
      IMPORTING
        output_length = lv_length
      TABLES
        binary_tab    = lt_binary.

    "Binary to string
    CALL FUNCTION 'SCMS_BINARY_TO_STRING'
      EXPORTING
        input_length = lv_length
      IMPORTING
        text_buffer  = ev_data
      TABLES
        binary_tab   = lt_binary
      EXCEPTIONS
        failed       = 1
        OTHERS       = 2.
    IF sy-subrc <> 0.
      "Failed
    ENDIF.

  ENDMETHOD.


  METHOD _encrypt_data.

    "Converting the data to xstring
    TRY.
        DATA(lv_data_xstr) = cl_bcs_convert=>string_to_xstring( iv_string = iv_data ).
      CATCH cx_bcs INTO DATA(lx_bcs).
        DATA(lv_error) = lx_bcs->get_longtext( ).
        RETURN.
    ENDTRY.

    "Encrypt the data using the key
    cl_sec_sxml_writer=>encrypt(
      EXPORTING
        plaintext =  lv_data_xstr
        key       =  mc_encryption_key
        algorithm =  cl_sec_sxml_writer=>co_aes128_algorithm
      IMPORTING
        ciphertext = rv_ciphertext ).

  ENDMETHOD.


  METHOD _GET_API_TOKEN.

    rv_token = _get_valid_token( iv_intf_id ).

  ENDMETHOD.


  METHOD _get_bearer_token.

* Token Expiration Value (Seconds)
    DATA: lv_token_expiration TYPE i.

* Get stored token (when valid)
    rv_token = _get_valid_token( iv_intf_id ).
    IF rv_token IS NOT INITIAL.
      CONCATENATE 'Bearer' rv_token INTO rv_token SEPARATED BY space. "#EC NOTEXT
      RETURN.
    ENDIF.

* Get HTTP client
    DATA(lo_http_client) = _get_http_client( ).

* Client available?
    IF lo_http_client IS NOT BOUND.
      RETURN.
    ENDIF.

* Set the URI for login
    DATA(lv_uri) = CONV string( '/oauth2/token' ). "OAuth Token request URI
    cl_http_utility=>set_request_uri( request = lo_http_client->request
                                      uri     = lv_uri ).

* Get OAuth Credentials
    _get_oauth_cc( IMPORTING ev_client_id     = DATA(lv_client_id)
                             ev_client_secret = DATA(lv_client_secret) ).

* Set request form fields
    DATA(lt_form_data) = VALUE tihttpnvp(
       ( name = 'client_id'     value = lv_client_id )
       ( name = 'client_secret' value = lv_client_secret )
       ( name = 'grant_type'    value = 'client_credentials' )
    ).
    lo_http_client->request->set_form_fields( fields = lt_form_data ).

* Get REST Client
    DATA(lo_rest_client) = _get_rest_client( lo_http_client ).

* Client available?
    IF lo_rest_client IS NOT BOUND.
      RETURN.
    ENDIF.

* Set Request Header
    _set_request_hdr( lo_rest_client ).

* Get request entity
    DATA(lo_request) = lo_rest_client->if_rest_client~create_request_entity( ).

* POST request to get OAuth token
    TRY.
        lo_rest_client->if_rest_resource~post( lo_request ).
      CATCH cx_rest_client_exception INTO DATA(lx_rest_client).
        DATA(lv_error_text) = lx_rest_client->get_text( ).
        "Debug
        lo_http_client->get_last_error( IMPORTING message = DATA(lv_message) ).
        RETURN.
    ENDTRY.

* HTTP response
    DATA(lo_response) = lo_rest_client->if_rest_client~get_response_entity( ).

* Generates ABAP reference from JSON return string
    DATA(lr_response) = /ui2/cl_json=>generate( json = lo_response->get_string_data( ) ).
    IF lr_response IS NOT BOUND.
      "Error
      RETURN.
    ENDIF.

* HTTP return status
    DATA(http_status) = lo_response->get_header_field( '~status_code' ).
    IF http_status = '200'.

      "Process response
      ASSIGN lr_response->* TO FIELD-SYMBOL(<ls_response>).

      "Data access for response
      DATA(lo_data_access) = /ui2/cl_data_access=>create( iv_data = <ls_response> ).

      "Get token
      lo_data_access->at('access_token')->value( IMPORTING ev_data = rv_token ). "#EC NOTEXT

      "Get expiration value (seconds)
      lo_data_access->at('expires_in')->value( IMPORTING ev_data = lv_token_expiration ). "#EC NOTEXT

      "Save token to DB
      _save_new_token( iv_token       = CONV #( rv_token )
                       iv_expiration  = lv_token_expiration ).

      "Bearer token
      CONCATENATE 'Bearer' rv_token INTO rv_token SEPARATED BY space. "#EC NOTEXT

    ENDIF.

  ENDMETHOD.


  METHOD _get_http_client.

    "Get existing client
    IF mo_http_client IS NOT INITIAL.
      ro_http_client = mo_http_client.
      RETURN.
    ENDIF.

    "Create HTTP client
    CALL METHOD cl_http_client=>create_by_destination
      EXPORTING
        destination              = me->mv_destination    " Logical destination (RFC)
      IMPORTING
        client                   = ro_http_client        " HTTP Client Abstraction
      EXCEPTIONS
        argument_not_found       = 1
        destination_not_found    = 2
        destination_no_authority = 3
        plugin_not_active        = 4
        internal_error           = 5
        OTHERS                   = 6.
    IF sy-subrc <> 0.
      FREE ro_http_client.
      RETURN.
    ENDIF.

    "Set HTTP version 1.1
    ro_http_client->request->set_version( if_http_request=>co_protocol_version_1_1 ).

    "Set client attribute
    mo_http_client = ro_http_client.

  ENDMETHOD.


  METHOD _get_oauth_cc.

    "Get OAuth credentials (encrypted)
    SELECT SINGLE client_id, client_secret
      INTO @DATA(ls_cc) FROM zapi_oauth
     WHERE infid = @mv_intf_id.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    "Decrypt
    ev_client_id     = _decrypt_data( ls_cc-client_id ).
    ev_client_secret = _decrypt_data( ls_cc-client_secret ).

  ENDMETHOD.


  METHOD _get_rest_client.

    "Get existing client
    IF mo_rest_client IS NOT INITIAL.
      ro_rest_client = mo_rest_client.
      RETURN.
    ENDIF.

    "Create rest object using http client
    IF io_http_client IS BOUND.
      ro_rest_client = NEW #( io_http_client ).
    ENDIF.

    "Set client attribute
    mo_rest_client = ro_rest_client.

  ENDMETHOD.


  METHOD _get_valid_token.

    "Get stored token for this interface
    READ TABLE mt_token INTO DATA(ls_api_token)
      WITH KEY infid = iv_intf_id.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    "Check token validity
    IF ls_api_token-edate GT sy-datum.
      "Valid token; use this one
      IF mv_use_bearer IS INITIAL.
        rv_token = ls_api_token-token.
      ELSE.
        rv_token = ls_api_token-autho.
      ENDIF.
      RETURN.
    ENDIF.

    "Validity ends today
    IF ls_api_token-edate EQ sy-datum AND ls_api_token-etime GE sy-uzeit.
      "Still valid; use this one
      IF mv_use_bearer IS INITIAL.
        rv_token = ls_api_token-token.
      ELSE.
        rv_token = ls_api_token-autho.
      ENDIF.
      RETURN.
    ENDIF.

    "Expired; delete token
    DELETE zapi_token FROM ls_api_token.
    IF sy-subrc <> 0.
      "Failed
    ENDIF.

  ENDMETHOD.


  METHOD _save_new_token.

    "Prepare expiration timestamp calculation
    DATA(lv_end_date) = sy-datum.
    DATA(lv_end_time) = sy-uzeit.

    "Add expiration
    TRY.
        CALL METHOD cl_abap_tstmp=>td_add
          EXPORTING
            date     = lv_end_date
            time     = lv_end_time
            secs     = iv_expiration
          IMPORTING
            res_date = lv_end_date
            res_time = lv_end_time.
      CATCH cx_parameter_invalid_type.
      CATCH cx_parameter_invalid_range.
        RETURN.
    ENDTRY.

    "Set expiration date and time (expiration minus 5 minutes to be sure)
    DATA(lv_edate) = sy-datum.
    DATA(lv_etime) = sy-uzeit.
    CALL FUNCTION 'START_TIME_DETERMINE'
      EXPORTING
        duration                   = 5
        unit                       = 'MIN'
      IMPORTING
        start_date                 = lv_edate
        start_time                 = lv_etime
      CHANGING
        end_date                   = lv_end_date
        end_time                   = lv_end_time
      EXCEPTIONS
        factory_calendar_not_found = 1
        date_out_of_calendar_range = 2
        date_not_valid             = 3
        unit_conversion_error      = 4
        si_unit_missing            = 5
        parameters_not_valid       = 6
        OTHERS                     = 7.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    "Token record
    DATA(ls_api_token) = VALUE zapi_token( mandt = sy-mandt
                                           infid = mv_intf_id ).

    "Get stored token entry for this interface
    READ TABLE mt_token INTO DATA(ls_token)
      WITH KEY infid = mv_intf_id.
    IF sy-subrc = 0.
      MOVE-CORRESPONDING ls_token TO ls_api_token.
    ENDIF.

    "Set new data
    ls_api_token-edate = lv_edate.
    ls_api_token-etime = lv_etime.
    ls_api_token-autho = iv_token.

    "Save token to database
    MODIFY zapi_token FROM ls_api_token.
    IF sy-subrc <> 0.
      "Bummer
    ENDIF.

  ENDMETHOD.


  METHOD _set_request_hdr.

    CALL METHOD io_rest_client->if_rest_client~set_request_header
      EXPORTING
        iv_name  = 'Connection'       "#EC NOTEXT
        iv_value = 'keep-alive'.

    CALL METHOD io_rest_client->if_rest_client~set_request_header
      EXPORTING
        iv_name  = 'Accept'           "#EC NOTEXT
        iv_value = '*/*'.

        "Content type is set bij SAP's http client

  ENDMETHOD.
ENDCLASS.
