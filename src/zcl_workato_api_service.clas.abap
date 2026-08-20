class ZCL_WORKATO_API_SERVICE definition
  public
  final
  create public .

public section.

  methods CONSTRUCTOR
    importing
      value(DATA_OUT) type ref to DATA
      value(LOG_OBJECT) type IF_BALI_HEADER_SETTER=>TY_OBJECT
      value(LOG_SUBOBJECT) type IF_BALI_HEADER_SETTER=>TY_SUBOBJECT .
  methods PROCESS_REQUEST
    importing
      value(INTERFACE_ID) type ZI_DE_INTF_ID
      value(URI_ID) type UXS_ATTRIBUTE_URI_ID
    returning
      value(E) type SYMSGTY .
  methods SHOW_REQUEST .
protected section.
private section.

  data PAYLOAD_REQUEST type JSON_STRING .
  constants MC_WORKATO_RFC type RVARI_VNAM value 'WKATO_DESTINATION' ##NO_TEXT.
  data MV_DESTINATION type RFCDEST .
  data MO_HTTP_CLIENT type ref to IF_HTTP_CLIENT .
  data MO_REST_CLIENT type ref to CL_REST_HTTP_CLIENT .
  data MO_LOG type ref to IF_BALI_LOG .
  constants MC_MESSAGEID type SYMSGID value 'ZX_WORKATO' ##NO_TEXT.
  data MV_INTFID type ZI_DE_INTF_ID .
  data MV_URI_ID type UXS_ATTRIBUTE_URI_ID .

  methods _GET_RFC_DESTINATION .
  methods _GET_HTTP_CLIENT
    returning
      value(RO_HTTP_CLIENT) type ref to IF_HTTP_CLIENT .
  methods _GET_REST_CLIENT
    importing
      value(IO_HTTP_CLIENT) type ref to IF_HTTP_CLIENT
    returning
      value(RO_REST_CLIENT) type ref to CL_REST_HTTP_CLIENT .
  methods _SET_REQUEST_HDR
    importing
      !IO_REST_CLIENT type ref to CL_REST_HTTP_CLIENT
    returning
      value(RV_TOKEN) type STRING .
  methods _GET_REQUEST_URI
    returning
      value(RV_URI) type STRING .
  methods _SEND_REQUEST
    returning
      value(RO_RESPONSE) type ref to IF_REST_ENTITY .
  methods _HANDLE_RESPONSE
    importing
      value(IO_RESPONSE) type ref to IF_REST_ENTITY .
  methods _SET_INTERFACE_DETAIL
    importing
      value(INTERFACE_ID) type ZI_DE_INTF_ID
      value(URI_ID) type UXS_ATTRIBUTE_URI_ID .
ENDCLASS.



