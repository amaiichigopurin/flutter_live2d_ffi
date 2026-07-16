package com.glitch9.flutter_live2d_ffi;

import android.content.Context;
import android.os.Handler;
import android.os.Looper;

import androidx.annotation.NonNull;

import com.glitch9.flutter_live2d_ffi.RMS.RMSExtractor;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.view.TextureRegistry;

/**
 * FlutterLive2DFFIPlugin
 */
public class FlutterLive2DFFIPlugin implements FlutterPlugin, MethodChannel.MethodCallHandler {
    private static final String CHANNEL = "flutter_live2d_ffi";
    private static final String RMS_CHANNEL = "flutter_live2d_rms";
    private static final String LIB_NAME = "live2d"; // C++ library (liblive2d.so)
    private static FlutterLive2DFFIPlugin instance;

    public static FlutterLive2DFFIPlugin getInstance() {
        return instance;
    }

    private MethodChannel channel;
    private MethodChannel rmsChannel;
    private RMSExtractor rmsExtractor;
    private Live2DTextureManager textureManager;

    public Live2DTextureManager getTextureManager() {
        return textureManager;
    }


    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        instance = this;  // 인스턴스를 전역(static) 변수에 저장

        Live2DJavaLogger.info("onAttachedToEngine");
        try {
            System.loadLibrary(LIB_NAME);
            Live2DJavaLogger.info("live2d.so loaded successfully");
        } catch (UnsatisfiedLinkError e) {
            Live2DJavaLogger.severe("live2d.so not found: " + e.getMessage());
        }

        Context context = binding.getApplicationContext();

        //        Vulkan 지원 여부 확인
        //        boolean isVulkanSupported = false;
        //        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.N) {
        //            PackageManager packageManager = context.getPackageManager();
        //            isVulkanSupported = packageManager.hasSystemFeature(PackageManager.FEATURE_VULKAN_HARDWARE_LEVEL);
        //        }

        channel = new MethodChannel(binding.getBinaryMessenger(), CHANNEL);
        channel.setMethodCallHandler(this);

        rmsChannel = new MethodChannel(binding.getBinaryMessenger(), RMS_CHANNEL);
        rmsExtractor = new RMSExtractor(context, rmsChannel);

        TextureRegistry textureRegistry = binding.getTextureRegistry(); // 계속 SurfaceTexture를 재생성해줘야하니 TextureRegistry를 저장
        textureManager = new Live2DTextureManager(textureRegistry);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
        rmsChannel.setMethodCallHandler(null);
    }

    public void invokeFlutterMethod(String method, Object arguments) {
        // 현재 스레드가 메인 스레드가 아니라면 메인 스레드로 전환
        if (Looper.myLooper() != Looper.getMainLooper()) {
            new Handler(Looper.getMainLooper()).post(new Runnable() {
                @Override
                public void run() {
                    invokeFlutterMethod(method, arguments);
                }
            });
            return;
        }

        Live2DJavaLogger.info("MethodChannel(Java->Flutter): " + method);

        // 이제 반드시 UI 스레드에서 실행됨
        if (channel != null) {
            channel.invokeMethod(method, arguments);
        }
    }


    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "createSurfaceTexture":
                textureManager.createSurfaceTexture();
                result.success(null);
                break;

            case "nativeSetSurfaceSize": // Flutter에서 Surface 변경 요청
                if (textureManager.textureIsNull()) {
                    result.error("GLSurfaceTexture is null", null, null);
                    return;
                }

                int width = call.argument("width");
                int height = call.argument("height");

                textureManager.onSurfaceChanged(width, height);
                result.success(null);
                break;
            default:
                result.notImplemented();
        }
    }
}
