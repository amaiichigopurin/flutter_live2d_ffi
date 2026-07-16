package com.glitch9.flutter_live2d_ffi.GLSurfaceTexture;

import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.PorterDuff;
import android.graphics.SurfaceTexture;
import android.util.Log;
import android.view.Surface;

import com.glitch9.flutter_live2d_ffi.FlutterBridgeJava;

/**
 * SurfaceTexture를 이용해 OpenGL/EGL로 렌더링하는 예시 클래스
 */
public class GLSurfaceTexture {
    public interface Renderer {
        void onSurfaceCreated();

        void onSurfaceChanged(int width, int height);

        void onDrawFrame();

    }

    private static final String TAG = "GLSurfaceTexture";
    private final SurfaceTexture surfaceTexture;
    private final Renderer renderer;
    private GLTextureThread glTextureThread;
    private Surface surface;

    public GLSurfaceTexture(SurfaceTexture surfaceTexture, Renderer renderer) {
        this.surfaceTexture = surfaceTexture;
        this.renderer = renderer;
    }

    void createSurface() {
        // surface = new Surface(surfaceTexture);
        // Surface 생성 전에 투명하게 초기화
        Surface tmpSurface = new Surface(surfaceTexture);

        try {
            if (tmpSurface.isValid()) {
                Canvas canvas = tmpSurface.lockCanvas(null);
                canvas.drawColor(Color.TRANSPARENT, PorterDuff.Mode.CLEAR);
                tmpSurface.unlockCanvasAndPost(canvas);
            }
        } catch (Exception e) {
            Log.e(TAG, "Temp surface lock canvas failed: " + e.getMessage());
        } finally {
            tmpSurface.release();
        }

        surface = new Surface(surfaceTexture);

        if (glTextureThread == null) {
            glTextureThread = new GLTextureThread(surfaceTexture, renderer);
            glTextureThread.start();
        }

        FlutterBridgeJava.nativeOnSurfaceTextureCreated();
    }

    public void onSurfaceChanged(int width, int height) {
        Log.d(TAG, "onSurfaceChanged: " + width + "x" + height);

        createSurface();

        if (surfaceTexture != null) {
            surfaceTexture.setDefaultBufferSize(width, height);
            glTextureThread.onWindowResize(width, height);
        }
    }

//    public void disposeRenderer() {
//        Log.d(TAG, "onSurfaceDestroyed");
//        renderer.onSurfaceDestroyed();
//    }

    public void disposeTexture() {
        Log.d(TAG, "Disposing GLSurfaceTexture...");
        FlutterBridgeJava.nativeOnSurfaceTextureDestroyed();

        // Thread를 먼저 종료해야 함 (안그럼 튕김)
        if (glTextureThread != null) {
            glTextureThread.finish();
        }

        if (surface != null) {
            surface.release();
        }
    }
}

