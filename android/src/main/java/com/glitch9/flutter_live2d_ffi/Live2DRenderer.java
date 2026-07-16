package com.glitch9.flutter_live2d_ffi;

import com.glitch9.flutter_live2d_ffi.GLSurfaceTexture.GLSurfaceTexture;


public class Live2DRenderer implements GLSurfaceTexture.Renderer {

    @Override
    public void onSurfaceCreated() {
        Live2DJavaLogger.info("Live2DGLRenderer.onSurfaceCreated");
        FlutterBridgeJava.nativeOnSurfaceCreated();
    }

    @Override
    public void onSurfaceChanged(int width, int height) {
        Live2DJavaLogger.info("Live2DGLRenderer.onSurfaceChanged: " + width + "x" + height);
        FlutterBridgeJava.nativeOnSurfaceChanged(width, height);
    }

    @Override
    public void onDrawFrame() {
        // 프레임 렌더링 수행
        // Live2DJavaLogger.info("Live2DGLRenderer.onDrawFrame");
        FlutterBridgeJava.nativeOnDrawFrame();
    }
}
