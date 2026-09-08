cmake_minimum_required(VERSION 3.10)

project(live2d_bridge)

# Live2D SDK 경로 설정
set(SDK_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR}/../../../../live2d_sdk)
set(CORE_PATH ${SDK_ROOT_PATH}/Core)
set(FRAMEWORK_PATH ${SDK_ROOT_PATH}/Framework)
set(THIRD_PARTY_PATH ${SDK_ROOT_PATH}/Samples/OpenGL/thirdParty)
set(STB_PATH ${THIRD_PARTY_PATH}/stb)

# C++ 버전 설정
set(CMAKE_CXX_STANDARD 14)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# 디버그 심볼 추가
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -g")

# Live2D Core 추가
add_library(Live2DCubismCore STATIC IMPORTED)
set_target_properties(Live2DCubismCore
        PROPERTIES
        # 5-r.5 부터 Android용 Core 는 .so 를 배포하지 않는다(.a 만). jniLibs 의
        # 옛 .so(Core 5.0.0)는 moc3 v6 를 못 읽어서 _지울것/ 으로 치웠다.
        IMPORTED_LOCATION
        ${CORE_PATH}/lib/android/${ANDROID_ABI}/libLive2DCubismCore.a
        INTERFACE_INCLUDE_DIRECTORIES ${CORE_PATH}/include
)

# Live2D Framework 추가
set(FRAMEWORK_SOURCE OpenGL)
add_subdirectory(${FRAMEWORK_PATH} ${CMAKE_CURRENT_BINARY_DIR}/Framework)
target_compile_definitions(Framework PUBLIC CSM_TARGET_ANDROID_ES2)

# Flutter FFI를 위한 네이티브 라이브러리 생성
add_library(live2d SHARED
        ${CMAKE_CURRENT_SOURCE_DIR}/FlutterBridgeC.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/FlutterBridgeC.h
        #${CMAKE_CURRENT_SOURCE_DIR}/JniBridgeC.cpp
        #${CMAKE_CURRENT_SOURCE_DIR}/JniBridgeC.hpp
        #${CMAKE_CURRENT_SOURCE_DIR}/EGLManager.cpp
        #${CMAKE_CURRENT_SOURCE_DIR}/EGLManager.hpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppAllocator.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppAllocator.hpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppSettings.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppSettings.hpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppDelegate.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppDelegate.hpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppLive2DManager.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppLive2DManager.hpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppModel.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppModel.hpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppPal.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppPal.hpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppSprite.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppSprite.hpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppSpriteShader.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppSpriteShader.hpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppTextureManager.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppTextureManager.hpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppView.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/LAppView.hpp
        ${CMAKE_CURRENT_SOURCE_DIR}/TouchManager.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/TouchManager.hpp
)

# OpenGL 및 기타 라이브러리 찾기
find_library(log-lib log)
find_library(android-lib android)  # ✅ Android NDK 라이브러리 추가


# 라이브러리 링크
target_link_libraries(live2d
        Framework
        Live2DCubismCore
        EGL
        GLESv2
        ${log-lib}
        ${android-lib}  # ✅ 추가
)

# include 디렉토리 설정
include_directories(${CMAKE_CURRENT_SOURCE_DIR}/include)
target_include_directories(live2d PRIVATE
        ${ANDROID_NDK}/sources/android/native_app_glue
        ${ANDROID_NDK}/sysroot/usr/include
)

target_include_directories(live2d PRIVATE ${STB_PATH})