CLASS ZCL_WORKATO_API_SERVICE IMPLEMENTATION.


  METHOD constructor.

    mo_log = zcl_workato_api_log=>application_log_instance( object    = log_object
                                                            subobject = log_subobject ).

    payload_request = /ui2/cl_json=>serialize( data        = data_out
*                                               compress    = abap_true  "Skip empty elements
                                               pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).

    _get_rfc_destination( ).

  ENDMETHOD.


  METHOD process_request.

    IF zcl_workato_api_log=>get_severity( ) NA 'EAX'.
      _set_interface_detail( interface_id = interface_id uri_id = uri_id ).
      DATA(lo_response) = _send_request( ).
      _handle_response( lo_response ).
    ENDIF.

    e = zcl_workato_api_log=>get_severity( ).

  ENDMETHOD.


  METHOD show_request.
    "Display request body in popup
    cl_demo_output=>display_json( payload_request ).
  ENDMETHOD.


  method _GET_HTTP_CLIENT.
    "Get existing client
    IF mo_http_client IS NOT INITIAL.
      ro_http_client = mo_http_client.
      RETURN.
    ENDIF.

    "Create HTTP client
    CALL METHOD cl_http_client=>create_by_destination
      EXPORTING
        destination              = mv_destination    " Logical destination (RFC)
      IMPORTING
        client                   = ro_http_client    " HTTP Client Abstraction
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
  endmethod.


  METHOD _get_request_uri.
    SELECT SINGLE FROM zapi_concur_uri
      FIELDS uri
      WHERE infid EQ @mv_intfid
        AND uri_id EQ @mv_uri_id
      INTO @rv_uri.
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


  METHOD _get_rfc_destination.
    "Get RFC destination for interface
    SELECT SINGLE low FROM tvarvc
     WHERE name EQ @mc_workato_rfc
      INTO @mv_destination.
    IF sy-subrc <> 0 OR mv_destination IS INITIAL.
      zcl_workato_api_log=>application_log_add_item( log    = mo_log
                                                     id     = mc_messageid
                                                     type   = if_bali_constants=>c_severity_error
                                                     number = 001
                                                     message_v1 = CONV #( mc_workato_rfc ) ).
      MESSAGE e001(zx_workato) WITH mc_workato_rfc.
    ENDIF.

  ENDMETHOD.


  METHOD _handle_response.

    "Leave when error
    IF zcl_workato_api_log=>get_severity( ) CA 'EAX'.
      RETURN.
    ENDIF.

    "Any response?
    IF io_response IS INITIAL.
      zcl_workato_api_log=>application_log_add_item( log    = mo_log
                                                     id     = mc_messageid
                                                     type   = if_bali_constants=>c_severity_error
                                                     number = 006 ).
      MESSAGE e006(zx_workato).
      RETURN.
    ENDIF.

    "Response
    DATA(ls_response) = |{ io_response->get_header_field( '~status_code' ) } { io_response->get_string_data( ) }|.

    "Message
    zcl_workato_api_log=>application_log_add_item( log        = mo_log
                                                   id         = mc_messageid
                                                   type       = if_bali_constants=>c_severity_information
                                                   number     = 008
                                                   message_v1 = CONV #( ls_response ) ).
    MESSAGE i008(zx_workato) WITH ls_response.

    "HTTP status
    DATA(lv_status) = CONV char3( io_response->get_header_field( '~status_code' ) ).
    CASE lv_status.
      WHEN '200' OR '204'.  "OK

        "Message
        zcl_workato_api_log=>application_log_add_item( log    = mo_log
                                                       id     = mc_messageid
                                                       type   = if_bali_constants=>c_severity_status
                                                       number = 009 ).
        MESSAGE s009(zx_workato).

      WHEN OTHERS.

        "Message
        zcl_workato_api_log=>application_log_add_item( log        = mo_log
                                                       id         = mc_messageid
                                                       type       = if_bali_constants=>c_severity_error
                                                       number     = 007
                                                       message_v1 = CONV #( lv_status ) ).
        MESSAGE e007(zx_workato) WITH lv_status.

    ENDCASE.
  ENDMETHOD.


  METHOD _send_request.
    "Get HTTP clients
    DATA(lo_http_client) = _get_http_client( ).
    DATA(lo_rest_client) = _get_rest_client( lo_http_client ).

    "Client available?
    IF NOT ( lo_http_client IS BOUND AND lo_rest_client IS BOUND ).
      zcl_workato_api_log=>application_log_add_item( log    = mo_log
                                                     id     = mc_messageid
                                                     type   = if_bali_constants=>c_severity_error
                                                     number = 004 ).
      MESSAGE e004(zx_workato).
      RETURN.
    ENDIF.

    "Set Request Header
    DATA(lv_token) = _set_request_hdr( lo_rest_client ).
    IF lv_token IS INITIAL.
      zcl_workato_api_log=>application_log_add_item( log        = mo_log
                                                     id         = mc_messageid
                                                     type       = if_bali_constants=>c_severity_error
                                                     number     = 010
                                                     message_v1 = CONV #( mv_intfid ) ).
      MESSAGE e010(zx_workato) WITH mv_intfid.
      RETURN.
    ENDIF.

    "Set Request URL
    cl_http_utility=>set_request_uri( request = lo_http_client->request
                                      uri     = _get_request_uri( ) ).

    "Set request body (JSON)
    DATA(lo_request) = lo_rest_client->if_rest_client~create_request_entity( ).
    lo_request->set_string_data( payload_request ).

    "POST request
    TRY.
        lo_rest_client->if_rest_resource~post( lo_request ).
      CATCH cx_rest_client_exception INTO DATA(lx_rest_client).
        DATA(lv_error_text) = lx_rest_client->get_text( ).
        zcl_workato_api_log=>application_log_add_item( log        = mo_log
                                                       id         = mc_messageid
                                                       type       = if_bali_constants=>c_severity_error
                                                       number     = 008
                                                       message_v1 = CONV #( lv_error_text ) ).
        MESSAGE e008(zx_workato) WITH lv_error_text.

        lo_http_client->get_last_error( IMPORTING message = DATA(lv_message) ).
        zcl_workato_api_log=>application_log_add_item( log    = mo_log
                                                       id     = mc_messageid
                                                       type   = if_bali_constants=>c_severity_error
                                                       number = 005 ).
        MESSAGE e005(zx_workato).
        RETURN.
    ENDTRY.

    "Collect response
    ro_response = lo_rest_client->if_rest_client~get_response_entity( ).

  ENDMETHOD.


  METHOD _set_request_hdr.

    "Get API token
    DATA(lo_token) = NEW zcl_api_token( mv_intfid ).
    rv_token = lo_token->get_token( ).
    IF rv_token IS INITIAL.
      RETURN.
    ENDIF.

    "Set Headers
    IF lo_token->mv_use_bearer IS INITIAL.
      "API token
      CALL METHOD io_rest_client->if_rest_client~set_request_header
        EXPORTING
          iv_name  = 'API-TOKEN'       "#EC NOTEXT
          iv_value = rv_token.
    ELSE.
      "OAuth or JWT token
      CALL METHOD io_rest_client->if_rest_client~set_request_header
        EXPORTING
          iv_name  = 'Authorization'       "#EC NOTEXT
          iv_value = rv_token.
    ENDIF.

    CALL METHOD io_rest_client->if_rest_client~set_request_header
      EXPORTING
        iv_name  = 'Connection'       "#EC NOTEXT
        iv_value = 'keep-alive'.

    CALL METHOD io_rest_client->if_rest_client~set_request_header
      EXPORTING
        iv_name  = 'Accept'           "#EC NOTEXT
        iv_value = '*/*'.
  ENDMETHOD.


  METHOD _set_interface_detail.
    mv_intfid = interface_id.
    mv_uri_id = uri_id.
  ENDMETHOD.
ENDCLASS.
