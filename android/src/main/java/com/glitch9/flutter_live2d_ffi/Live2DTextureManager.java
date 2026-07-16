package com.glitch9.flutter_live2d_ffi;

import android.os.Handler;
import android.os.Looper;

import com.glitch9.flutter_live2d_ffi.GLSurfaceTexture.GLSurfaceTexture;

import io.flutter.view.TextureRegistry;

public class Live2DTextureManager {
    private final TextureRegistry textureRegistry;
    private GLSurfaceTexture glSurfaceTexture;

    public boolean textureIsNull() {
        return glSurfaceTexture == null;
    }

    public Live2DTextureManager(TextureRegistry textureRegistry) {
        this.textureRegistry = textureRegistry;
    }

    public void createSurfaceTexture() {
        if (Looper.myLooper() != Looper.getMainLooper()) {
            new Handler(Looper.getMainLooper()).post(new Runnable() {
                @Override
                public void run() {
                    createSurfaceTextureInternal();
                }
            });
            return;
        }
        createSurfaceTextureInternal();
    }

    private void createSurfaceTextureInternal() {
        // 1) Flutter TextureRegistry 통해 SurfaceTextureEntry 생성
        TextureRegistry.SurfaceTextureEntry entry = textureRegistry.createSurfaceTexture();
        // 2) SurfaceTexture 가져오기
        android.graphics.SurfaceTexture surfaceTexture = entry.surfaceTexture();

        disposeTexture();

        // 3) Native OpenGL 렌더러(별도 클래스) 시작
        glSurfaceTexture = new GLSurfaceTexture(surfaceTexture, new Live2DRenderer());

        FlutterBridgeJava.onSurfaceCreated(entry.id());
    }

    public void onSurfaceChanged(int width, int height) {
        if (glSurfaceTexture == null) {
            Live2DJavaLogger.severe("onSurfaceChanged is called, but GLSurfaceTexture is null");
            return;
        }
        glSurfaceTexture.onSurfaceChanged(width, height);
    }

    public void onRenderPaused() {
        disposeTexture();
    }

    public void onRenderResumed() {
        // Surface를 다시 만들어서 Flutter로 ID를 전달
        createSurfaceTexture();
    }

//    public void onRenderStopped() {
//        disposeTexture();
//    }
//
//    public synchronized void onRenderDestroyed() {
//        if (glSurfaceTexture != null) {
//            glSurfaceTexture.disposeRenderer(); // stop the renderer before releasing the texture
//            glSurfaceTexture.disposeTexture();
//            glSurfaceTexture = null;
//        }
//    }

    public synchronized void disposeTexture() {
        if (glSurfaceTexture != null) {
            glSurfaceTexture.disposeTexture();
            glSurfaceTexture = null;
        }
    }
}
