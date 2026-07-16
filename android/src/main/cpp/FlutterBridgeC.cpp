/*
   기존 SDK 샘플의 JniBridgeC를 Flutter용으로 수정한 버전
   📌 Live2D 모델 로드 및 OpenGL 렌더링을 담당하는 함수 구현
   📌 JNI 관련 코드 삭제하고 OpenGL + Live2D SDK 코드만 유지
   📌 LAppDelegate를 직접 컨트롤하도록 변경
*/

#include "FlutterBridgeC.h"
#include "LAppDelegate.hpp"
#include "LAppSettings.hpp"
#include "LAppLive2DManager.hpp"
#include "LAppModel.hpp"
#include <android/native_window.h>
#include <android/native_window_jni.h>
#include <CubismFramework.hpp>
#include <iostream>
#include <jni.h>

// for logging
#include <android/log.h>

#define LOG_TAG "[Live2D C++] "
#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__)
#define LOGW(...) __android_log_print(ANDROID_LOG_WARN, LOG_TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)
#define CLASS_NAME "FlutterBridgeC"

extern "C"
{

JavaVM *gJavaVM = nullptr;
static jclass g_FlutterBridgeJavaClass;
static bool g_DebugLogEnabled = true;
static bool g_DebugTouchLogEnabled = false;

void callJavaMethodFromNative(const char *javaMethodName) {
    LOGI("[Live2D C++] %s", javaMethodName);

    JNIEnv *env = nullptr;
    bool isAttached = false;

    // 현재 스레드가 JVM에 attach되지 않았다면 attach
    if (gJavaVM->GetEnv(reinterpret_cast<void **>(&env), JNI_VERSION_1_6) != JNI_OK) {
        gJavaVM->AttachCurrentThread(&env, nullptr);
        isAttached = true;
    }

    jmethodID instanceMethod = env->GetStaticMethodID(g_FlutterBridgeJavaClass,
                                                      "callJavaMethodFromNative",
                                                      "(Ljava/lang/String;)V");
    if (instanceMethod == nullptr) {
        LOGI("[Live2D C++] ❌ Failed to get javaMethodName ID: %s", javaMethodName);
        return;
    }

    // 실제로 Java 메서드를 호출
    env->CallStaticVoidMethod(g_FlutterBridgeJavaClass, instanceMethod,
                              env->NewStringUTF(javaMethodName));

    // 현재 스레드 detach
    if (isAttached) {
        gJavaVM->DetachCurrentThread();
    }
}

void sendTapDetailsToJava(float x, float y) {
    JNIEnv *env = nullptr;
    bool isAttached = false;

    // 현재 스레드가 JVM에 attach되지 않았다면 attach
    if (gJavaVM->GetEnv(reinterpret_cast<void **>(&env), JNI_VERSION_1_6) != JNI_OK) {
        gJavaVM->AttachCurrentThread(&env, nullptr);
        isAttached = true;
    }

    jmethodID instanceMethod = env->GetStaticMethodID(g_FlutterBridgeJavaClass,
                                                      "sendTapDetailsToJava",
                                                      "(FF)V");
    //"(Ljava/lang/String;)V");
    if (instanceMethod == nullptr) {
        LOGI("[Live2D C++] ❌ Failed to get javaMethodName ID: %s", "sendTapDetailsToJava");
        return;
    }

    // 실제로 Java 메서드를 호출
    env->CallStaticVoidMethod(g_FlutterBridgeJavaClass, instanceMethod, x, y);

    // 현재 스레드 detach
    if (isAttached) {
        gJavaVM->DetachCurrentThread();
    }
}

void logInfo(const char *className, const char *format, ...) {
    if (!g_DebugLogEnabled) {
        return;
    }

    va_list args;
    va_start(args, format);

    char buffer[1024]; // 적절한 버퍼 크기 설정
    vsnprintf(buffer, sizeof(buffer), format, args);
    va_end(args);

    LOGI("(%s) %s", className, buffer);
}

void logWarning(const char *className, const char *format, ...) {
    va_list args;
    va_start(args, format);

    char buffer[1024]; // 적절한 버퍼 크기 설정
    vsnprintf(buffer, sizeof(buffer), format, args);
    va_end(args);

    LOGW("(%s) %s", className, buffer);
}

void logError(const char *className, const char *format, ...) {
    va_list args;
    va_start(args, format);

    char buffer[1024];
    vsnprintf(buffer, sizeof(buffer), format, args);
    va_end(args);

    LOGE("(%s) %s", className, buffer);
}

void logTouchInfo(const char *className, const char *format, ...) {
    if (!g_DebugTouchLogEnabled) {
        return;
    }

    va_list args;
    va_start(args, format);

    char buffer[1024];
    vsnprintf(buffer, sizeof(buffer), format, args);
    va_end(args);

    LOGI("(%s) %s", className, buffer);
}


void nativeOnInit(const char *nativeTempDir, double scale, double x, double y,
                  int enableHeadTap, int enableBodyTap, int enableDebugLog,
                  int enableDebugTouchLog) { // FFI는 bool을 지원하지 않음
    logInfo(CLASS_NAME, "OnInit");
    LAppSettings::NativeTempDir = strdup(nativeTempDir);
    logInfo(CLASS_NAME, "[Live2D C++] NativeTempDir: %s", LAppSettings::NativeTempDir);
    LAppSettings::ModelScale = static_cast<float>(scale);
    LAppSettings::ModelOffsetX = static_cast<float>(x);
    LAppSettings::ModelOffsetY = static_cast<float>(y);
    LAppSettings::IsHeadTapEnabled = enableHeadTap != 0;
    LAppSettings::IsBodyTapEnabled = enableBodyTap != 0;
    g_DebugLogEnabled = enableDebugLog != 0;
    g_DebugTouchLogEnabled = enableDebugTouchLog != 0;

    callJavaMethodFromNative("onInitCompleted");
}

void nativeSetScale(double scale) {
    logInfo(CLASS_NAME, "SetScales: %f, %f, %f", scale);
    LAppSettings::ModelScale = static_cast<float>(scale);
}

void nativeSetOffset(double x, double y) {
    logInfo(CLASS_NAME, "TranslateModel: %f, %f", x, y);
    LAppSettings::ModelOffsetX = static_cast<float>(x);
    LAppSettings::ModelOffsetY = static_cast<float>(y);
}

void nativeOnStart() {
    logInfo(CLASS_NAME, "OnStart");
    LAppDelegate::GetInstance()->OnStart();
}

void nativeOnPause() {
    logInfo(CLASS_NAME, "OnPause");
    LAppDelegate::GetInstance()->OnPause();
}

void nativeOnStop() {
    logInfo(CLASS_NAME, "OnStop");
    LAppDelegate::GetInstance()->OnStop();
}

void nativeOnDestroy() {
    logInfo(CLASS_NAME, "OnDestroy");
    LAppDelegate::GetInstance()->OnDestroy();
}

void nativeOnTouchesBegan(double pointX, double pointY) {
    // LOGI("[Live2D C++] Touch Began: (%f, %f)", pointX, pointY);
    LAppDelegate::GetInstance()->OnTouchBegan(pointX, pointY);
}

void nativeOnTouchesEnded(double pointX, double pointY) {
    // LOGI("[Live2D C++] Touch Ended: (%f, %f)", pointX, pointY);
    LAppDelegate::GetInstance()->OnTouchEnded(pointX, pointY);
}

void nativeOnTouchesMoved(double pointX, double pointY) {
    // LOGI("[Live2D C++] Touch Moved: (%f, %f)", pointX, pointY);
    LAppDelegate::GetInstance()->OnTouchMoved(pointX, pointY);
}

void nativeOnTouch(double pointX, double pointY) {
    LAppDelegate::GetInstance()->OnTouch(pointX, pointY);
}

// FFI로 Flutter에서 호출할때 'std::string'를 사용하면 안된다.
// 대신에 'const char *'를 사용해야 한다.
void nativeSetModelList(const char *modelListStr, int modelToDisplay) {
    // LOGI("[Live2D C++] SetModelList: %s", modelListStr);
    LAppLive2DManager::GetInstance()->SetModelList(modelListStr, modelToDisplay);
}

void nativeSetModelIndex(int modelIndex) {
    logInfo(CLASS_NAME, "SetModelIndex: %d", modelIndex);
    LAppLive2DManager::GetInstance()->SetModelIndex(modelIndex);
}

void nativeStartMotion(const char *motionGroup, int motionIndex, int priority) {
    logInfo(CLASS_NAME, "StartMotion: %s, %d, %d", motionGroup, motionIndex, priority);
    std::string motionGroupStr(motionGroup);

    // 현재 모델 가져오기
    LAppModel *model = LAppLive2DManager::GetInstance()->GetModel(LAppSettings::CurrentModelIndex);
    if (model) {
        LAppSettings::CurrentMotionGroup = strdup(motionGroup);
        LAppSettings::CurrentMotionIndex = motionIndex;
        model->StartMotion(motionGroupStr.c_str(), motionIndex, priority);
    }
}

void nativeStartRandomMotion(const char *motionGroup, int priority) {
    logInfo(CLASS_NAME, "StartRandomMotion: %s, %d", motionGroup, priority);
    std::string motionGroupStr(motionGroup);

    LAppModel *model = LAppLive2DManager::GetInstance()->GetModel(LAppSettings::CurrentModelIndex);
    if (model) {
        LAppSettings::CurrentMotionGroup = strdup(motionGroup);
        model->StartRandomMotion(motionGroupStr.c_str(), priority);
    }
}

void nativeSetExpression(const char *expressionID) {
    logInfo(CLASS_NAME, "SetExpression: %s", expressionID);
    std::string expressionIDStr(expressionID);

    LAppModel *model = LAppLive2DManager::GetInstance()->GetModel(LAppSettings::CurrentModelIndex);
    if (model) {
        LAppSettings::CurrentExpressionID = strdup(expressionID);
        model->SetExpression(expressionIDStr.c_str());
    }
}

void nativeSetRandomExpression() {
    logInfo(CLASS_NAME, "SetRandomExpression");

    LAppModel *model = LAppLive2DManager::GetInstance()->GetModel(LAppSettings::CurrentModelIndex);
    if (model) {
        model->SetRandomExpression();
    }
}

void nativeSetLipSyncVolume(double value) {
    // LOGI("[Live2D C++] SetLipSyncVolume: %f", value);
    LAppSettings::LipSyncVolume = static_cast<float>(value);
}

JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM *vm, void *reserved) {
    gJavaVM = vm;

    LOGI("[Live2D C++] JNI_OnLoad called");

    JNIEnv *env;
    if (vm->GetEnv(reinterpret_cast<void **>(&env), JNI_VERSION_1_6) != JNI_OK) {
        return -1;
    }

    jclass clazz = env->FindClass("com/glitch9/flutter_live2d_ffi/FlutterBridgeJava");
    if (clazz == nullptr) {
        LOGE("[Live2D C++] ❌ Failed to get JNIEnv");
        return -1;
    }

    g_FlutterBridgeJavaClass = (jclass) env->NewGlobalRef(clazz);
    LOGI("[Live2D C++] JNI_OnLoad: FindClass for FlutterLive2DFFIPlugin succeeded!");

    return JNI_VERSION_1_6;
}

