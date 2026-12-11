# Python API of MMVII (pybind11). Subdirectory of the main build, never configured alone:
#   ninja apib11        builds the module _MMVII in apib11/ (or APIB11_OUTPUT_DIR); PYTHONPATH=<repo>/apib11 then runs it
#   ninja apib11_deps   conda install of the missing tools (python pip doxygen pybind11 numpy), then reconfigure
# The tools are looked for here without failing: the configure of MMVII does not need them, only "ninja apib11" does.
if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
  message(FATAL_ERROR "apib11 is built from the main CMakeLists.txt: cmake -S .. then ninja apib11")
endif()

set(APIB11_OUTPUT_DIR "${CMAKE_CURRENT_SOURCE_DIR}" CACHE PATH "directory of the python module _MMVII (setup.py gives its own; MMVII.py is copied there if not this directory)")
set(APIB11_PACKAGES python pip doxygen pybind11 numpy)

# ---- Python of the conda environment (cached prefix, works outside the activated environment), else the one found by CMake
if(MMVII_DEPS STREQUAL "conda" AND NOT Python_EXECUTABLE)
  find_program(APIB11_CONDA_PYTHON NAMES python3 python python.exe
               PATHS "${MMVII_CONDA_PREFIX}" "${MMVII_CONDA_PREFIX}/bin" NO_DEFAULT_PATH)
  if(APIB11_CONDA_PYTHON)
    set(Python_EXECUTABLE "${APIB11_CONDA_PYTHON}")
  endif()
endif()
find_package(Python COMPONENTS Interpreter Development.Module QUIET)

# ---- pybind11 (conda package, or pip package of that Python, through its cmake directory)
set(PYBIND11_FINDPYTHON ON)
if(Python_EXECUTABLE)
  execute_process(COMMAND "${Python_EXECUTABLE}" -m pybind11 --cmakedir
                  OUTPUT_VARIABLE apib11_pybind11_dir OUTPUT_STRIP_TRAILING_WHITESPACE
                  RESULT_VARIABLE apib11_pybind11_res ERROR_QUIET)
  if(apib11_pybind11_res EQUAL 0 AND NOT pybind11_DIR)
    set(pybind11_DIR "${apib11_pybind11_dir}" CACHE PATH "pybind11 cmake directory" FORCE)
  endif()
endif()
find_package(pybind11 CONFIG QUIET)

# ---- doxygen (docstrings of the module)
find_package(Doxygen QUIET)

set(apib11_missing "")
if(NOT Python_Interpreter_FOUND)
  list(APPEND apib11_missing "python")
elseif(NOT Python_Development.Module_FOUND)
  list(APPEND apib11_missing "python (development files)")
endif()
if(NOT pybind11_FOUND)
  list(APPEND apib11_missing "pybind11")
endif()
if(NOT DOXYGEN_FOUND)
  list(APPEND apib11_missing "doxygen")
endif()

string(REPLACE ";" " " apib11_pkg_text "${APIB11_PACKAGES}")

# ---- apib11_deps : install the missing tools (conda only), refused if it would change an installed package
set(apib11_conda_hints "${MMVII_CONDA_PREFIX}/../../bin" "${MMVII_CONDA_PREFIX}/../../condabin"
                       "${MMVII_CONDA_PREFIX}/../../Scripts" "${MMVII_CONDA_PREFIX}/bin")
if(DEFINED ENV{CONDA_EXE})
  get_filename_component(apib11_conda_exe_dir "$ENV{CONDA_EXE}" DIRECTORY)
  list(INSERT apib11_conda_hints 0 "${apib11_conda_exe_dir}")
endif()
if(NOT EXAMPLE_VERSION_INFO)
  set(EXAMPLE_VERSION_INFO "0.0.0")  # setup.py gives the real one
