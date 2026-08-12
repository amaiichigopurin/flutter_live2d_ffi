package com.glitch9.flutter_live2d_ffi;

import android.content.Context;
import android.os.Handler;
import android.os.Looper;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.glitch9.flutter_live2d_ffi.RMS.RMSExtractor;

import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/** Flutter plugin entry point and serialized Android-to-native command bridge. */
public final class FlutterLive2DFFIPlugin
        implements FlutterPlugin, MethodChannel.MethodCallHandler {
    private static final String CHANNEL = "flutter_live2d_ffi";
    private static final String RMS_CHANNEL = "flutter_live2d_lip_sync";
    private static final String LIB_NAME = "live2d";

    @Nullable
    private static FlutterLive2DFFIPlugin instance;

    @Nullable
    public static FlutterLive2DFFIPlugin getInstance() {
        return instance;
    }

    private final Handler mainHandler = new Handler(Looper.getMainLooper());
    private MethodChannel channel;
    private MethodChannel rmsChannel;
    private RMSExtractor rmsExtractor;
    private Live2DTextureManager textureManager;
    private boolean nativeLibraryLoaded;

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        instance = this;

        try {
            System.loadLibrary(LIB_NAME);
            nativeLibraryLoaded = true;
            Live2DJavaLogger.info("liblive2d.so loaded successfully");
        } catch (UnsatisfiedLinkError error) {
            nativeLibraryLoaded = false;
            Live2DJavaLogger.severe("Unable to load liblive2d.so: " + error.getMessage());
        }

        final Context context = binding.getApplicationContext();
        channel = new MethodChannel(binding.getBinaryMessenger(), CHANNEL);
        channel.setMethodCallHandler(this);

        rmsChannel = new MethodChannel(binding.getBinaryMessenger(), RMS_CHANNEL);
        rmsExtractor = new RMSExtractor(context, rmsChannel);
        textureManager = new Live2DTextureManager(binding.getTextureRegistry());
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        shutdownNativeSession();

        if (channel != null) {
            channel.setMethodCallHandler(null);
        }
        if (rmsChannel != null) {
            rmsChannel.setMethodCallHandler(null);
        }
        if (rmsExtractor != null) {
            rmsExtractor.dispose();
        }
        if (textureManager != null) {
            textureManager.disposeTexture();
        }

        rmsExtractor = null;
        textureManager = null;
        channel = null;
        rmsChannel = null;
        nativeLibraryLoaded = false;
        if (instance == this) {
            instance = null;
        }
    }

    private void shutdownNativeSession() {
        if (!nativeLibraryLoaded || textureManager == null || textureManager.textureIsNull()) {
            return;
        }

        final CountDownLatch shutdownComplete = new CountDownLatch(1);
        if (!textureManager.queueEvent(() -> {
            try {
                FlutterBridgeJava.nativeOnStop();
                FlutterBridgeJava.nativeOnDestroy();
            } finally {
                shutdownComplete.countDown();
            }
        })) {
            return;
        }

        try {
            if (!shutdownComplete.await(5, TimeUnit.SECONDS)) {
                Live2DJavaLogger.severe("Timed out shutting down the native Live2D session");
            }
        } catch (InterruptedException error) {
            Thread.currentThread().interrupt();
        }
    }

    public void invokeFlutterMethod(String method, Object arguments) {
        if (Looper.myLooper() != Looper.getMainLooper()) {
            mainHandler.post(() -> invokeFlutterMethod(method, arguments));
            return;
        }

        if (channel != null) {
            channel.invokeMethod(method, arguments);
        }
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        try {
            switch (call.method) {
                case "createSurfaceTexture":
                    requireTextureManager().createSurfaceTexture();
                    result.success(null);
                    return;
                case "nativeSetSurfaceSize":
                    final int width = requirePositiveInt(call, "width");
                    final int height = requirePositiveInt(call, "height");
                    if (!requireTextureManager().onSurfaceChanged(width, height)) {
                        result.error("surface_unavailable", "Unable to resize Live2D surface", null);
                    } else {
                        result.success(null);
                    }
                    return;
                case "nativeOnInit":
                    final String nativeTempDir = requireString(call, "nativeTempDir");
                    final double scale = requireFiniteDouble(call, "scale");
                    final double offsetX = requireFiniteDouble(call, "offsetX");
                    final double offsetY = requireFiniteDouble(call, "offsetY");
                    final int enableHeadTap = requireBoolean(call, "enableHeadTap") ? 1 : 0;
                    final int enableBodyTap = requireBoolean(call, "enableBodyTap") ? 1 : 0;
                    final int enableDebugLog = requireBoolean(call, "enableDebugLog") ? 1 : 0;
                    final int enableDebugTouchLog = requireBoolean(call, "enableDebugTouchLog") ? 1 : 0;
                    queueNative(call.method, result, () -> FlutterBridgeJava.nativeOnInit(
                            nativeTempDir,
                            scale,
                            offsetX,
                            offsetY,
                            enableHeadTap,
                            enableBodyTap,
                            enableDebugLog,
                            enableDebugTouchLog
                    ), false);
                    return;
                case "nativeSetScale":
                    final double newScale = requireFiniteDouble(call, "scale");
                    if (newScale <= 0.0) {
                        throw new IllegalArgumentException("scale must be greater than zero");
                    }
                    queueNative(call.method, result, () -> FlutterBridgeJava.nativeSetScale(newScale), false);
                    return;
                case "nativeSetOffset":
                    final double newOffsetX = requireFiniteDouble(call, "offsetX");
                    final double newOffsetY = requireFiniteDouble(call, "offsetY");
                    queueNative(call.method, result, () -> FlutterBridgeJava.nativeSetOffset(newOffsetX, newOffsetY), false);
                    return;
                case "nativeOnStart":
                    queueNative(call.method, result, () -> {
                        FlutterBridgeJava.nativeOnStart();
                        requireTextureManager().setRenderingPaused(false);
                    }, false);
                    return;
                case "nativeOnPause":
                    queueNative(call.method, result, () -> {
                        FlutterBridgeJava.nativeOnPause();
                        requireTextureManager().setRenderingPaused(true);
                    }, false);
                    return;
                case "nativeOnStop":
                    queueNative(call.method, result, FlutterBridgeJava::nativeOnStop, false);
                    return;
                case "nativeOnDestroy":
                    queueNative(call.method, result, FlutterBridgeJava::nativeOnDestroy, true);
                    return;
                case "nativeSetModelList":
                    final String modelList = requireString(call, "modelList");
                    final int modelToDisplay = requireNonNegativeInt(call, "modelToDisplay");
                    if (modelList.isEmpty()) {
                        throw new IllegalArgumentException("modelList must not be empty");
                    }
                    queueNative(call.method, result,
                            () -> FlutterBridgeJava.nativeSetModelList(modelList, modelToDisplay),
                            false);
                    return;
                case "nativeSetModelIndex":
                    final int modelIndex = requireNonNegativeInt(call, "modelIndex");
                    queueNative(call.method, result,
                            () -> FlutterBridgeJava.nativeSetModelIndex(modelIndex),
                            false);
                    return;
                case "nativeStartMotion":
                    final String motionGroup = requireString(call, "motionGroup");
                    final int motionIndex = requireNonNegativeInt(call, "motionIndex");
                    final int priority = requireNonNegativeInt(call, "priority");
                    queueNative(call.method, result,
                            () -> FlutterBridgeJava.nativeStartMotion(motionGroup, motionIndex, priority),
                            false);
                    return;
                case "nativeStartRandomMotion":
                    final String randomMotionGroup = requireString(call, "motionGroup");
                    final int randomPriority = requireNonNegativeInt(call, "priority");
                    queueNative(call.method, result,
                            () -> FlutterBridgeJava.nativeStartRandomMotion(randomMotionGroup, randomPriority),
                            false);
                    return;
                case "nativeSetExpression":
                    final String expressionId = requireString(call, "expressionId");
                    queueNative(call.method, result,
                            () -> FlutterBridgeJava.nativeSetExpression(expressionId),
                            false);
                    return;
                case "nativeSetRandomExpression":
                    queueNative(call.method, result, FlutterBridgeJava::nativeSetRandomExpression, false);
                    return;
                case "nativeSetLipSyncVolume":
                    final double volume = requireFiniteDouble(call, "volume");
                    if (volume < 0.0 || volume > 1.0) {
                        throw new IllegalArgumentException("volume must be between 0 and 1");
                    }
                    queueNative(call.method, result,
                            () -> FlutterBridgeJava.nativeSetLipSyncVolume(volume),
                            false);
                    return;
                case "nativeSetLipSync":
                    final double open = requireFiniteDouble(call, "open");
                    final double form = requireFiniteDouble(call, "form");
                    if (open < 0.0 || open > 1.0) {
                        throw new IllegalArgumentException("open must be between 0 and 1");
                    }
                    if (form < -1.0 || form > 1.0) {
                        throw new IllegalArgumentException("form must be between -1 and 1");
                    }
                    queueNative(call.method, result,
                            () -> FlutterBridgeJava.nativeSetLipSync(open, form),
                            false);
                    return;
                case "nativeOnTouchesBegan":
                case "nativeOnTouchesMoved":
                case "nativeOnTouchesEnded":
                case "nativeOnTouch":
                    queueTouch(call, result);
                    return;
                default:
                    result.notImplemented();
            }
        } catch (IllegalArgumentException | IllegalStateException error) {
            result.error("invalid_argument", error.getMessage(), null);
        }
    }

    private void queueTouch(MethodCall call, MethodChannel.Result result) {
        final double pointX = requireFiniteDouble(call, "pointX");
        final double pointY = requireFiniteDouble(call, "pointY");
        switch (call.method) {
            case "nativeOnTouchesBegan":
                queueNative(call.method, result,
                        () -> FlutterBridgeJava.nativeOnTouchesBegan(pointX, pointY), false);
                break;
            case "nativeOnTouchesMoved":
                queueNative(call.method, result,
                        () -> FlutterBridgeJava.nativeOnTouchesMoved(pointX, pointY), false);
                break;
            case "nativeOnTouchesEnded":
                queueNative(call.method, result,
                        () -> FlutterBridgeJava.nativeOnTouchesEnded(pointX, pointY), false);
                break;
            default:
                queueNative(call.method, result,
                        () -> FlutterBridgeJava.nativeOnTouch(pointX, pointY), false);
                break;
        }
    }

    private void queueNative(
            String operationName,
            MethodChannel.Result result,
            Runnable operation,
            boolean disposeAfter
    ) {
        if (!nativeLibraryLoaded) {
            result.error("native_library_unavailable", "liblive2d.so is not loaded", null);
            return;
        }

        final Live2DTextureManager manager;
        try {
            manager = requireTextureManager();
        } catch (IllegalStateException error) {
            result.error("renderer_unavailable", error.getMessage(), null);
            return;
        }

        final Runnable rejectPendingOperation = () -> mainHandler.post(() -> result.error(
                "renderer_unavailable",
                operationName + " was cancelled because the render thread stopped",
                null
        ));
        final boolean queued = manager.queueEvent(() -> {
            try {
                operation.run();
                mainHandler.post(() -> {
                    if (disposeAfter) {
                        manager.disposeTexture();
                    }
                    result.success(null);
                });
            } catch (Throwable error) {
                Live2DJavaLogger.severe(operationName + " failed: " + error.getMessage());
                mainHandler.post(() -> result.error(
                        "native_operation_failed",
                        operationName + " failed",
                        error.toString()
                ));
            }
        }, rejectPendingOperation);

        if (!queued) {
            result.error("renderer_unavailable", "Live2D render thread is not available", null);
        }
    }

    private Live2DTextureManager requireTextureManager() {
        if (textureManager == null) {
            throw new IllegalStateException("Live2D texture manager is detached");
        }
        return textureManager;
    }

    private static String requireString(MethodCall call, String name) {
        final Object value = call.argument(name);
        if (!(value instanceof String) || ((String) value).isEmpty()) {
            throw new IllegalArgumentException(name + " must be a non-empty string");
        }
        return (String) value;
    }

    private static double requireFiniteDouble(MethodCall call, String name) {
        final Object value = call.argument(name);
        if (!(value instanceof Number)) {
            throw new IllegalArgumentException(name + " must be a number");
        }
        final double number = ((Number) value).doubleValue();
        if (!Double.isFinite(number)) {
            throw new IllegalArgumentException(name + " must be finite");
        }
        return number;
    }

    private static int requirePositiveInt(MethodCall call, String name) {
        final int value = requireNonNegativeInt(call, name);
        if (value == 0) {
            throw new IllegalArgumentException(name + " must be greater than zero");
        }
        return value;
    }

    private static int requireNonNegativeInt(MethodCall call, String name) {
        final Object value = call.argument(name);
        if (!(value instanceof Number)) {
            throw new IllegalArgumentException(name + " must be an integer");
        }
        final int number = ((Number) value).intValue();
        if (number < 0) {
            throw new IllegalArgumentException(name + " must not be negative");
        }
        return number;
    }

    private static boolean requireBoolean(MethodCall call, String name) {
        final Object value = call.argument(name);
        if (!(value instanceof Boolean)) {
            throw new IllegalArgumentException(name + " must be a boolean");
        }
        return (Boolean) value;
    }
}