void JNICALL JNI_OnUnload(JavaVM *vm, void *reserved) {
    JNIEnv *env;
    if (vm->GetEnv(reinterpret_cast<void **>(&env), JNI_VERSION_1_6) != JNI_OK) {
        return;
    }

    env->DeleteGlobalRef(g_FlutterBridgeJavaClass);
}

// JNIEXPORT void JNICALL
// Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnStart(JNIEnv *env, jclass type) {
//     LAppDelegate::GetInstance()->OnStart();
// }
//
// JNIEXPORT void JNICALL
// Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnPause(JNIEnv *env, jclass type) {
//     LAppDelegate::GetInstance()->OnPause();
// }
//
// JNIEXPORT void JNICALL
// Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnStop(JNIEnv *env, jclass type) {
//     LAppDelegate::GetInstance()->OnStop();
// }
//
// JNIEXPORT void JNICALL
// Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnDestroy(
//         JNIEnv *env, jclass type) {
//     LAppDelegate::GetInstance()->OnDestroy();
// }

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnSurfaceCreated(
        JNIEnv *env, jclass type) {
    LOGI("nativeOnSurfaceCreated");
    LAppDelegate::GetInstance()->OnSurfaceCreate();
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnSurfaceChanged(
        JNIEnv *env, jclass type, jint width, jint height) {
    LAppDelegate::GetInstance()->OnSurfaceChanged(width, height);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnDrawFrame(
        JNIEnv *env, jclass type) {
    LAppDelegate::GetInstance()->Run();
}

//// 3가지의 터치 이벤트를 받아서 처리
// JNIEXPORT void JNICALL
// Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnTouchesBegan(
//         JNIEnv *env, jclass type, jfloat pointX, jfloat pointY) {
//     LAppDelegate::GetInstance()->OnTouchBegan(pointX, pointY);
// }
//
// JNIEXPORT void JNICALL
// Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnTouchesEnded(
//         JNIEnv *env, jclass type, jfloat pointX, jfloat pointY) {
//     LAppDelegate::GetInstance()->OnTouchEnded(pointX, pointY);
// }
//
// JNIEXPORT void JNICALL
// Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnTouchesMoved(
//         JNIEnv *env, jclass type, jfloat pointX, jfloat pointY) {
//     LAppDelegate::GetInstance()->OnTouchMoved(pointX, pointY);
// }

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnSurfaceTextureCreated(JNIEnv *env,
                                                                                      jclass type) {
    LOGI("[Live2D C++] OnSurfaceTextureCreated");
    LAppSettings::IsDestroyingSurfaceTexture = false;
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnSurfaceTextureDestroyed(JNIEnv *env,
                                                                                        jclass type) {
    LOGI("[Live2D C++] OnSurfaceTextureDestroyed");
    LAppSettings::IsDestroyingSurfaceTexture = true;
}
}

// #endif /* FLUTTER_BRIDGE_C_H */