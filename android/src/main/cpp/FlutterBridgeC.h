/*
  기존 SDK 샘플의 JniBridgeC를 Flutter용으로 수정한 버전
  ✅ FFI로 호출할 함수들을 extern "C"로 감싸서 이름 맹글링 방지
  ✅ Flutter에서 DynamicLibrary.lookupFunction()으로 이 함수들을 호출 가능

  .hpp => .h로 변경

  *.hpp로 확장자를 변경하면 Flutter의 FFI에서 DynamicLibrary.lookupFunction()을 사용할 때 문제가 발생할 수 있습니다.
    이유는 C++의 이름 맹글링(Name Mangling) 때문입니다.

    ✅ 왜 .h 확장자를 유지해야 할까?
    C++과 FFI의 함수 이름 충돌 방지

    extern "C"을 사용해도 *.hpp 파일에서는 여전히 C++의 이름 맹글링이 일어날 가능성이 있음.
    *.h 확장자로 하면 C 언어 스타일의 인터페이스로 유지됨.
    Flutter FFI에서 C 스타일 함수 호출 필요

    Flutter의 ffi.DynamicLibrary는 기본적으로 C 라이브러리 (shared library .so, .dll, .dylib)를 로드하므로 C 스타일의 심볼이 필요함.
    일반적으로 C++ 헤더(.hpp)는 클래스와 템플릿을 포함

    extern "C"을 감싸더라도 .hpp 내부에서 C++ 전용 문법(클래스, 오버로딩 등)이 포함되면 FFI에서 사용이 어렵다.
*/

#ifndef FLUTTER_BRIDGE_C_H
#define FLUTTER_BRIDGE_C_H

#if defined(__GNUC__)
#define LIVE2D_FFI_EXPORT __attribute__((visibility("default")))
#else
#define LIVE2D_FFI_EXPORT
#endif

#ifdef __cplusplus
extern "C"
{
#endif

// Life cycle methods

// FFI는 bool을 지원하지 않기에 int로 변경
LIVE2D_FFI_EXPORT int nativeGetAbiVersion(void);
LIVE2D_FFI_EXPORT void nativeOnInit(const char *nativeTempDir, double scale, double x, double y,
                                   int enableHeadTap, int enableBodyTap,
                                   int enableDebugLog, int enableDebugTouchLog);
LIVE2D_FFI_EXPORT void nativeSetScale(double scale);
LIVE2D_FFI_EXPORT void nativeSetOffset(double x, double y);
LIVE2D_FFI_EXPORT void nativeOnStart(void);
LIVE2D_FFI_EXPORT void nativeOnPause(void);
LIVE2D_FFI_EXPORT void nativeOnStop(void);
LIVE2D_FFI_EXPORT void nativeOnDestroy(void);

// Added (2025.02.13)
LIVE2D_FFI_EXPORT void nativeOnSurfaceTextureCreated(void);
LIVE2D_FFI_EXPORT void nativeOnSurfaceTextureDestroyed(void);

// Model methods
LIVE2D_FFI_EXPORT void nativeSetModelList(const char *modelDir, int modelToDisplay);
LIVE2D_FFI_EXPORT void nativeSetModelIndex(int modelIndex);

// Motion methods
LIVE2D_FFI_EXPORT void nativeStartMotion(const char *motionGroup, int motionIndex, int priority);
LIVE2D_FFI_EXPORT void nativeStartRandomMotion(const char *motionGroup, int priority);
LIVE2D_FFI_EXPORT void nativeSetExpression(const char *expressionID);
LIVE2D_FFI_EXPORT void nativeSetRandomExpression(void);
LIVE2D_FFI_EXPORT void nativeSetLipSyncVolume(double value);
LIVE2D_FFI_EXPORT void nativeSetLipSync(double open, double form);

// Touch event methods
LIVE2D_FFI_EXPORT void nativeOnTouchesBegan(double pointX, double pointY);
LIVE2D_FFI_EXPORT void nativeOnTouchesEnded(double pointX, double pointY);
LIVE2D_FFI_EXPORT void nativeOnTouchesMoved(double pointX, double pointY);
LIVE2D_FFI_EXPORT void nativeOnTouch(double pointX, double pointY);

extern void callJavaMethodFromNative(const char *javaMethodName);
extern void sendTapDetailsToJava(float x, float y);
extern void logInfo(const char *className, const char *message, ...);
extern void logWarning(const char *className, const char *message, ...);
extern void logError(const char *className, const char *message, ...);
extern void logTouchInfo(const char *className, const char *message, ...);

#ifdef __cplusplus
}
#endif

#endif /* FLUTTER_BRIDGE_C_H */