endif()
if(MMVII_DEPS STREQUAL "conda")
  find_program(APIB11_CONDA NAMES conda conda.exe conda.bat HINTS ${apib11_conda_hints})
  if(APIB11_CONDA)
    add_custom_target(apib11_deps
      COMMAND ${CMAKE_COMMAND} -DCONDA=${APIB11_CONDA} -DPREFIX=${MMVII_CONDA_PREFIX}
              "-DPACKAGES=${APIB11_PACKAGES}" -P ${CMAKE_CURRENT_SOURCE_DIR}/apib11_deps.cmake
      COMMAND ${CMAKE_COMMAND} ${CMAKE_BINARY_DIR}
      COMMENT "Installing the tools of apib11 in ${MMVII_CONDA_PREFIX}, then reconfiguring"
      USES_TERMINAL VERBATIM)
  endif()
endif()
if(NOT TARGET apib11_deps)
  file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/apib11_deps_none.cmake
       "message(FATAL_ERROR \"apib11_deps needs MMVII_DEPS=conda and the conda command. Install: ${apib11_pkg_text}, then reconfigure\")\n")
  add_custom_target(apib11_deps COMMAND ${CMAKE_COMMAND} -P ${CMAKE_CURRENT_BINARY_DIR}/apib11_deps_none.cmake)
endif()

# ---- missing tool: apib11 only says what to do, the configure stays successful
if(apib11_missing)
  string(REPLACE ";" ", " apib11_missing_text "${apib11_missing}")
  string(REPLACE ";" " " apib11_pkg_text "${APIB11_PACKAGES}")
  message(STATUS "apib11 not available (missing: ${apib11_missing_text}), see: ninja apib11_deps")
  file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/apib11_missing.cmake
       "message(FATAL_ERROR \"apib11: missing ${apib11_missing_text}. Run: ninja apib11_deps (conda install of ${apib11_pkg_text}, then reconfigure)\")\n")
  add_custom_target(apib11 COMMAND ${CMAKE_COMMAND} -P ${CMAKE_CURRENT_BINARY_DIR}/apib11_missing.cmake)
  return()
endif()

# ---- docstrings.h from the doxygen comments of include/*.h, regenerated only when they change
file(GLOB apib11_public_headers CONFIGURE_DEPENDS "${CMAKE_SOURCE_DIR}/include/*.h")
set(apib11_docstrings "${CMAKE_CURRENT_SOURCE_DIR}/docstrings.h")
add_custom_command(OUTPUT "${apib11_docstrings}"
  COMMAND ${CMAKE_COMMAND} -E ${rmdir_command} xml
  COMMAND ${DOXYGEN_EXECUTABLE}
  COMMAND ${CMAKE_COMMAND} -DPYTHON=${Python_EXECUTABLE} -DDIR=${CMAKE_CURRENT_SOURCE_DIR}
          -P ${CMAKE_CURRENT_SOURCE_DIR}/apib11_docstrings.cmake
  DEPENDS ${apib11_public_headers} Doxyfile makedoc.py
  WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
  COMMENT "Generating docstrings.h" VERBATIM)

# ---- the module, built from the objects of the library (same flags and definitions as MMVII)
file(GLOB apib11_srcs CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/*.cpp")
pybind11_add_module(_MMVII ${apib11_srcs} "${apib11_docstrings}")
target_include_directories(_MMVII PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}" "${CMAKE_SOURCE_DIR}")
target_link_libraries(_MMVII PRIVATE P2007_object)
target_compile_definitions(_MMVII PRIVATE VERSION_INFO=${EXAMPLE_VERSION_INFO})
set_target_properties(_MMVII PROPERTIES
  LIBRARY_OUTPUT_DIRECTORY $<1:${APIB11_OUTPUT_DIR}>
  RUNTIME_OUTPUT_DIRECTORY $<1:${APIB11_OUTPUT_DIR}>)
if(NOT APIB11_OUTPUT_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
  add_custom_command(TARGET _MMVII POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different "${CMAKE_CURRENT_SOURCE_DIR}/MMVII.py" "${APIB11_OUTPUT_DIR}"
    VERBATIM)
endif()

add_custom_target(apib11 DEPENDS _MMVII MMVII COMMENT "Python module of MMVII in ${APIB11_OUTPUT_DIR}")
