cmake_minimum_required(VERSION 3.14)
project(moto_obd_diagnostics LANGUAGES CXX)

set(BINARY_NAME "moto_obd_diagnostics")

cmake_policy(SET CMP0063 NEW)

set(CMAKE_INSTALL_RPATH "$ORIGIN/lib")

option(FLUTTER_TARGET_PLATFORM "The Flutter target platform." "windows-x64")

set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")

# Flutter library and tool build rules.
set(FLUTTER_LIBRARY "${FLUTTER_MANAGED_DIR}/ephemeral/flutter_windows.dll")

# System-level dependencies.
find_package(PkgConfig QUIET)

include(flutter/generated_plugins.cmake)

# Application build; see runner/CMakeLists.txt.
add_subdirectory("runner")

# Generated plugin build rules, which manage the plugins and their
# temporary build outputs.
include(flutter/generated_plugin_registrant.cmake OPTIONAL)

# === Installation ===
# Support files are copied into place next to the executable, so that it can
# find them when running.
set(BUILD_BUNDLE_DIR "$<TARGET_FILE_DIR:${BINARY_NAME}>")
# Make the bundle directory if it doesn't exist.
install(CODE "
  file(MAKE_DIRECTORY \"${BUILD_BUNDLE_DIR}\")
  " COMPONENT Runtime)

set(INSTALL_BUNDLE_DATA_DIR "${CMAKE_INSTALL_PREFIX}/data")
set(INSTALL_BUNDLE_LIB_DIR "${CMAKE_INSTALL_PREFIX}")
