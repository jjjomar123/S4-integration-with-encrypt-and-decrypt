class ZCL_WORKATO_API_LOG definition
  public
  final
  create public .

public section.

  class-methods APPLICATION_LOG_INSTANCE
    importing
      !OBJECT type IF_BALI_HEADER_SETTER=>TY_OBJECT
      !SUBOBJECT type IF_BALI_HEADER_SETTER=>TY_SUBOBJECT
      !EXTERNAL_ID type IF_BALI_HEADER_SETTER=>TY_EXTERNAL_ID optional
      !EXPIRY_DATE type IF_BALI_HEADER_SETTER=>TY_EXPIRY_DATE optional
      !RETENTION type I default 5
      !KEEP_UNTIL_EXPIRY type IF_BALI_HEADER_SETTER=>TY_KEEP_UNTIL_EXPIRY default 'X'
    returning
      value(LOG) type ref to IF_BALI_LOG .
  class-methods APPLICATION_LOG_ADD_BAPIRET
    importing
      !LOG type ref to IF_BALI_LOG
      !MESSAGE_LOG type BAPIRETTAB
      !JOBLOG type IF_BALI_LOG_DB=>TY_ASSIGN_TO_CURR_APPJOB optional .
  class-methods APPLICATION_LOG_ADD_BEHV
    importing
      !LOG type ref to IF_BALI_LOG
      !BEHV_MESSAGE type ref to IF_ABAP_BEHV_MESSAGE
      !JOBLOG type IF_BALI_LOG_DB=>TY_ASSIGN_TO_CURR_APPJOB optional .
  class-methods APPLICATION_LOG_ADD_ITEM
    importing
      !LOG type ref to IF_BALI_LOG
      !ID type SYMSGID
      !TYPE type SYMSGTY
      !NUMBER type SYMSGNO
      !MESSAGE_V1 type SYMSGV optional
      !MESSAGE_V2 type SYMSGV optional
      !MESSAGE_V3 type SYMSGV optional
      !MESSAGE_V4 type SYMSGV optional
      !JOBLOG type IF_BALI_LOG_DB=>TY_ASSIGN_TO_CURR_APPJOB optional .
  class-methods GET_SEVERITY
    returning
      value(RV_SEVERITY) type SYMSGTY .
  PROTECTED SECTION.
private section.

  class-data MV_SEVERITY type SYMSGTY .
ENDCLASS.



CLASS ZCL_WORKATO_API_LOG IMPLEMENTATION.


  METHOD application_log_add_bapiret.

    "Add bapi return messages to application log
    TRY.

        log->add_messages_from_bapirettab( message_log ).

        cl_bali_log_db=>get_instance( )->save_log(
          log                        = log
          assign_to_current_appl_job = joblog ).

      CATCH cx_bali_runtime INTO DATA(e).
        DATA(logerror) = e->get_text( ).
    ENDTRY.

  ENDMETHOD.


  METHOD application_log_add_behv.

    "Add behavior definition messages to application log
    TRY.

        log->add_abap_behavior_message( behv_message ).

        cl_bali_log_db=>get_instance( )->save_log(
          log                        = log
          assign_to_current_appl_job = joblog ).

      CATCH cx_bali_runtime INTO DATA(e).
        DATA(logerror) = e->get_text( ).
    ENDTRY.

  ENDMETHOD.


  METHOD application_log_add_item.

    "Add custom messages to application log
    TRY.

        mv_Severity = type.

        DATA(newmessage) = cl_bali_message_setter=>create(
          severity   = type
          id         = id
          number     = number
          variable_1 = message_v1
          variable_2 = message_v2
          variable_3 = message_v3
          variable_4 = message_v4 ).

        log->add_item( newmessage ).

        cl_bali_log_db=>get_instance( )->save_log(
          log                        = log
          assign_to_current_appl_job = joblog ).

      CATCH cx_bali_runtime INTO DATA(e).
        DATA(logerror) = e->get_text( ).
    ENDTRY.

  ENDMETHOD.


  METHOD application_log_instance.

    "Instantiate the application log
    TRY.

        log = cl_bali_log=>create( ).

        DATA(header) = cl_bali_header_setter=>create(
          object      = object
          subobject   = subobject
          external_id = external_id ).

        header->set_expiry(
          expiry_date       = CONV #( cl_abap_context_info=>get_system_date( ) + retention )
          keep_until_expiry = keep_until_expiry ).

        log->set_header( header ).

      CATCH cx_bali_runtime INTO DATA(e).
        DATA(logerror) = e->get_text( ).
    ENDTRY.

  ENDMETHOD.


  METHOD get_severity.
    rv_severity = mv_severity.
  ENDMETHOD.
ENDCLASS.
