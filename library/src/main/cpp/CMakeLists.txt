# the minimum version of CMake.
cmake_minimum_required(VERSION 3.5.0)
project(okhttp)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})

if(DEFINED PACKAGE_FIND_FILE)
    include(${PACKAGE_FIND_FILE})
endif()

include_directories(${NATIVERENDER_ROOT_PATH}
                    ${NATIVERENDER_ROOT_PATH}/include)

add_library(library SHARED napi_init.cpp)
target_link_libraries(library PUBLIC libace_napi.z.so libicu.so
)

if(CMAKE_BUILD_TYPE STREQUAL "Release")
    # 去除符号表（减小文件大小）
    # -s: strip选项，移除调试符号
    target_link_options(library PUBLIC -s)
    # 启用链接时优化（LTO: Link Time Optimization）
    # -flto=thin: 使用"瘦"LTO模式，在链接时进一步优化
    set(LTO_FLAG "-flto=thin")
    # 添加编译选项
    # -O3: 最高级别优化
    add_compile_options(-O3)
    target_compile_options(library PRIVATE ${LTO_FLAG})
    target_link_options(library PRIVATE ${LTO_FLAG})
endif()
