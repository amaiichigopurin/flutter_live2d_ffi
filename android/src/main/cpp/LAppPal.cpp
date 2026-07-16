/**
 * Copyright(c) Live2D Inc. All rights reserved.
 *
 * Use of this source code is governed by the Live2D Open Software license
 * that can be found at https://www.live2d.com/eula/live2d-open-software-license-agreement_en.html.
 */

#include "LAppPal.hpp"
#include <sys/stat.h>
#include <iostream>
#include <fstream>
#include <GLES2/gl2.h>
#include <Model/CubismMoc.hpp>
#include "LAppSettings.hpp"
#include "LAppLive2DManager.hpp"
#include "LAppDelegate.hpp"
#include "FlutterBridgeC.h"

// flutter plugin dependencies
#include <vector>
#include <string>
#include <fcntl.h>
#include <unistd.h>
#include <android/asset_manager.h>
#include <android/asset_manager_jni.h>
#include <android/log.h>

#define CLASS_NAME "LAppPal"

using std::endl;
using namespace Csm;
using namespace std;
using namespace LAppSettings;

double LAppPal::s_currentFrame = 0.0;
double LAppPal::s_lastFrame = 0.0;
double LAppPal::s_deltaTime = 0.0;

// 기존 Live2D sdk Sample 코드
// csmByte* LAppPal::LoadFileAsBytes(const string filePath, csmSizeInt* outSize)
// {
//     //filePath;//
//     const char* path = filePath.c_str();

//     // file buffer
//     char* buf = JniBridgeC::LoadFileAsBytesFromJava(path, outSize);

//     return reinterpret_cast<csmByte*>(buf);
// }

/*
 * Android에서는 기본적으로 UTF-8 경로를 사용
Windows처럼 MultiByteToWideChar()를 사용하여 wchar_t로 변환할 필요가 없음.
Android NDK에서도 기본적으로 std::ifstream을 이용해 UTF-8 파일 경로를 그대로 사용할 수 있음.
 */
csmByte *LAppPal::LoadFileAsBytes(const string &filePath, csmSizeInt *outSize) {
    logInfo(CLASS_NAME, "📂 Loading file: %s", filePath.c_str());

    if (!outSize) return nullptr;

    std::string resolvedFilePath = filePath;

    // 파일 명은 무조건 nativeTempDir로 시작해야한다.
    // nativeTempDir로 시작하지 않을 경우, nativeTempDir를 앞에 붙여준다.
    if (filePath.find(LAppSettings::NativeTempDir) == std::string::npos) {
        resolvedFilePath = LAppSettings::NativeTempDir + filePath;
    }

    std::ifstream file(resolvedFilePath, std::ios::binary | std::ios::ate);
    if (!file) {
        // 🚫 파일 열기 실패 시 nullptr 반환  (파일이 없을 수 있음)
        logError(CLASS_NAME, "❌ Error: File does not exist: %s", resolvedFilePath.c_str());
        return nullptr;
    }

    std::streamsize size = file.tellg();
    if (size <= 0) {
        logError(CLASS_NAME, "❌ Error: File size is invalid: %s", resolvedFilePath.c_str());
        return nullptr;
    }

    file.seekg(0, std::ios::beg);

    std::vector<char> buffer(size);
    if (!file.read(buffer.data(), size)) {
        logError(CLASS_NAME, "❌ Error: Failed to read file: %s", resolvedFilePath.c_str());
        //file.close(); // 파일 닫기 추가
        return nullptr;
    }

    // ✅ 파일 닫기가 자동으로 수행되도록 스코프를 설정
    {
        std::ifstream tempFile(resolvedFilePath, std::ios::binary);
    } // ← 여기서 `tempFile`이 소멸되면서 자동으로 닫힘

    *outSize = static_cast<csmSizeInt>(size);
    csmByte *byteArray = new csmByte[size];
    memcpy(byteArray, buffer.data(), size);

    //file.close(); // 파일 닫기 추가

    logInfo(CLASS_NAME, "✅ Successfully loaded file: %s", resolvedFilePath.c_str());

    return byteArray;
}


void LAppPal::ReleaseBytes(csmByte *byteData) {
    delete[] byteData;
}

csmFloat32 LAppPal::GetDeltaTime() {
    return static_cast<csmFloat32>(s_deltaTime);
}

void LAppPal::UpdateTime() {
    s_currentFrame = GetSystemTime();
    s_deltaTime = s_currentFrame - s_lastFrame;
    s_lastFrame = s_currentFrame;
}

void LAppPal::PrintLogLn(const csmChar *format, ...) {
    va_list args;
    va_start(args, format);
    __android_log_vprint(ANDROID_LOG_DEBUG, "NativePrint", format, args); // 標準出力でレンダリング
    va_end(args);
}

void LAppPal::PrintMessageLn(const csmChar *message) {
    PrintLogLn("%s", message);
}

double LAppPal::GetSystemTime() {
    struct timespec res;
    clock_gettime(CLOCK_MONOTONIC, &res);
    return (res.tv_sec + res.tv_nsec * 1e-9);
}
