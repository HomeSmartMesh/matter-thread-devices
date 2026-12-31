# SPDX-License-Identifier: MIT
idf_component_register(SRCS board.cpp INCLUDE_DIRS . REQUIRES esp_matter led_strip esp_driver_gpio esp_timer nvs_flash)
target_compile_options(${COMPONENT_LIB} PRIVATE "-DCHIP_HAVE_CONFIG_H")
