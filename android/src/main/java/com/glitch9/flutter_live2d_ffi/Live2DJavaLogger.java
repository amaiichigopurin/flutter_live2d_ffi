package com.glitch9.flutter_live2d_ffi;

import io.flutter.Log;

public class Live2DJavaLogger {
    private static final String TAG = "Live2D Java";


    public static void info(String message) {
        Log.i(TAG, "[" + TAG + "] " + message);
    }

    public static void warning(String message) {
        Log.w(TAG, "[" + TAG + "] " + message);
    }

    public static void severe(String message) {
        Log.e(TAG, "[" + TAG + "] " + message);
    }
}
