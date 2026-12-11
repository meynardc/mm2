# Run by "cmake -P" (needs CMake >= 3.19, string(JSON)): conda install of the tools of apib11 in the
# environment of the build (-DCONDA= -DPREFIX= -DPACKAGES=). A dry run comes first: if it would
# change a package already installed (gdal, proj, pdal... would make libP2007 inconsistent) nothing is installed.
execute_process(COMMAND "${CONDA}" install -p "${PREFIX}" --dry-run --json -y ${PACKAGES}
                OUTPUT_VARIABLE out RESULT_VARIABLE res ERROR_VARIABLE err)
if(NOT res EQUAL 0)
  message(FATAL_ERROR "conda cannot solve the installation of ${PACKAGES} in ${PREFIX}:\n${out}\n${err}")
endif()

string(JSON nb_unlink ERROR_VARIABLE e LENGTH "${out}" actions UNLINK)
if(e)
  set(nb_unlink 0)
endif()
if(nb_unlink GREATER 0)
  set(changed "")
  math(EXPR last "${nb_unlink}-1")
  foreach(k RANGE ${last})
    string(JSON name GET "${out}" actions UNLINK ${k} name)
    string(JSON ver GET "${out}" actions UNLINK ${k} version)
    list(APPEND changed "${name} ${ver}")
  endforeach()
  string(REPLACE ";" "\n  " changed "${changed}")
  message(FATAL_ERROR "Not installed: it would change packages already present in ${PREFIX}:\n  ${changed}\n"
          "Decide by hand (conda install -p ${PREFIX} ${PACKAGES}); libP2007 would have to be rebuilt.")
endif()

string(JSON nb_link ERROR_VARIABLE e LENGTH "${out}" actions LINK)
if(e OR nb_link EQUAL 0)
  message(STATUS "Nothing to install: ${PACKAGES} already in ${PREFIX}")
  return()
endif()
execute_process(COMMAND "${CONDA}" install -p "${PREFIX}" -y ${PACKAGES} RESULT_VARIABLE res)
if(NOT res EQUAL 0)
  message(FATAL_ERROR "conda install failed (${res})")
endif()
