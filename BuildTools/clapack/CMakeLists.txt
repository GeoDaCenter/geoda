cmake_minimum_required(VERSION 3.16)
if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
  # The standalone spreg parity test links these archives without the GUI.
  project(geoda_clapack LANGUAGES C)
  set(CMAKE_C_STANDARD 99)
endif()
if(POLICY CMP0135)
  cmake_policy(SET CMP0135 NEW)
endif()

# Use Netlib's source lists, without its top-level test suite or the old
# Visual Studio projects. GeoDa's translated routines use f2c "long" integers
# and the f2c_* BLAS names, including on 64-bit Unix.
include(FetchContent)
FetchContent_Declare(netlib_clapack
  URL https://www.netlib.org/clapack/clapack-3.2.1-CMAKE.tgz
  URL_HASH SHA256=0b3f782bc24845d85f36bafbff0f2f1384dc72df730fda4e7924ec1a70baca5a)
FetchContent_GetProperties(netlib_clapack)
if(NOT netlib_clapack_POPULATED)
  FetchContent_Populate(netlib_clapack)
endif()

set(CLAPACK_SOURCE_DIR "${netlib_clapack_SOURCE_DIR}")
set(CLAPACK_BINARY_DIR "${netlib_clapack_BINARY_DIR}")
set(BUILD_SHARED_LIBS OFF)
set(BLAS_DOUBLE ON)
set(BUILD_DOUBLE ON)
include_directories("${CLAPACK_SOURCE_DIR}/INCLUDE")
if(MSVC)
  add_compile_definitions(NO_ISATTY MSDOS USE_CLOCK _CRT_SECURE_NO_WARNINGS _CRT_NONSTDC_NO_DEPRECATE)
else()
  # Netlib's C sources predate the C99 requirement for function prototypes.
  add_compile_options(-Wno-implicit-function-declaration)
endif()

foreach(dir F2CLIBS/libf2c BLAS/SRC SRC)
  add_subdirectory("${CLAPACK_SOURCE_DIR}/${dir}" "${CLAPACK_BINARY_DIR}/${dir}" EXCLUDE_FROM_ALL)
endforeach()

# The optional uninitialized-variable debugger is the sole consumer of
# arith.h in the f2c target. Omit it so that cross builds never execute the
# target's arithchk binary on the host (notably ARM64 on x64 Windows).
get_target_property(f2c_sources f2c SOURCES)
list(FILTER f2c_sources EXCLUDE REGEX "(^|/)(uninit[.]c|arith[.]h)$")
set_property(TARGET f2c PROPERTY SOURCES "${f2c_sources}")

if(UNIX)
  target_link_libraries(f2c PUBLIC m)
  # Preserve the archive names expected by the standalone parity test.
  set_target_properties(lapack blas PROPERTIES PREFIX "")
  set_target_properties(lapack blas f2c PROPERTIES
    ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}")
endif()
