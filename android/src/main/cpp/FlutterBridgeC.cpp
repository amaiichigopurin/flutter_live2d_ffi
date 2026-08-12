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
#include <atomic>
#include <cmath>
#include <iostream>
#include <jni.h>
#include <string>

// for logging
#include <android/log.h>

#define LOG_TAG "[Live2D C++] "
#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__)
#define LOGW(...) __android_log_print(ANDROID_LOG_WARN, LOG_TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)
#define CLASS_NAME "FlutterBridgeC"

JavaVM *gJavaVM = nullptr;
static jclass g_FlutterBridgeJavaClass = nullptr;
// callJavaMethodFromNative / sendTapDetailsToJava의 methodID 캐시.
// g_FlutterBridgeJavaClass의 수명과 함께 무효화한다(JNI_OnLoad/OnUnload).
static jmethodID g_CallJavaMethodId = nullptr;
static jmethodID g_SendTapDetailsId = nullptr;
static bool g_DebugLogEnabled = true;
static bool g_DebugTouchLogEnabled = false;
static std::atomic<bool> g_SessionActive(false);

namespace {
    class ScopedUtfChars {
    public:
        ScopedUtfChars(JNIEnv *env, jstring value)
                : _env(env), _value(value), _chars(value == nullptr ? nullptr : env->GetStringUTFChars(value, nullptr)) {
        }

        ~ScopedUtfChars() {
            if (_chars != nullptr) {
                _env->ReleaseStringUTFChars(_value, _chars);
            }
        }

        const char *Get() const { return _chars; }

    private:
        JNIEnv *_env;
        jstring _value;
        const char *_chars;
    };

    class ScopedJniEnv {
    public:
        ScopedJniEnv() : _env(nullptr), _attached(false) {
            if (gJavaVM == nullptr) {
                return;
            }
            if (gJavaVM->GetEnv(reinterpret_cast<void **>(&_env), JNI_VERSION_1_6) == JNI_OK) {
                return;
            }
            if (gJavaVM->AttachCurrentThread(&_env, nullptr) == JNI_OK) {
                _attached = true;
            } else {
                _env = nullptr;
            }
        }

        ~ScopedJniEnv() {
            if (_attached && gJavaVM != nullptr) {
                gJavaVM->DetachCurrentThread();
            }
        }

        JNIEnv *Get() const { return _env; }

    private:
        JNIEnv *_env;
        bool _attached;
    };
}

