# SPDX-License-Identifier: MIT
idf_component_register(SRCS main.cpp PRIV_REQUIRES common)
target_compile_options(${COMPONENT_LIB} PRIVATE "-DCHIP_HAVE_CONFIG_H")
