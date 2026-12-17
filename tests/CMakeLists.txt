add_executable(geoda_linalg_test clapack_numeric.c ../Algorithms/lapacke.c)
# The AppImage bundles the complete application bin directory.
set_target_properties(geoda_linalg_test PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}")
target_include_directories(geoda_linalg_test PRIVATE "${CMAKE_SOURCE_DIR}")
target_link_libraries(geoda_linalg_test PRIVATE clapack)
add_test(NAME geoda_linalg COMMAND geoda_linalg_test)
