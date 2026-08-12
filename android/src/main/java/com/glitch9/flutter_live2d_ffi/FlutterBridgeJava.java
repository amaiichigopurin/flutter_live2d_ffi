package com.glitch9.flutter_live2d_ffi;

import java.util.Map;

/**
 * 자바 플러그인과 네이티브 코드 간의 통신을 위한 클래스
 * 호출: JNI를 통해 네이티브 코드에서 호출되는 메서드를 정의
 * 콜백: 네이티브 코드에서 호출되는 메서드를 플러터로 전달 (MethodChannel)
 */
public class FlutterBridgeJava {

    // Java => C++ -----------------------------------------------------------------
    public static native void nativeOnInit(
            String nativeTempDir,
            double scale,
            double offsetX,
            double offsetY,
            int enableHeadTap,
            int enableBodyTap,
            int enableDebugLog,
            int enableDebugTouchLog
    );

    public static native void nativeSetScale(double scale);

    public static native void nativeSetOffset(double offsetX, double offsetY);

    public static native void nativeOnStart();

    public static native void nativeOnPause();

    public static native void nativeOnStop();

    public static native void nativeOnDestroy();

    public static native void nativeSetModelList(String modelList, int modelToDisplay);

    public static native void nativeSetModelIndex(int modelIndex);

    public static native void nativeStartMotion(String motionGroup, int motionIndex, int priority);

    public static native void nativeStartRandomMotion(String motionGroup, int priority);

    public static native void nativeSetExpression(String expressionId);

    public static native void nativeSetRandomExpression();

    public static native void nativeSetLipSyncVolume(double volume);

    public static native void nativeSetLipSync(double open, double form);

    public static native void nativeOnTouchesBegan(double pointX, double pointY);

    public static native void nativeOnTouchesMoved(double pointX, double pointY);

    public static native void nativeOnTouchesEnded(double pointX, double pointY);

    public static native void nativeOnTouch(double pointX, double pointY);

    public static native void nativeOnSurfaceCreated();

    public static native void nativeOnSurfaceChanged(int width, int height);

    public static native void nativeOnDrawFrame();

    // C++ => Java => Flutter  ---------------------------------------------------------------

    private static FlutterLive2DFFIPlugin getPlugin() {
        return FlutterLive2DFFIPlugin.getInstance();
    }

    private static boolean isRendering = false;
    private static boolean isModelLoaded = false;


    // onRenderStarted/onRenderPaused는 로비에서 폰 시트를 여닫을 때마다 Dart UI
    // 스레드가 동기 FFI로 들어온다. 여기서 무조건 로그를 쓰면 Log.w(문자열 결합
    // + 로그 write)가 그 프레임에 그대로 얹힌다 → 기본은 끄고, 브리지 호출을
    // 추적해야 할 때만 true로 바꾼다.
    private static final boolean VERBOSE = false;

    public static void callJavaMethodFromNative(String methodName) {
        if (VERBOSE) {
            Live2DJavaLogger.warning("FlutterBridgeJava.callJavaMethodFromNative: " + methodName);
        }

        switch (methodName) {
            case "onRenderStarted":
                isRendering = true;
                break;

            case "onRenderPaused":
                // this callback is meaningless in Android
                isRendering = false;
                break;

            case "onRenderResumed":
                // this callback is meaningless in Android
                isRendering = true;
                break;

            case "onModelLoadStart":
                isRendering = false;
                isModelLoaded = false;
                break;

            case "onModelLoadComplete":
                isRendering = true;
                isModelLoaded = true;
                break;

            case "onRenderStopped":
            case "onRenderDestroyed":
                isRendering = false;
                break;

            default:
                break;
        }

        // arg는 Map<String, Object> 형식으로 전달
        final FlutterLive2DFFIPlugin plugin = getPlugin();
        if (plugin != null) {
            plugin.invokeFlutterMethod(methodName, null);
        }
    }

    public static void sendTapDetailsToJava(float x, float y) {
        final FlutterLive2DFFIPlugin plugin = getPlugin();
        if (plugin != null) {
            plugin.invokeFlutterMethod("onTapModel", Map.of("x", x, "y", y));
        }
    }

    // Java => Flutter  -----------------------------------------------------------------
    public static void onSurfaceCreated(long textureId) {
        final FlutterLive2DFFIPlugin plugin = getPlugin();
        if (plugin != null) {
            plugin.invokeFlutterMethod("onSurfaceCreated", Map.of("textureId", textureId));
        }
    }

    public static void onSurfaceDestroyed() {
        final FlutterLive2DFFIPlugin plugin = getPlugin();
        if (plugin != null) {
            plugin.invokeFlutterMethod("onSurfaceDestroyed", null);
        }
    }
}
