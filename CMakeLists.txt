cmake_minimum_required(VERSION 3.15)

project(Shunt
    VERSION 0.2.1
    LANGUAGES CXX
)

# ---------------------------------------------------------------------------
# Universal by default so one bundle loads in both the Apple Silicon and the
# Intel build of Resolume. Override with -DCMAKE_OSX_ARCHITECTURES=arm64 for a
# faster dev build.
#
# This must sit immediately after project() and before any target exists. CMake
# latches the architecture list when the first target is created; setting it
# later is silently ignored and you get an arm64-only binary that the build log
# calls a success. Verify with `lipo`, never with the log.
# ---------------------------------------------------------------------------
if(APPLE AND NOT CMAKE_OSX_ARCHITECTURES)
    set(CMAKE_OSX_ARCHITECTURES "arm64;x86_64" CACHE STRING "" FORCE)
endif()

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Apple deprecated the whole OpenGL API in 10.14 and FFGL's plugin interface is
# still OpenGL, so every SDK call warns. There is no alternative API to move to
# here, so silencing it is not ignoring a problem.
if(APPLE)
    add_compile_definitions(GL_SILENCE_DEPRECATION)
endif()

if(MSVC)
    add_compile_options(/utf-8)
endif()

# windows.h defines min and max as macros, which turns every std::min into
# `std::(...)` and fails with an error naming neither min nor windows.h. Set
# globally rather than per-file: the next file to include windows.h hits it too,
# and the error gives no hint what happened.
if(WIN32)
    add_compile_definitions(NOMINMAX)
endif()

option(SHUNT_BUILD_TOOLS "Build the offline render and measurement harness" ON)