extern "C"
{

void callJavaMethodFromNative(const char *javaMethodName) {
    if (javaMethodName == nullptr || g_FlutterBridgeJavaClass == nullptr) {
        return;
    }

    ScopedJniEnv scopedEnv;
    JNIEnv *env = scopedEnv.Get();
    if (env == nullptr) {
        LOGE("Unable to attach native thread to JVM");
        return;
    }

    // methodID는 클래스 수명 동안 불변이다. 매 호출마다 문자열 기반으로 찾으면
    // (OnStart/OnPause처럼 UI 스레드에서 동기로 불리는 경로에서) 그대로 프레임
    // 지터가 된다 → 한 번만 조회해 캐시한다.
    if (g_CallJavaMethodId == nullptr) {
        g_CallJavaMethodId = env->GetStaticMethodID(
                g_FlutterBridgeJavaClass,
                "callJavaMethodFromNative",
                "(Ljava/lang/String;)V"
        );
    }
    const jmethodID instanceMethod = g_CallJavaMethodId;
    if (instanceMethod == nullptr) {
        LOGE("Unable to find callJavaMethodFromNative for %s", javaMethodName);
        if (env->ExceptionCheck()) {
            env->ExceptionClear();
        }
        return;
    }

    jstring methodName = env->NewStringUTF(javaMethodName);
    if (methodName == nullptr) {
        return;
    }
    env->CallStaticVoidMethod(g_FlutterBridgeJavaClass, instanceMethod, methodName);
    env->DeleteLocalRef(methodName);
    if (env->ExceptionCheck()) {
        LOGE("Java callback failed for %s", javaMethodName);
        env->ExceptionClear();
    }
}

void sendTapDetailsToJava(float x, float y) {
    if (g_FlutterBridgeJavaClass == nullptr) {
        return;
    }

    ScopedJniEnv scopedEnv;
    JNIEnv *env = scopedEnv.Get();
    if (env == nullptr) {
        return;
    }
    if (g_SendTapDetailsId == nullptr) {
        g_SendTapDetailsId = env->GetStaticMethodID(
                g_FlutterBridgeJavaClass,
                "sendTapDetailsToJava",
                "(FF)V"
        );
    }
    const jmethodID instanceMethod = g_SendTapDetailsId;
    if (instanceMethod == nullptr) {
        if (env->ExceptionCheck()) {
            env->ExceptionClear();
        }
        return;
    }

    env->CallStaticVoidMethod(g_FlutterBridgeJavaClass, instanceMethod, x, y);
    if (env->ExceptionCheck()) {
        env->ExceptionClear();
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

int nativeGetAbiVersion() {
    return 1;
}

void nativeOnInit(const char *nativeTempDir, double scale, double x, double y,
                  int enableHeadTap, int enableBodyTap, int enableDebugLog,
                  int enableDebugTouchLog) { // FFI는 bool을 지원하지 않음
    if (nativeTempDir == nullptr || nativeTempDir[0] == '\0'
        || !std::isfinite(scale) || scale <= 0.0
        || !std::isfinite(x) || !std::isfinite(y)) {
        logError(CLASS_NAME, "Invalid nativeOnInit arguments");
        return;
    }
    logInfo(CLASS_NAME, "OnInit");
    g_SessionActive.store(true);
    LAppSettings::NativeTempDir = nativeTempDir;
    logInfo(CLASS_NAME, "NativeTempDir: %s", LAppSettings::NativeTempDir.c_str());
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
    if (!std::isfinite(scale) || scale <= 0.0) {
        logError(CLASS_NAME, "Invalid scale: %f", scale);
        return;
    }
    logInfo(CLASS_NAME, "SetScale: %f", scale);
    LAppSettings::ModelScale = static_cast<float>(scale);
}

void nativeSetOffset(double x, double y) {
    if (!std::isfinite(x) || !std::isfinite(y)) {
        logError(CLASS_NAME, "Invalid offset: %f, %f", x, y);
        return;
    }
    logInfo(CLASS_NAME, "TranslateModel: %f, %f", x, y);
    LAppSettings::ModelOffsetX = static_cast<float>(x);
    LAppSettings::ModelOffsetY = static_cast<float>(y);
}

void nativeOnStart() {
    logInfo(CLASS_NAME, "OnStart");
    LAppDelegate::GetInstance()->OnStart();
}

void nativeOnPause() {
    if (!g_SessionActive.load()) return;
    logInfo(CLASS_NAME, "OnPause");
    LAppDelegate::GetInstance()->OnPause();
}

void nativeOnStop() {
    if (!g_SessionActive.load()) return;
    logInfo(CLASS_NAME, "OnStop");
    LAppDelegate::GetInstance()->OnStop();
}

void nativeOnDestroy() {
    if (!g_SessionActive.exchange(false)) return;
    logInfo(CLASS_NAME, "OnDestroy");
    LAppDelegate::GetInstance()->OnDestroy();
}

void nativeOnTouchesBegan(double pointX, double pointY) {
    if (!std::isfinite(pointX) || !std::isfinite(pointY)) return;
    LAppDelegate::GetInstance()->OnTouchBegan(pointX, pointY);
}

void nativeOnTouchesEnded(double pointX, double pointY) {
    if (!std::isfinite(pointX) || !std::isfinite(pointY)) return;
    LAppDelegate::GetInstance()->OnTouchEnded(pointX, pointY);
}

void nativeOnTouchesMoved(double pointX, double pointY) {
    if (!std::isfinite(pointX) || !std::isfinite(pointY)) return;
    LAppDelegate::GetInstance()->OnTouchMoved(pointX, pointY);
}

void nativeOnTouch(double pointX, double pointY) {
    if (!std::isfinite(pointX) || !std::isfinite(pointY)) return;
    LAppDelegate::GetInstance()->OnTouch(pointX, pointY);
}

// FFI로 Flutter에서 호출할때 'std::string'를 사용하면 안된다.
// 대신에 'const char *'를 사용해야 한다.
void nativeSetModelList(const char *modelListStr, int modelToDisplay) {
    if (modelListStr == nullptr || modelListStr[0] == '\0' || modelToDisplay < 0) {
        logError(CLASS_NAME, "Invalid model list or index");
        return;
    }
    LAppLive2DManager::GetInstance()->SetModelList(modelListStr, modelToDisplay);
}

void nativeSetModelIndex(int modelIndex) {
    if (modelIndex < 0) {
        logError(CLASS_NAME, "Invalid model index: %d", modelIndex);
        return;
    }
    logInfo(CLASS_NAME, "SetModelIndex: %d", modelIndex);
    LAppLive2DManager::GetInstance()->SetModelIndex(modelIndex);
}

void nativeStartMotion(const char *motionGroup, int motionIndex, int priority) {
    if (motionGroup == nullptr || motionGroup[0] == '\0' || motionIndex < 0 || priority < 0) {
        logError(CLASS_NAME, "Invalid motion arguments");
        return;
    }
    logInfo(CLASS_NAME, "StartMotion: %s, %d, %d", motionGroup, motionIndex, priority);
    std::string motionGroupStr(motionGroup);

    // 현재 모델 가져오기
    LAppModel *model = LAppLive2DManager::GetInstance()->GetModel(0);
    if (model) {
        LAppSettings::CurrentMotionGroup = motionGroup;
        LAppSettings::CurrentMotionIndex = motionIndex;
        model->StartMotion(motionGroupStr.c_str(), motionIndex, priority);
    }
}

void nativeStartRandomMotion(const char *motionGroup, int priority) {
    if (motionGroup == nullptr || motionGroup[0] == '\0' || priority < 0) {
        logError(CLASS_NAME, "Invalid random motion arguments");
        return;
    }
    logInfo(CLASS_NAME, "StartRandomMotion: %s, %d", motionGroup, priority);
    std::string motionGroupStr(motionGroup);

    LAppModel *model = LAppLive2DManager::GetInstance()->GetModel(0);
    if (model) {
        LAppSettings::CurrentMotionGroup = motionGroup;
        model->StartRandomMotion(motionGroupStr.c_str(), priority);
    }
}

void nativeSetExpression(const char *expressionID) {
    if (expressionID == nullptr || expressionID[0] == '\0') {
        logError(CLASS_NAME, "Expression id must not be empty");
        return;
    }
    logInfo(CLASS_NAME, "SetExpression: %s", expressionID);
    std::string expressionIDStr(expressionID);

    LAppModel *model = LAppLive2DManager::GetInstance()->GetModel(0);
    if (model) {
        LAppSettings::CurrentExpressionID = expressionID;
        model->SetExpression(expressionIDStr.c_str());
    }
}

void nativeSetRandomExpression() {
    logInfo(CLASS_NAME, "SetRandomExpression");

    LAppModel *model = LAppLive2DManager::GetInstance()->GetModel(0);
    if (model) {
        model->SetRandomExpression();
    }
}

void nativeSetLipSyncVolume(double value) {
    if (!std::isfinite(value)) return;
    const double clamped = value < 0.0 ? 0.0 : (value > 1.0 ? 1.0 : value);
    LAppSettings::LipSyncVolume = static_cast<float>(clamped);
    LAppSettings::LipSyncForm = 0.0f;
}

void nativeSetLipSync(double open, double form) {
    if (!std::isfinite(open) || !std::isfinite(form)) return;
    LAppSettings::LipSyncVolume =
            static_cast<float>(open < 0.0 ? 0.0 : (open > 1.0 ? 1.0 : open));
    LAppSettings::LipSyncForm =
            static_cast<float>(form < -1.0 ? -1.0 : (form > 1.0 ? 1.0 : form));
}

void nativeOnSurfaceTextureCreated() {
    LAppSettings::IsDestroyingSurfaceTexture = false;
}

void nativeOnSurfaceTextureDestroyed() {
    LAppSettings::IsDestroyingSurfaceTexture = true;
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
    env->DeleteLocalRef(clazz);
    g_CallJavaMethodId = nullptr; // 새 클래스 참조 → methodID 캐시 무효화
    g_SendTapDetailsId = nullptr;
    if (g_FlutterBridgeJavaClass == nullptr) {
        return -1;
    }
    LOGI("[Live2D C++] JNI_OnLoad: FindClass for FlutterLive2DFFIPlugin succeeded!");

    return JNI_VERSION_1_6;
}

void JNICALL JNI_OnUnload(JavaVM *vm, void *reserved) {
    JNIEnv *env;
    if (vm->GetEnv(reinterpret_cast<void **>(&env), JNI_VERSION_1_6) != JNI_OK) {
        return;
    }

    if (g_FlutterBridgeJavaClass != nullptr) {
        env->DeleteGlobalRef(g_FlutterBridgeJavaClass);
        g_FlutterBridgeJavaClass = nullptr;
    }
    g_CallJavaMethodId = nullptr;
    g_SendTapDetailsId = nullptr;
    gJavaVM = nullptr;
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnInit(
        JNIEnv *env, jclass, jstring nativeTempDir, jdouble scale,
        jdouble offsetX, jdouble offsetY, jint enableHeadTap,
        jint enableBodyTap, jint enableDebugLog, jint enableDebugTouchLog) {
    ScopedUtfChars tempDir(env, nativeTempDir);
    nativeOnInit(tempDir.Get(), scale, offsetX, offsetY, enableHeadTap, enableBodyTap,
                 enableDebugLog, enableDebugTouchLog);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeSetScale(
        JNIEnv *, jclass, jdouble scale) {
    nativeSetScale(scale);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeSetOffset(
        JNIEnv *, jclass, jdouble offsetX, jdouble offsetY) {
    nativeSetOffset(offsetX, offsetY);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnStart(JNIEnv *, jclass) {
    nativeOnStart();
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnPause(JNIEnv *, jclass) {
    nativeOnPause();
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnStop(JNIEnv *, jclass) {
    nativeOnStop();
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnDestroy(JNIEnv *, jclass) {
    nativeOnDestroy();
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeSetModelList(
        JNIEnv *env, jclass, jstring modelList, jint modelToDisplay) {
    ScopedUtfChars models(env, modelList);
    nativeSetModelList(models.Get(), modelToDisplay);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeSetModelIndex(
        JNIEnv *, jclass, jint modelIndex) {
    nativeSetModelIndex(modelIndex);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeStartMotion(
        JNIEnv *env, jclass, jstring motionGroup, jint motionIndex, jint priority) {
    ScopedUtfChars group(env, motionGroup);
    nativeStartMotion(group.Get(), motionIndex, priority);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeStartRandomMotion(
        JNIEnv *env, jclass, jstring motionGroup, jint priority) {
    ScopedUtfChars group(env, motionGroup);
    nativeStartRandomMotion(group.Get(), priority);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeSetExpression(
        JNIEnv *env, jclass, jstring expressionId) {
    ScopedUtfChars expression(env, expressionId);
    nativeSetExpression(expression.Get());
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeSetRandomExpression(
        JNIEnv *, jclass) {
    nativeSetRandomExpression();
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeSetLipSyncVolume(
        JNIEnv *, jclass, jdouble volume) {
    nativeSetLipSyncVolume(volume);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeSetLipSync(
        JNIEnv *, jclass, jdouble open, jdouble form) {
    nativeSetLipSync(open, form);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnTouchesBegan(
        JNIEnv *, jclass, jdouble pointX, jdouble pointY) {
    nativeOnTouchesBegan(pointX, pointY);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnTouchesMoved(
        JNIEnv *, jclass, jdouble pointX, jdouble pointY) {
    nativeOnTouchesMoved(pointX, pointY);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnTouchesEnded(
        JNIEnv *, jclass, jdouble pointX, jdouble pointY) {
    nativeOnTouchesEnded(pointX, pointY);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnTouch(
        JNIEnv *, jclass, jdouble pointX, jdouble pointY) {
    nativeOnTouch(pointX, pointY);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnSurfaceCreated(
        JNIEnv *env, jclass type) {
    LOGI("nativeOnSurfaceCreated");
    g_SessionActive.store(true);
    LAppDelegate::GetInstance()->OnSurfaceCreate();
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnSurfaceChanged(
        JNIEnv *env, jclass type, jint width, jint height) {
    if (!g_SessionActive.load() || width <= 0 || height <= 0) return;
    LAppDelegate::GetInstance()->OnSurfaceChanged(width, height);
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnDrawFrame(
        JNIEnv *env, jclass type) {
    if (!g_SessionActive.load()) return;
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
    nativeOnSurfaceTextureCreated();
}

JNIEXPORT void JNICALL
Java_com_glitch9_flutter_1live2d_1ffi_FlutterBridgeJava_nativeOnSurfaceTextureDestroyed(JNIEnv *env,
                                                                                        jclass type) {
    LOGI("[Live2D C++] OnSurfaceTextureDestroyed");
    nativeOnSurfaceTextureDestroyed();
}
}

// #endif /* FLUTTER_BRIDGE_C_H */
