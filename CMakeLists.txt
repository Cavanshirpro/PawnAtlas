# SPDX-FileCopyrightText: 2026 Cavanshirpro
# SPDX-License-Identifier: GPL-3.0-only

cmake_minimum_required(VERSION 3.21)
project(PawnAtlas VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(Qt6 6.4 REQUIRED COMPONENTS Core Quick QuickControls2 LinguistTools)
qt_standard_project_setup()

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

add_library(position STATIC src/position.cpp src/position.h)
target_link_libraries(position PUBLIC uci)
target_include_directories(position PUBLIC src)
target_include_directories(position SYSTEM PUBLIC third_party/chess-library)
if(BUILD_TESTING)
    add_executable(test_position tests/test_position.cpp)
    target_link_libraries(test_position PRIVATE position Qt6::Test)
    add_test(NAME position COMMAND test_position)
endif()

add_library(studio STATIC src/studio.cpp src/studio.h)
target_link_libraries(studio PUBLIC position)
if(BUILD_TESTING)
    add_executable(test_studio tests/test_studio.cpp)
    target_link_libraries(test_studio PRIVATE studio Qt6::Test)
    add_test(NAME studio COMMAND test_studio "${CMAKE_CURRENT_SOURCE_DIR}/engines/stockfish")
endif()

set(pawnatlas_qml
    qml/Main.qml qml/ChessBoard.qml qml/PieceGlyph.qml qml/AtlasButton.qml
    qml/AnalysisPanel.qml qml/ScenarioPanel.qml
)
foreach(source IN LISTS pawnatlas_qml)
    get_filename_component(filename "${source}" NAME)
    set_source_files_properties("${source}" PROPERTIES QT_RESOURCE_ALIAS "${filename}")
endforeach()

set(pawnatlas_icons
    qml/icons/chess-knight.svg qml/icons/chart-line.svg qml/icons/refresh.svg
    qml/icons/play.svg qml/icons/settings.svg
    qml/icons/chevron-left.svg qml/icons/chevron-right.svg qml/icons/plus.svg
    qml/icons/close.svg qml/icons/stop.svg qml/icons/file-edit.svg
)
foreach(source IN LISTS pawnatlas_icons)
    get_filename_component(filename "${source}" NAME)
    set_source_files_properties("${source}" PROPERTIES QT_RESOURCE_ALIAS "icons/${filename}")
endforeach()

set(pawnatlas_pieces
    qml/pieces/wK.svg qml/pieces/wQ.svg qml/pieces/wR.svg
    qml/pieces/wB.svg qml/pieces/wN.svg qml/pieces/wP.svg
    qml/pieces/bK.svg qml/pieces/bQ.svg qml/pieces/bR.svg
    qml/pieces/bB.svg qml/pieces/bN.svg qml/pieces/bP.svg
)
foreach(source IN LISTS pawnatlas_pieces)
    get_filename_component(filename "${source}" NAME)
    set_source_files_properties("${source}" PROPERTIES QT_RESOURCE_ALIAS "pieces/${filename}")
endforeach()

qt_add_executable(pawnatlas src/main.cpp)
qt_add_qml_module(pawnatlas
    URI PawnAtlas
    VERSION ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
    RESOURCE_PREFIX /qt/qml
    QML_FILES ${pawnatlas_qml}
    RESOURCES ${pawnatlas_icons} ${pawnatlas_pieces}
)
target_link_libraries(pawnatlas PRIVATE studio Qt6::Quick Qt6::QuickControls2)
target_compile_definitions(pawnatlas PRIVATE PAWNATLAS_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}")

qt_add_lrelease(pawnatlas
    TS_FILES translations/pawnatlas_tr.ts
    QM_FILES_OUTPUT_VARIABLE pawnatlas_translations
)
qt_add_resources(pawnatlas "pawnatlas_translations"
    PREFIX "/i18n"
    BASE "${CMAKE_CURRENT_BINARY_DIR}"
    FILES ${pawnatlas_translations}
)

if(BUILD_TESTING)
    add_executable(test_ui tests/test_ui.cpp)
    target_link_libraries(test_ui PRIVATE studio Qt6::Test Qt6::Quick Qt6::QuickControls2)
    qt_add_resources(test_ui "pawnatlas_test_translations"
        PREFIX "/i18n"
        BASE "${CMAKE_CURRENT_BINARY_DIR}"
        FILES ${pawnatlas_translations}
    )
    add_test(NAME ui COMMAND test_ui "${CMAKE_CURRENT_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}")
    set_tests_properties(ui PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software")
endif()

include(GNUInstallDirs)
install(TARGETS pawnatlas RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES LICENSE README.md DESTINATION ${CMAKE_INSTALL_DOCDIR})
install(FILES third_party/cburnett/NOTICE
    DESTINATION ${CMAKE_INSTALL_DOCDIR} RENAME NOTICE.cburnett)
install(FILES third_party/younglion-assets/LICENSE
    DESTINATION ${CMAKE_INSTALL_DOCDIR} RENAME LICENSE.younglion-assets)
install(FILES third_party/chess-library/LICENSE
    DESTINATION ${CMAKE_INSTALL_DOCDIR} RENAME LICENSE.chess-library)

if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    install(FILES packaging/io.github.Cavanshirpro.PawnAtlas.desktop
        DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
    set(CPACK_PACKAGE_NAME pawnatlas)
    set(CPACK_PACKAGING_INSTALL_PREFIX "/usr")
    set(CPACK_PACKAGE_VENDOR "Cavanshirpro")
    set(CPACK_PACKAGE_CONTACT "Cavanshirpro")
    set(CPACK_PACKAGE_DESCRIPTION_SUMMARY "Chess play, analysis, and scenario playback")
    set(CPACK_PACKAGE_HOMEPAGE_URL "https://github.com/Cavanshirpro/PawnAtlas")
    set(CPACK_DEBIAN_PACKAGE_SECTION games)
    set(CPACK_DEBIAN_PACKAGE_SHLIBDEPS ON)
    set(CPACK_DEBIAN_PACKAGE_DEPENDS
        "qt6-qpa-plugins, libqt6svg6, qml6-module-qtqml-workerscript, qml6-module-qtquick, qml6-module-qtquick-controls, qml6-module-qtquick-dialogs, qml6-module-qtquick-layouts, qml6-module-qtquick-templates, qml6-module-qtquick-window, fonts-dejavu-core")
    set(CPACK_DEBIAN_PACKAGE_RECOMMENDS stockfish)
    include(CPack)
endif()
