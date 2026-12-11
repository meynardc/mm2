# Run by "cmake -P" from apib11/ after doxygen: docstrings.h from the xml of doxygen (-DPYTHON=, -DDIR=)
file(GLOB class_xml "${DIR}/xml/class*xml")
file(GLOB struct_xml "${DIR}/xml/struct*xml")
execute_process(
  COMMAND "${PYTHON}" "${DIR}/makedoc.py" ${class_xml} ${struct_xml} "${DIR}/xml/namespaceMMVII.xml"
  OUTPUT_FILE "${DIR}/docstrings.h"
  RESULT_VARIABLE res)
if(NOT res EQUAL 0)
  file(REMOVE "${DIR}/docstrings.h")
  message(FATAL_ERROR "makedoc.py failed (${res})")
endif()