# ---------------------------------------------------------------------------
# The Resolume FFGL SDK, as a git submodule pinned to b1afaf9 -- the rev the
# rest of the fleet pins. See AGENTS.md for what is wrong with it.
# ---------------------------------------------------------------------------
if(NOT EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/external/ffgl/CMakeLists.txt")
    message(FATAL_ERROR
        "FFGL SDK not found. Run: git submodule update --init --recursive")
endif()

set(FFGL_BUILD_EXAMPLE_PLUGINS OFF CACHE BOOL "" FORCE)
add_subdirectory(external/ffgl EXCLUDE_FROM_ALL)

# ---------------------------------------------------------------------------
# Everything both plugins share, as an OBJECT library.
#
# OBJECT and not STATIC on purpose. `CFFGLPluginInfo` registers itself from a
# file-scope constructor and nothing ever references that object by name, so in
# an archive the linker is entitled to drop the whole translation unit -- and
# the result is a bundle that loads, exports plugMain, and reports that it
# contains no plugins.
#
# Note what is NOT in here: SourcePlugin.cpp and EffectPlugin.cpp. Each carries
# its own CFFGLPluginInfo with its own plugin ID, and each is listed directly in
# its own MODULE target below. Putting either in the shared library would
# register both plugins into both bundles.
# ---------------------------------------------------------------------------
add_library(shunt_core OBJECT
    source/Diag.h
    source/Diag.cpp
    source/Shapes.h
    source/Shapes.cpp
    source/Queue.h
    source/Queue.cpp
    source/Controls.h
    source/Controls.cpp
    source/Shaders.h
    source/Shaders.cpp
    source/Presets.h
    source/Imagery.h
    source/Imagery.cpp
    source/Shunt.h
    source/Shunt.cpp
    source/ArenaPresets.h
    source/ArenaPresets.cpp
)

target_include_directories(shunt_core PUBLIC source)
# stb_image, single header, compiled once in Imagery.cpp. Vendored rather than a
# submodule: it is one file, and flipbook carries the same copy.
target_include_directories(shunt_core PRIVATE external/stb)
target_link_libraries(shunt_core PUBLIC ffgl::sdk)
target_compile_definitions(shunt_core PUBLIC SHUNT_VERSION="${PROJECT_VERSION}")
set_target_properties(shunt_core PROPERTIES POSITION_INDEPENDENT_CODE ON)

# Arena-native presets (presets/arena/**.xml, built by arena_presets.py),
# written into Resolume's preset folder on first load under a ledger keyed by
# SH01. See source/ArenaPresets.h.
# Anywhere but Resolume it writes nothing.
include(cmake/ArenaPresets.cmake)
arena_presets_embed(shunt_core "${CMAKE_CURRENT_SOURCE_DIR}/presets/arena" SH01)

# On Windows the SDK headers we include pull in <GL/glew.h>. The SDK links GLEW
# privately, so consumers need it too -- for the include path, and for the
# GLEW_STATIC define the static vcpkg triplet propagates. macOS uses the system
# OpenGL framework and needs none of this.
if(NOT APPLE)
    find_package(GLEW REQUIRED)
    target_link_libraries(shunt_core PUBLIC GLEW::GLEW)
endif()

# ---------------------------------------------------------------------------
# The two plugins. FFGL resolves one plugMain per binary, so a source and an
# effect are two bundles -- not one bundle with two entries.
# ---------------------------------------------------------------------------
function(shunt_add_plugin target entry bundle_name identifier)
    add_library(${target} MODULE ${entry})
    target_link_libraries(${target} PRIVATE shunt_core)

    if(APPLE)
        set_target_properties(${target} PROPERTIES
            BUNDLE TRUE
            BUNDLE_EXTENSION "bundle"
            OUTPUT_NAME "${bundle_name}"
            MACOSX_BUNDLE_INFO_PLIST "${CMAKE_CURRENT_SOURCE_DIR}/cmake/Info.plist.in"
            MACOSX_BUNDLE_BUNDLE_NAME "${bundle_name}"
            MACOSX_BUNDLE_GUI_IDENTIFIER "${identifier}"
            MACOSX_BUNDLE_BUNDLE_VERSION "${PROJECT_VERSION}"
        )
        # FFGL hosts resolve plugMain by symbol name, so keep default visibility.
        target_link_libraries(${target} PRIVATE
            "-framework OpenGL"
            "-framework Carbon"
            "-framework AppKit"
        )
    else()
        set_target_properties(${target} PROPERTIES OUTPUT_NAME "${bundle_name}")
    endif()
endfunction()

shunt_add_plugin(ShuntSource source/SourcePlugin.cpp
    "Shunt" "com.stoatworks.ffgl.shunt")
shunt_add_plugin(ShuntEffect source/EffectPlugin.cpp
    "Shunt Mask" "com.stoatworks.ffgl.shunt.mask")

# ---------------------------------------------------------------------------
# Offline harness. Where the queue is actually verified rather than merely
# previewed: it drives the real plugin class through the real FFGL sequence in a
# headless core-profile context. See tools/shtest.
# ---------------------------------------------------------------------------
if(SHUNT_BUILD_TOOLS AND APPLE)
    add_executable(shtest tools/shtest/main.cpp)
    # zlib ships with the OS, which is why the PNG writer is fifty lines here
    # rather than a vendored dependency.
    target_link_libraries(shtest PRIVATE shunt_core z
        "-framework OpenGL"
        "-framework AppKit"
    )
endif()

# ---------------------------------------------------------------------------
# `cmake --install` drops both bundles straight into the user's Resolume plugin
# folder. Override with -DCMAKE_INSTALL_PREFIX=...
# ---------------------------------------------------------------------------
if(APPLE AND NOT CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
    # honour an explicit prefix
elseif(APPLE)
    set(CMAKE_INSTALL_PREFIX "$ENV{HOME}/Documents/Resolume Arena/Extra Effects"
        CACHE PATH "" FORCE)
endif()

install(TARGETS ShuntSource ShuntEffect
    LIBRARY DESTINATION "."
    BUNDLE  DESTINATION "."
)
