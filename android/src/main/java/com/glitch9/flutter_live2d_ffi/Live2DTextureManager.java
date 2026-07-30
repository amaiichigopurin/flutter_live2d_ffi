package com.glitch9.flutter_live2d_ffi;

import android.os.Handler;
import android.os.Looper;

import androidx.annotation.Nullable;

import com.glitch9.flutter_live2d_ffi.GLSurfaceTexture.GLSurfaceTexture;

import io.flutter.view.TextureRegistry;

/** Owns the Flutter texture entry and its renderer as one disposable unit. */
public final class Live2DTextureManager {
    private final TextureRegistry textureRegistry;
    private final Handler mainHandler = new Handler(Looper.getMainLooper());

    @Nullable
    private TextureRegistry.SurfaceTextureEntry textureEntry;
    @Nullable
    private GLSurfaceTexture glSurfaceTexture;

    public Live2DTextureManager(TextureRegistry textureRegistry) {
        this.textureRegistry = textureRegistry;
    }

    public boolean textureIsNull() {
        return glSurfaceTexture == null;
    }

    public void createSurfaceTexture() {
        runOnMain(this::createSurfaceTextureInternal);
    }

    private synchronized void createSurfaceTextureInternal() {
        disposeTextureInternal();

        textureEntry = textureRegistry.createSurfaceTexture();
        glSurfaceTexture = new GLSurfaceTexture(
                textureEntry.surfaceTexture(),
                new Live2DRenderer()
        );
        FlutterBridgeJava.onSurfaceCreated(textureEntry.id());
    }

    public boolean onSurfaceChanged(int width, int height) {
        final GLSurfaceTexture texture = glSurfaceTexture;
        if (texture == null) {
            Live2DJavaLogger.severe("onSurfaceChanged called without a texture");
            return false;
        }
        return texture.onSurfaceChanged(width, height);
    }

    public boolean queueEvent(Runnable operation) {
        return queueEvent(operation, null);
    }

    public boolean queueEvent(Runnable operation, Runnable onRejected) {
        final GLSurfaceTexture texture = glSurfaceTexture;
        return texture != null && texture.queueEvent(operation, onRejected);
    }

    public void setRenderingPaused(boolean paused) {
        final GLSurfaceTexture texture = glSurfaceTexture;
        if (texture != null) {
            texture.setRenderingPaused(paused);
        }
    }

    public void disposeTexture() {
        runOnMain(this::disposeTextureInternal);
    }

    private synchronized void disposeTextureInternal() {
        if (glSurfaceTexture != null) {
            glSurfaceTexture.disposeTexture();
            glSurfaceTexture = null;
        }
        if (textureEntry != null) {
            textureEntry.release();
            textureEntry = null;
            FlutterBridgeJava.onSurfaceDestroyed();
        }
    }

    private void runOnMain(Runnable operation) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            operation.run();
        } else {
            mainHandler.post(operation);
        }
    }
}
