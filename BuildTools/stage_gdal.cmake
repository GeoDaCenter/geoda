# Only replace GeoDa's generated GDAL resource directory in the build tree.
# In particular, never ship the old nested gdaldata/proj/proj.db or vcpkg metadata.
cmake_minimum_required(VERSION 3.16)
get_filename_component(root "${CMAKE_CURRENT_BINARY_DIR}/bin" REALPATH)
get_filename_component(target "${destination}" REALPATH)
get_filename_component(input "${source}" REALPATH)
file(RELATIVE_PATH relative "${root}" "${target}")
if(NOT EXISTS "${input}/gdalvrt.xsd" OR NOT relative MATCHES "^([^/]+/)?(GeoDa[.]app/Contents/Resources/)?(gdaldata|data)$"
    OR relative MATCHES "^[.][.]/" OR IS_SYMLINK "${destination}" OR "${input}" STREQUAL "${target}")
  message(FATAL_ERROR "Invalid GDAL staging paths: ${source} -> ${destination}")
endif()
file(REMOVE_RECURSE "${destination}")
file(COPY "${source}/" DESTINATION "${destination}"
  PATTERN "proj" EXCLUDE PATTERN "*.cmake" EXCLUDE PATTERN "usage" EXCLUDE)
