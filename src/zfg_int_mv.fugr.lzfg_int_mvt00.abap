*---------------------------------------------------------------------*
*    view related data declarations
*---------------------------------------------------------------------*
*...processing: ZAPI_TOKEN......................................*
DATA:  BEGIN OF STATUS_ZAPI_TOKEN                    .   "state vector
         INCLUDE STRUCTURE VIMSTATUS.
DATA:  END OF STATUS_ZAPI_TOKEN                    .
CONTROLS: TCTRL_ZAPI_TOKEN
            TYPE TABLEVIEW USING SCREEN '0100'.
*.........table declarations:.................................*
TABLES: *ZAPI_TOKEN                    .
TABLES: *ZAPI_TOKENT                   .
TABLES: ZAPI_TOKEN                     .
TABLES: ZAPI_TOKENT                    .

* general table data declarations..............
  INCLUDE LSVIMTDT                                .
