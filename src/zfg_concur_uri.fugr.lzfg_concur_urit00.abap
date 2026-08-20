*---------------------------------------------------------------------*
*    view related data declarations
*---------------------------------------------------------------------*
*...processing: ZAPI_CONCUR_URI.................................*
DATA:  BEGIN OF STATUS_ZAPI_CONCUR_URI               .   "state vector
         INCLUDE STRUCTURE VIMSTATUS.
DATA:  END OF STATUS_ZAPI_CONCUR_URI               .
CONTROLS: TCTRL_ZAPI_CONCUR_URI
            TYPE TABLEVIEW USING SCREEN '0001'.
*.........table declarations:.................................*
TABLES: *ZAPI_CONCUR_URI               .
TABLES: ZAPI_CONCUR_URI                .

* general table data declarations..............
  INCLUDE LSVIMTDT                                .
