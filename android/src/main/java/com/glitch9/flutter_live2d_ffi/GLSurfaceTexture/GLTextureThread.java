package com.glitch9.flutter_live2d_ffi.GLSurfaceTexture;

import android.opengl.GLUtils;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.view.Choreographer;
import android.view.Surface;

import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

import javax.microedition.khronos.egl.EGL10;
import javax.microedition.khronos.egl.EGLConfig;
import javax.microedition.khronos.egl.EGLContext;
import javax.microedition.khronos.egl.EGLDisplay;
import javax.microedition.khronos.egl.EGLSurface;

/**
 * Owns the EGL context and executes every Live2D/GL operation on one thread.
 */
public final class GLTextureThread extends Thread {
    private static final String TAG = "GLTextureThread";
    private static final int EGL_CONTEXT_CLIENT_VERSION = 0x3098;
    private static final int EGL_OPENGL_ES2_BIT = 4;
    private static final long SHUTDOWN_TIMEOUT_SECONDS = 5L;
    private static final long TARGET_FRAME_INTERVAL_NANOS = 1_000_000_000L / 60L;

    private final Surface surface;
    private final GLSurfaceTexture.Renderer renderer;
    private final CountDownLatch ready = new CountDownLatch(1);
    private final CountDownLatch terminated = new CountDownLatch(1);

    private volatile Handler renderHandler;
    private volatile Choreographer choreographer;
    private volatile boolean finished;
    private volatile boolean renderingPaused;
    private volatile boolean sizeChanged;
    private int width;
    private int height;
    private long lastFrameTimeNanos;

    private EGL10 egl;
    private EGLDisplay eglDisplay = EGL10.EGL_NO_DISPLAY;
    private EGLConfig eglConfig;
    private EGLContext eglContext = EGL10.EGL_NO_CONTEXT;
    private EGLSurface eglSurface = EGL10.EGL_NO_SURFACE;

    public GLTextureThread(Surface surface, GLSurfaceTexture.Renderer renderer) {
        super("Live2D-GL");
        this.surface = surface;
        this.renderer = renderer;
    }

    @Override
    public void run() {
        Looper.prepare();
        renderHandler = new Handler(Looper.myLooper());

        try {
            initGL();
            renderer.onSurfaceCreated();
            choreographer = Choreographer.getInstance();
            ready.countDown();

            if (!finished) {
                choreographer.postFrameCallback(frameCallback);
                Looper.loop();
            }
        } catch (Throwable error) {
            Log.e(TAG, "Render thread failed", error);
        } finally {
            ready.countDown();
            final Choreographer currentChoreographer = choreographer;
            if (currentChoreographer != null) {
                currentChoreographer.removeFrameCallback(frameCallback);
            }
            finishGL();
            renderHandler = null;
            choreographer = null;
            terminated.countDown();
        }
    }

    private final Choreographer.FrameCallback frameCallback = new Choreographer.FrameCallback() {
        @Override
        public void doFrame(long frameTimeNanos) {
            if (finished) {
                quitRenderLooper();
                return;
            }

            if (renderingPaused) {
                choreographer.postFrameCallback(this);
                return;
            }

            if (lastFrameTimeNanos != 0L
                    && frameTimeNanos - lastFrameTimeNanos < TARGET_FRAME_INTERVAL_NANOS) {
                choreographer.postFrameCallback(this);
                return;
            }
            lastFrameTimeNanos = frameTimeNanos;

            try {
                if (sizeChanged) {
                    if (!recreateSurface()) {
                        throw new IllegalStateException("Unable to recreate EGL surface");
                    }
                    renderer.onSurfaceChanged(width, height);
                    sizeChanged = false;
                }

                if (!makeCurrent()) {
                    throw new IllegalStateException("Unable to make EGL context current");
                }

                renderer.onDrawFrame();
                if (!egl.eglSwapBuffers(eglDisplay, eglSurface)) {
                    throw new IllegalStateException(
                            "eglSwapBuffers failed: " + eglErrorString()
                    );
                }
            } catch (Throwable error) {
                Log.e(TAG, "Stopping renderer after frame failure", error);
                finished = true;
                quitRenderLooper();
                return;
            }

            final Choreographer currentChoreographer = choreographer;
            if (!finished && currentChoreographer != null) {
                currentChoreographer.postFrameCallback(this);
            }
        }
    };

    public void setRenderingPaused(boolean paused) {
        renderingPaused = paused;
    }

    public boolean queueEvent(Runnable operation) {
        return queueEvent(operation, null);
    }

    public boolean queueEvent(Runnable operation, Runnable onRejected) {
        if (operation == null || finished) {
            return false;
        }

        try {
            if (!ready.await(SHUTDOWN_TIMEOUT_SECONDS, TimeUnit.SECONDS)) {
                Log.e(TAG, "Timed out waiting for render thread initialization");
                return false;
            }
        } catch (InterruptedException error) {
            Thread.currentThread().interrupt();
            return false;
        }

        final Handler handler = renderHandler;
        return handler != null && handler.post(() -> {
            if (!finished) {
                operation.run();
            } else if (onRejected != null) {
                onRejected.run();
            }
        });
    }

    public boolean onWindowResize(int width, int height) {
        if (width <= 0 || height <= 0) {
            Log.e(TAG, "Ignoring invalid surface size: " + width + "x" + height);
            return false;
        }

        return queueEvent(() -> {
            this.width = width;
            this.height = height;
            sizeChanged = true;
        });
    }

