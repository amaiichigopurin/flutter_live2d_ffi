package com.glitch9.flutter_live2d_ffi.RMS;


import android.content.Context;
import android.media.AudioFormat;
import android.media.MediaCodec;
import android.media.MediaExtractor;
import android.media.MediaFormat;
import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;

import androidx.annotation.NonNull;

import com.glitch9.flutter_live2d_ffi.Live2DJavaLogger;

import java.io.IOException;
import java.nio.ByteBuffer;
import java.util.HashMap;
import java.util.concurrent.CountDownLatch;

import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;


public class RMSExtractor implements MethodChannel.MethodCallHandler {
    public static final String LOG_TAG = "flutter_live2d_ffi";
    private static final int POINTS_PER_SECOND = 10;

    // MethodChannel dedicated to the RMSExtractor class
    private final MethodChannel methodChannel;
    private final Context context;
    private final CountDownLatch finishCount = new CountDownLatch(1);


    private int expectedPoints;

    private MethodChannel.Result result;

    private MediaCodec decoder;
    private MediaExtractor extractor;
    private long durationMillis = 0L;
    private float currentProgress = 0F;
    private volatile boolean started = false;

    private boolean inputEof = false;
    private int sampleRate = 0;
    private int channels = 1;
    private int pcmEncodingBit = 16;
    private long totalSamples = 0L;
    private long perSamplePoints = 0L;
    private long sampleCount = 0L;
    private double sampleSum = 0.0;


    public RMSExtractor(Context context, MethodChannel methodChannel) {
        this.context = context;
        this.methodChannel = methodChannel;
        methodChannel.setMethodCallHandler(this);
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        this.result = result;

        // only one method exists
        if (call.method.equals("onStartExtractRMS")) {
            String path = call.argument("audioFilePath");
            startDecode(path);
        }
    }

    private void invokeFlutterMethod(String method, Object arguments) {
        if (Looper.myLooper() != Looper.getMainLooper()) {
            new Handler(Looper.getMainLooper()).post(new Runnable() {
                @Override
                public void run() {
                    invokeFlutterMethod(method, arguments);
                }
            });
            return;
        }

        //Live2DJavaLogger.info("MethodChannel(Java->Flutter): " + method);

        if (methodChannel != null) {
            methodChannel.invokeMethod(method, arguments);
        }
    }

