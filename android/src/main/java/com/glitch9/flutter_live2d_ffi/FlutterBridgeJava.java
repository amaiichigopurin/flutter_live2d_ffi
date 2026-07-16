package com.glitch9.flutter_live2d_ffi;

import java.util.Map;

/**
 * 자바 플러그인과 네이티브 코드 간의 통신을 위한 클래스
 * 호출: JNI를 통해 네이티브 코드에서 호출되는 메서드를 정의
 * 콜백: 네이티브 코드에서 호출되는 메서드를 플러터로 전달 (MethodChannel)
 */
public class FlutterBridgeJava {

    // Java => C++ -----------------------------------------------------------------
//    public static native void nativeOnStart();
//
//    public static native void nativeOnPause();
//
//    public static native void nativeOnStop();
//
//    public static native void nativeOnDestroy();

    public static native void nativeOnSurfaceCreated();

    public static native void nativeOnSurfaceChanged(int width, int height);

    public static native void nativeOnDrawFrame();

//    public static native void nativeOnTouchesBegan(float pointX, float pointY);
//
//    public static native void nativeOnTouchesMoved(float pointX, float pointY);
//
//    public static native void nativeOnTouchesEnded(float pointX, float pointY);

    public static native void nativeOnSurfaceTextureCreated();

    public static native void nativeOnSurfaceTextureDestroyed();


    // C++ => Java => Flutter  ---------------------------------------------------------------

    private static FlutterLive2DFFIPlugin getPlugin() {
        return FlutterLive2DFFIPlugin.getInstance();
    }

    private static Live2DTextureManager getTextureManager() {
        return getPlugin().getTextureManager();
    }

    private static boolean isRendering = false;
    private static boolean isModelLoaded = false;


    public static void callJavaMethodFromNative(String methodName) {
        Live2DJavaLogger.warning("FlutterBridgeJava.callJavaMethodFromNative: " + methodName);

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
                getTextureManager().onRenderPaused();
                isRendering = false;
                isModelLoaded = false;
                break;

            case "onModelLoadComplete":
                getTextureManager().onRenderResumed();
                isRendering = true;
                isModelLoaded = true;
                break;

            case "onRenderStopped":
            case "onRenderDestroyed":
                getTextureManager().disposeTexture();
                isRendering = false;
                break;

            default:
                break;
        }

        // arg는 Map<String, Object> 형식으로 전달
        getPlugin().invokeFlutterMethod(methodName, null);
    }

    public static void sendTapDetailsToJava(float x, float y) {
        getPlugin().invokeFlutterMethod("onTapModel", Map.of("x", x, "y", y));
    }

    // Java => Flutter  -----------------------------------------------------------------
    public static void onSurfaceCreated(long textureId) {
        getPlugin().invokeFlutterMethod("onSurfaceCreated", Map.of("textureId", textureId));
    }
}