    public void finishAndWait() {
        finished = true;

        final Handler handler = renderHandler;
        if (handler != null) {
            handler.post(this::quitRenderLooper);
        } else {
            interrupt();
        }

        if (Thread.currentThread() == this) {
            return;
        }

        try {
            if (!terminated.await(SHUTDOWN_TIMEOUT_SECONDS, TimeUnit.SECONDS)) {
                Log.e(TAG, "Timed out waiting for render thread shutdown");
            }
        } catch (InterruptedException error) {
            Thread.currentThread().interrupt();
        }
    }

    private void quitRenderLooper() {
        final Choreographer currentChoreographer = choreographer;
        if (currentChoreographer != null) {
            currentChoreographer.removeFrameCallback(frameCallback);
        }

        final Looper looper = Looper.myLooper();
        if (looper != null) {
            looper.quitSafely();
        }
    }

    private void initGL() {
        egl = (EGL10) EGLContext.getEGL();
        eglDisplay = egl.eglGetDisplay(EGL10.EGL_DEFAULT_DISPLAY);
        if (eglDisplay == EGL10.EGL_NO_DISPLAY) {
            throw new IllegalStateException("eglGetDisplay failed: " + eglErrorString());
        }

        final int[] version = new int[2];
        if (!egl.eglInitialize(eglDisplay, version)) {
            throw new IllegalStateException("eglInitialize failed: " + eglErrorString());
        }

        eglConfig = chooseEglConfig();
        eglContext = egl.eglCreateContext(
                eglDisplay,
                eglConfig,
                EGL10.EGL_NO_CONTEXT,
                new int[]{EGL_CONTEXT_CLIENT_VERSION, 2, EGL10.EGL_NONE}
        );
        if (eglContext == null || eglContext == EGL10.EGL_NO_CONTEXT) {
            throw new IllegalStateException("eglCreateContext failed: " + eglErrorString());
        }

        if (!recreateSurface()) {
            throw new IllegalStateException("eglCreateWindowSurface failed: " + eglErrorString());
        }
    }

    private EGLConfig chooseEglConfig() {
        final int[] configsCount = new int[1];
        final EGLConfig[] configs = new EGLConfig[1];
        final int[] configSpec = {
                EGL10.EGL_RENDERABLE_TYPE, EGL_OPENGL_ES2_BIT,
                EGL10.EGL_RED_SIZE, 8,
                EGL10.EGL_GREEN_SIZE, 8,
                EGL10.EGL_BLUE_SIZE, 8,
                EGL10.EGL_ALPHA_SIZE, 8,
                EGL10.EGL_DEPTH_SIZE, 0,
                EGL10.EGL_STENCIL_SIZE, 0,
                EGL10.EGL_SURFACE_TYPE, EGL10.EGL_WINDOW_BIT,
                EGL10.EGL_NONE
        };

        if (!egl.eglChooseConfig(eglDisplay, configSpec, configs, 1, configsCount)
                || configsCount[0] == 0) {
            throw new IllegalStateException("eglChooseConfig failed: " + eglErrorString());
        }
        return configs[0];
    }

    private boolean recreateSurface() {
        destroySurface();

        try {
            eglSurface = egl.eglCreateWindowSurface(eglDisplay, eglConfig, surface, null);
        } catch (IllegalArgumentException error) {
            Log.e(TAG, "Invalid Android surface", error);
            eglSurface = EGL10.EGL_NO_SURFACE;
            return false;
        }

        return eglSurface != null
                && eglSurface != EGL10.EGL_NO_SURFACE
                && makeCurrent();
    }

    private boolean makeCurrent() {
        if (egl == null
                || eglDisplay == EGL10.EGL_NO_DISPLAY
                || eglContext == EGL10.EGL_NO_CONTEXT
                || eglSurface == EGL10.EGL_NO_SURFACE) {
            return false;
        }

        if (eglContext.equals(egl.eglGetCurrentContext())
                && eglSurface.equals(egl.eglGetCurrentSurface(EGL10.EGL_DRAW))) {
            return true;
        }

        if (!egl.eglMakeCurrent(eglDisplay, eglSurface, eglSurface, eglContext)) {
            Log.e(TAG, "eglMakeCurrent failed: " + eglErrorString());
            return false;
        }
        return true;
    }

    private void destroySurface() {
        if (egl == null || eglDisplay == EGL10.EGL_NO_DISPLAY) {
            return;
        }

        egl.eglMakeCurrent(
                eglDisplay,
                EGL10.EGL_NO_SURFACE,
                EGL10.EGL_NO_SURFACE,
                EGL10.EGL_NO_CONTEXT
        );
        if (eglSurface != null && eglSurface != EGL10.EGL_NO_SURFACE) {
            egl.eglDestroySurface(eglDisplay, eglSurface);
        }
        eglSurface = EGL10.EGL_NO_SURFACE;
    }

    private void finishGL() {
        if (egl == null) {
            return;
        }

        destroySurface();
        if (eglDisplay != EGL10.EGL_NO_DISPLAY
                && eglContext != null
                && eglContext != EGL10.EGL_NO_CONTEXT) {
            egl.eglDestroyContext(eglDisplay, eglContext);
        }
        eglContext = EGL10.EGL_NO_CONTEXT;

        if (eglDisplay != EGL10.EGL_NO_DISPLAY) {
            egl.eglTerminate(eglDisplay);
        }
        eglDisplay = EGL10.EGL_NO_DISPLAY;
        eglConfig = null;
        egl = null;
    }

    private String eglErrorString() {
        return egl == null ? "EGL unavailable" : GLUtils.getEGLErrorString(egl.eglGetError());
    }
}
