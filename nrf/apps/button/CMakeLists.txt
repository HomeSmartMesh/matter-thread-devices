# SPDX-License-Identifier: MIT
cmake_minimum_required(VERSION 3.20.0)

set(COMMON ${CMAKE_CURRENT_LIST_DIR}/../../common)
list(APPEND EXTRA_CONF_FILE ${COMMON}/dongle.conf)
list(APPEND EXTRA_DTC_OVERLAY_FILE ${COMMON}/dongle.overlay)

find_package(Zephyr HINTS $ENV{ZEPHYR_BASE})
project(dongle-button)
include(${COMMON}/dongle.cmake)
