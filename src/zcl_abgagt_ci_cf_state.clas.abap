CLASS zcl_abgagt_ci_cf_state DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS get_version RETURNING VALUE(rv_version) TYPE string.
ENDCLASS.
CLASS zcl_abgagt_ci_cf_state IMPLEMENTATION.
  METHOD get_version.
    " CF_COMMAND_FIXTURE: only the conflict runner owns this method.
    rv_version = `BASE`.
  ENDMETHOD.
ENDCLASS.
