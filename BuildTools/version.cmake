# CMake and all installer workflows use the same version.h parser.
file(STRINGS "${CMAKE_CURRENT_LIST_DIR}/../version.h" _geoda_version_lines
  REGEX "^const int version_(major|minor|build) = [0-9]+;")
foreach(_part major minor build)
  string(REGEX MATCH "version_${_part} = ([0-9]+)" _match "${_geoda_version_lines}")
  # Compare against "" rather than testing truthiness: a component of 0
  # (e.g. version 2.0.0) would otherwise be treated as a failed match.
  if("${CMAKE_MATCH_1}" STREQUAL "")
    message(FATAL_ERROR "Could not read version_${_part} from version.h")
  endif()
  set(GEODA_VERSION_${_part} "${CMAKE_MATCH_1}")
endforeach()

set(GEODA_VERSION "${GEODA_VERSION_major}.${GEODA_VERSION_minor}.${GEODA_VERSION_build}")

if(CMAKE_SCRIPT_MODE_FILE)
  message("${GEODA_VERSION}")
  if(DEFINED ENV{GITHUB_ENV})
    if("$ENV{GITHUB_REF_TYPE}" STREQUAL "tag" AND NOT "$ENV{GITHUB_REF_NAME}" STREQUAL "v${GEODA_VERSION}")
      message(FATAL_ERROR "Tag $ENV{GITHUB_REF_NAME} does not match version.h (v${GEODA_VERSION})")
    endif()
    file(APPEND "$ENV{GITHUB_ENV}" "GEODA_VER=${GEODA_VERSION}\n")
  endif()
endif()
