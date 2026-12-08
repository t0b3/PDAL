#
# Minimal downstream project used by CI to check that an *installed* PDAL
# can be consumed with find_package(PDAL).
#
# It deliberately does not set CMAKE_CXX_STANDARD or any include
# directories for the modern target: everything a consumer needs must come
# from the imported PDAL::PDAL target itself.
#
cmake_minimum_required(VERSION 3.13)
project(PDALConsumer LANGUAGES CXX)

find_package(PDAL REQUIRED CONFIG)

# Recommended usage: the namespaced imported target.
add_executable(consumer_target main.cpp)
target_link_libraries(consumer_target PRIVATE PDAL::PDAL)

# Legacy usage, as in examples/ and many existing downstream projects:
# the PDAL_LIBRARIES / PDAL_INCLUDE_DIRS variables.
add_executable(consumer_legacy main.cpp)
set_target_properties(consumer_legacy PROPERTIES
    CXX_STANDARD 17
    CXX_STANDARD_REQUIRED ON)
target_include_directories(consumer_legacy PRIVATE ${PDAL_INCLUDE_DIRS})
target_link_libraries(consumer_legacy PRIVATE ${PDAL_LIBRARIES})
