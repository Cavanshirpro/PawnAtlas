cmake_minimum_required(VERSION 3.21)
project(PiyonAtlas VERSION 1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(Qt6 6.5 REQUIRED COMPONENTS Core Quick QuickControls2)
qt_standard_project_setup(REQUIRES 6.5)

add_library(uci STATIC src/uci.cpp src/uci.h)
target_link_libraries(uci PUBLIC Qt6::Core)
target_include_directories(uci PUBLIC src)

include(CTest)
if(BUILD_TESTING)
    find_package(Qt6 REQUIRED COMPONENTS Test)
    add_executable(test_uci tests/test_uci.cpp)
    target_link_libraries(test_uci PRIVATE uci Qt6::Test)
    add_test(NAME uci COMMAND test_uci "${CMAKE_CURRENT_SOURCE_DIR}/engines/stockfish")
endif()