    public void startDecode(String path) {
        if (started) {
            Live2DJavaLogger.severe("Failed to start decoding: already started");
            return;
        }

        started = true;

        try {
            MediaFormat format = getFormat(path);
            if (format == null) {
                throw new RuntimeException("No audio format found");
            }
            String mime = format.getString(MediaFormat.KEY_MIME);
            if (mime == null) {
                throw new RuntimeException("No MIME type found");
            }
            decoder = MediaCodec.createDecoderByType(mime);
            decoder.configure(format, null, null, 0);
            decoder.setCallback(new MediaCodec.Callback() {
                @Override
                public void onInputBufferAvailable(@NonNull MediaCodec codec, int index) {
                    if (inputEof) return;
                    if (extractor == null) return;
                    ByteBuffer buf = codec.getInputBuffer(index);
                    if (buf != null) {
                        int size = extractor.readSampleData(buf, 0);
                        if (size > 0) {
                            codec.queueInputBuffer(index, 0, size, extractor.getSampleTime(), 0);
                            extractor.advance();
                        } else {
                            codec.queueInputBuffer(
                                    index,
                                    0,
                                    0,
                                    0,
                                    MediaCodec.BUFFER_FLAG_END_OF_STREAM
                            );
                            inputEof = true;
                        }
                    }
                }

                @Override
                public void onOutputFormatChanged(@NonNull MediaCodec codec, @NonNull MediaFormat format) {
                    sampleRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE);
                    channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT);
                    pcmEncodingBit = 16;
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        if (format.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
                            int encoding = format.getInteger(MediaFormat.KEY_PCM_ENCODING);
                            switch (encoding) {
                                case AudioFormat.ENCODING_PCM_16BIT:
                                    pcmEncodingBit = 16;
                                    break;
                                case AudioFormat.ENCODING_PCM_8BIT:
                                    pcmEncodingBit = 8;
                                    break;
                                case AudioFormat.ENCODING_PCM_FLOAT:
                                    pcmEncodingBit = 32;
                                    break;
                                default:
                                    pcmEncodingBit = 16;
                            }
                        }
                    }
                    totalSamples = (sampleRate * durationMillis) / 1000;
                    //perSamplePoints = totalSamples / expectedPoints;
                    perSamplePoints = (expectedPoints > 0) ? totalSamples / expectedPoints : 1;
                    Live2DJavaLogger.info("Sample Rate: " + sampleRate);
                }

                @Override
                public void onError(@NonNull MediaCodec codec, @NonNull MediaCodec.CodecException e) {
                    result.error(
                            LOG_TAG,
                            e.getMessage(),
                            "An error is thrown while decoding the audio file"
                    );

                    invokeFlutterMethod("onExtractRMSComplete", null); // 여기도 필요
                    finishCount.countDown();
                }

                @Override
                public void onOutputBufferAvailable(@NonNull MediaCodec codec, int index, @NonNull MediaCodec.BufferInfo info) {
                    if (info.size > 0) {
                        ByteBuffer buf = codec.getOutputBuffer(index);
                        if (buf != null) {
                            int size = info.size;
                            buf.position(info.offset);
                            switch (pcmEncodingBit) {
                                case 8:
                                    handle8bit(size, buf);
                                    break;
                                case 16:
                                    handle16bit(size, buf);
                                    break;
                                case 32:
                                    handle32bit(size, buf);
                                    break;
                            }
                            codec.releaseOutputBuffer(index, false);
                        }
                    }

                    if (isEof(info)) {
                        stop();
                    }
                }
            });
            decoder.start();

        } catch (Exception e) {
            result.error(
                    LOG_TAG,
                    e.getMessage(),
                    "An error is thrown before decoding the audio file"
            );
        }
    }

    private MediaFormat getFormat(String path) {
        MediaExtractor mediaExtractor = new MediaExtractor();
        this.extractor = mediaExtractor;
        Uri uri = Uri.parse(path);

        try {
            mediaExtractor.setDataSource(context, uri, null);
        } catch (IOException e) {
            throw new RuntimeException(e);
        }

        int trackCount = mediaExtractor.getTrackCount();
        for (int i = 0; i < trackCount; i++) {
            MediaFormat format = mediaExtractor.getTrackFormat(i);
            String mime = format.getString(MediaFormat.KEY_MIME);
            if (mime != null && mime.contains("audio")) {
                durationMillis = format.getLong(MediaFormat.KEY_DURATION) / 1000;
                expectedPoints = (int) ((durationMillis / 1000.0) * POINTS_PER_SECOND);

                HashMap<String, Object> args = new HashMap<>();
                args.put("durationMillis", durationMillis);
                args.put("expectedPoints", expectedPoints);
                invokeFlutterMethod("onExtractMediaFormat", args);

                mediaExtractor.selectTrack(i);
                return format;
            }
        }
        return null;
    }

    // RMS 계산
    private void rms(float value) {
        if (sampleCount == perSamplePoints) {
            currentProgress++;
            float progress = currentProgress / expectedPoints;

            // Discard redundant values and release resources
            if (progress > 1.0F) {
                double rms = sqrt(sampleSum / perSamplePoints);
                invokeFlutterMethod("onExtractRMS", rms); // don't forget to send the last rms value
                stop();
                return;
            }

            double rms = sqrt(sampleSum / perSamplePoints);

            //extractorCallBack.onProgress(progress);
            sampleCount = 0;
            sampleSum = 0.0;

            HashMap<String, Object> args = new HashMap<>();
            args.put("rms", rms);
            invokeFlutterMethod(
                    "onExtractRMS",
                    args
            );
        }

        sampleCount++;
        sampleSum += Math.pow(value, 2.0);
    }

    private void handle8bit(int size, ByteBuffer buf) {
        for (int i = 0; i < size / (channels == 2 ? 2 : 1); i++) {
            float result = buf.get() / 128f;
            if (channels == 2) {
                buf.get();
            }
            rms(result);
        }
    }

    private void handle16bit(int size, ByteBuffer buf) {
        for (int i = 0; i < size / (channels == 2 ? 4 : 2); i++) {
            int first = buf.get();
            int second = buf.get() << 8;
            float value = (first | second) / 32767f;
            if (channels == 2) {
                buf.get();
                buf.get();
            }
            rms(value);
        }
    }

    private void handle32bit(int size, ByteBuffer buf) {
        for (int i = 0; i < size / (channels == 2 ? 8 : 4); i++) {
            long first = buf.get();
            long second = buf.get() << 8;
            long third = buf.get() << 16;
            long forth = buf.get() << 24;
            float value = (first | second | third | forth) / 2147483648f;
            if (channels == 2) {
                buf.get();
                buf.get();
                buf.get();
                buf.get();
            }
            rms(value);
        }
    }

    private void stop() {
        if (!started) return;
        started = false;
        decoder.stop();
        decoder.release();
        extractor.release();
        finishCount.countDown();
        invokeFlutterMethod("onExtractRMSComplete", null);
    }

    private boolean isEof(MediaCodec.BufferInfo info) {
        return (info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0;
    }

    private double sqrt(double value) {
        return Math.sqrt(value);
    }
}