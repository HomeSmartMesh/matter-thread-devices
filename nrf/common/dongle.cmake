# SPDX-License-Identifier: MIT
# Included by the CMakeLists.txt of each device, after project().
include(${ZEPHYR_NCS_MATTER_MODULE_DIR}/cmake/sample.cmake)
ncs_get_zap_parent_dir(ZAP_PARENT_DIR)

target_include_directories(app PRIVATE ${CMAKE_CURRENT_LIST_DIR} ${ZAP_PARENT_DIR})
target_sources(app PRIVATE ${CMAKE_CURRENT_LIST_DIR}/dongle.cpp src/main.cpp)

ncs_configure_data_model()
