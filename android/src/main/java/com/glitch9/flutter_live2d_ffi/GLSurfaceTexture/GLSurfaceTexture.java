package com.glitch9.flutter_live2d_ffi.GLSurfaceTexture;

import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.PorterDuff;
import android.graphics.SurfaceTexture;
import android.util.Log;
import android.view.Surface;

/**
 * Couples a Flutter SurfaceTexture with its dedicated EGL render thread.
 */
public final class GLSurfaceTexture {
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
    private boolean disposed;

    public GLSurfaceTexture(SurfaceTexture surfaceTexture, Renderer renderer) {
        this.surfaceTexture = surfaceTexture;
        this.renderer = renderer;
    }

    public synchronized boolean onSurfaceChanged(int width, int height) {
        if (disposed || width <= 0 || height <= 0) {
            return false;
        }

        surfaceTexture.setDefaultBufferSize(width, height);
        ensureStarted();
        return glTextureThread != null && glTextureThread.onWindowResize(width, height);
    }

    public synchronized boolean queueEvent(Runnable operation) {
        return queueEvent(operation, null);
    }

    public synchronized boolean queueEvent(Runnable operation, Runnable onRejected) {
        if (disposed) {
            return false;
        }
        ensureStarted();
        return glTextureThread != null
                && glTextureThread.queueEvent(operation, onRejected);
    }

    public synchronized void setRenderingPaused(boolean paused) {
        if (glTextureThread != null) {
            glTextureThread.setRenderingPaused(paused);
        }
    }

    private void ensureStarted() {
        if (glTextureThread != null || disposed) {
            return;
        }

        clearSurfaceTexture();
        surface = new Surface(surfaceTexture);
        glTextureThread = new GLTextureThread(surface, renderer);
        glTextureThread.start();
    }

    private void clearSurfaceTexture() {
        final Surface temporarySurface = new Surface(surfaceTexture);
        try {
            if (temporarySurface.isValid()) {
                final Canvas canvas = temporarySurface.lockCanvas(null);
                try {
                    canvas.drawColor(Color.TRANSPARENT, PorterDuff.Mode.CLEAR);
                } finally {
                    temporarySurface.unlockCanvasAndPost(canvas);
                }
            }
        } catch (RuntimeException error) {
            Log.w(TAG, "Unable to clear SurfaceTexture before EGL start", error);
        } finally {
            temporarySurface.release();
        }
    }

    public synchronized void disposeTexture() {
        if (disposed) {
            return;
        }
        disposed = true;

        if (glTextureThread != null) {
            glTextureThread.finishAndWait();
            glTextureThread = null;
        }
        if (surface != null) {
            surface.release();
            surface = null;
        }
    }
}
