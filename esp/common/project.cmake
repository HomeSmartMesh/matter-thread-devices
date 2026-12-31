# SPDX-License-Identifier: MIT
# Included by the CMakeLists.txt of each device, before project().
set(PROJECT_VER "0.1.0")
set(PROJECT_VER_NUMBER 65536) # 0.1.0 counted as on Nordic, major << 24 | minor << 16 | patch << 8

set(EXTRA_COMPONENT_DIRS ${CMAKE_CURRENT_LIST_DIR})
set(SDKCONFIG_DEFAULTS "${CMAKE_CURRENT_LIST_DIR}/sdkconfig.defaults;${CMAKE_CURRENT_SOURCE_DIR}/sdkconfig.defaults")
include($ENV{IDF_PATH}/tools/cmake/project.cmake)

idf_build_set_property(CXX_COMPILE_OPTIONS "-std=gnu++17;-Os;-DCHIP_HAVE_CONFIG_H" APPEND)
idf_build_set_property(C_COMPILE_OPTIONS "-Os" APPEND)
idf_build_set_property(COMPILE_OPTIONS "-Wno-format-nonliteral;-Wno-format-security" APPEND)
