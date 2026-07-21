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
import java.nio.ByteOrder;
import java.util.HashMap;
import java.util.Map;

import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/** Decodes audio and emits normalized RMS samples for one request at a time. */
public final class RMSExtractor implements MethodChannel.MethodCallHandler {
    private static final String ERROR_TAG = "flutter_live2d_lip_sync";
    private static final int POINTS_PER_SECOND = 10;

    private final MethodChannel methodChannel;
    private final Context context;
    private final Handler mainHandler = new Handler(Looper.getMainLooper());

    private MediaCodec decoder;
    private MediaExtractor extractor;
    private boolean started;
    private boolean inputEof;
    private long activeJobId = -1L;
    private long durationMillis;
    private int expectedPoints;
    private int sampleRate;
    private int channels = 1;
    private int pcmEncoding = AudioFormat.ENCODING_PCM_16BIT;
    private long samplesPerPoint = 1L;
    private long sampleCount;
    private double sampleSum;

    public RMSExtractor(Context context, MethodChannel methodChannel) {
        this.context = context;
        this.methodChannel = methodChannel;
        methodChannel.setMethodCallHandler(this);
    }

    @Override
    public synchronized void onMethodCall(
            @NonNull MethodCall call,
            @NonNull MethodChannel.Result result
    ) {
        switch (call.method) {
            case "onStartExtractRMS":
                startFromCall(call, result);
                break;
            case "onCancelExtractRMS":
                final Number requestedJobId = call.argument("jobId");
                if (requestedJobId != null && requestedJobId.longValue() == activeJobId) {
                    stop(false, null);
                }
                result.success(null);
                break;
            default:
                result.notImplemented();
                break;
        }
    }

    private void startFromCall(MethodCall call, MethodChannel.Result result) {
        if (started) {
            result.error(ERROR_TAG, "An RMS extraction job is already running", null);
            return;
        }

        final String path = call.argument("audioFilePath");
        final Number jobId = call.argument("jobId");
        if (path == null || path.isEmpty() || jobId == null) {
            result.error(ERROR_TAG, "audioFilePath and jobId are required", null);
            return;
        }

        try {
            startDecode(path, jobId.longValue());
            final Map<String, Object> response = new HashMap<>();
            response.put("jobId", activeJobId);
            response.put("accepted", true);
            result.success(response);
        } catch (Exception error) {
            Live2DJavaLogger.severe("Unable to start RMS extraction: " + error.getMessage());
            cleanupCodec();
            resetState();
            result.error(ERROR_TAG, error.getMessage(), error.toString());
        }
    }

    private void startDecode(String path, long jobId) throws IOException {
        resetAccumulator();
        activeJobId = jobId;
        started = true;

        final MediaFormat inputFormat = findAudioFormat(path);
        final String mime = inputFormat.getString(MediaFormat.KEY_MIME);
        if (mime == null) {
            throw new IllegalArgumentException("Audio MIME type is missing");
        }

        decoder = MediaCodec.createDecoderByType(mime);
        decoder.configure(inputFormat, null, null, 0);
        decoder.setCallback(new MediaCodec.Callback() {
            @Override
            public void onInputBufferAvailable(@NonNull MediaCodec codec, int index) {
                if (!started || inputEof || extractor == null) {
                    return;
                }

                final ByteBuffer buffer = codec.getInputBuffer(index);
                if (buffer == null) {
                    return;
                }
                final int size = extractor.readSampleData(buffer, 0);
                if (size > 0) {
                    codec.queueInputBuffer(index, 0, size, extractor.getSampleTime(), 0);
                    extractor.advance();
                } else {
                    codec.queueInputBuffer(index, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM);
                    inputEof = true;
                }
            }

            @Override
            public void onOutputFormatChanged(@NonNull MediaCodec codec, @NonNull MediaFormat format) {
                sampleRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE);
                channels = Math.max(1, format.getInteger(MediaFormat.KEY_CHANNEL_COUNT));
                pcmEncoding = AudioFormat.ENCODING_PCM_16BIT;
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N
                        && format.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
                    pcmEncoding = format.getInteger(MediaFormat.KEY_PCM_ENCODING);
                }

                final long totalFrames = Math.max(1L, sampleRate * durationMillis / 1000L);
                samplesPerPoint = Math.max(1L, totalFrames / Math.max(1, expectedPoints));
            }

            @Override
            public void onError(
                    @NonNull MediaCodec codec,
                    @NonNull MediaCodec.CodecException error
            ) {
                stop(false, error);
            }

            @Override
            public void onOutputBufferAvailable(
                    @NonNull MediaCodec codec,
                    int index,
                    @NonNull MediaCodec.BufferInfo info
            ) {
                try {
                    if (started && info.size > 0) {
                        final ByteBuffer buffer = codec.getOutputBuffer(index);
                        if (buffer != null) {
                            buffer.position(info.offset);
                            buffer.limit(info.offset + info.size);
                            buffer.order(ByteOrder.LITTLE_ENDIAN);
                            consumePcm(buffer);
                        }
                    }
                } catch (RuntimeException error) {
                    stop(false, error);
                    return;
                } finally {
                    try {
                        codec.releaseOutputBuffer(index, false);
                    } catch (IllegalStateException ignored) {
                        // The codec may already have been released by the error path.
                    }
                }

                if ((info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                    stop(true, null);
                }
            }
        });
        decoder.start();
    }

    private MediaFormat findAudioFormat(String path) throws IOException {
        extractor = new MediaExtractor();
        extractor.setDataSource(context, Uri.parse(path), null);

        for (int index = 0; index < extractor.getTrackCount(); index++) {
            final MediaFormat format = extractor.getTrackFormat(index);
            final String mime = format.getString(MediaFormat.KEY_MIME);
            if (mime != null && mime.startsWith("audio/")) {
                durationMillis = format.containsKey(MediaFormat.KEY_DURATION)
                        ? Math.max(0L, format.getLong(MediaFormat.KEY_DURATION) / 1000L)
                        : 0L;
                expectedPoints = Math.max(1,
                        (int) Math.ceil(durationMillis / 1000.0 * POINTS_PER_SECOND));
                extractor.selectTrack(index);
                emit("onExtractMediaFormat", mapOf(
                        "durationMillis", durationMillis,
                        "expectedPoints", expectedPoints
                ));
                return format;
            }
        }
        throw new IllegalArgumentException("No audio track found");
    }

    private void consumePcm(ByteBuffer buffer) {
        switch (pcmEncoding) {
            case AudioFormat.ENCODING_PCM_8BIT:
                while (buffer.remaining() >= channels) {
                    double frame = 0.0;
                    for (int channel = 0; channel < channels; channel++) {
                        frame += ((buffer.get() & 0xFF) - 128) / 128.0;
                    }
                    addSample(frame / channels);
                }
                break;
            case AudioFormat.ENCODING_PCM_FLOAT:
                while (buffer.remaining() >= channels * 4) {
                    double frame = 0.0;
                    for (int channel = 0; channel < channels; channel++) {
                        frame += Math.max(-1.0, Math.min(1.0, buffer.getFloat()));
                    }
                    addSample(frame / channels);
                }
                break;
            case AudioFormat.ENCODING_PCM_16BIT:
            default:
                while (buffer.remaining() >= channels * 2) {
                    double frame = 0.0;
                    for (int channel = 0; channel < channels; channel++) {
                        frame += buffer.getShort() / 32768.0;
                    }
                    addSample(frame / channels);
                }
                break;
        }
    }

    private void addSample(double value) {
        sampleSum += value * value;
        sampleCount++;
        if (sampleCount >= samplesPerPoint) {
            emitAccumulatedSample();
        }
    }

    private void emitAccumulatedSample() {
        if (sampleCount == 0) {
            return;
        }
        final double rms = Math.max(0.0, Math.min(1.0, Math.sqrt(sampleSum / sampleCount)));
        emit("onExtractRMS", mapOf("rms", rms));
        sampleCount = 0L;
        sampleSum = 0.0;
    }

    private synchronized void stop(boolean completed, Throwable error) {
        if (!started) {
            return;
        }

        if (completed) {
            emitAccumulatedSample();
        }
        if (error != null) {
            emit("onExtractRMSError", mapOf("message", String.valueOf(error.getMessage())));
        }

        final long finishedJobId = activeJobId;
        cleanupCodec();
        resetState();
        emit("onExtractRMSComplete", mapOf(
                "jobId", finishedJobId,
                "cancelled", !completed && error == null,
                "success", completed && error == null
        ));
    }

    public synchronized void dispose() {
        if (started) {
            stop(false, null);
        } else {
            cleanupCodec();
        }
        methodChannel.setMethodCallHandler(null);
    }

    private void cleanupCodec() {
        if (decoder != null) {
            try {
                decoder.stop();
            } catch (IllegalStateException ignored) {
            }
            decoder.release();
            decoder = null;
        }
        if (extractor != null) {
            extractor.release();
            extractor = null;
        }
    }

    private void resetAccumulator() {
        inputEof = false;
        durationMillis = 0L;
        expectedPoints = 1;
        sampleRate = 0;
        channels = 1;
        pcmEncoding = AudioFormat.ENCODING_PCM_16BIT;
        samplesPerPoint = 1L;
        sampleCount = 0L;
        sampleSum = 0.0;
    }

    private void resetState() {
        started = false;
        activeJobId = -1L;
        resetAccumulator();
    }

    private void emit(String method, Map<String, Object> arguments) {
        if (!arguments.containsKey("jobId")) {
            arguments.put("jobId", activeJobId);
        }
        if (Looper.myLooper() == Looper.getMainLooper()) {
            methodChannel.invokeMethod(method, arguments);
        } else {
            mainHandler.post(() -> methodChannel.invokeMethod(method, arguments));
        }
    }

    private static Map<String, Object> mapOf(Object... values) {
        final Map<String, Object> map = new HashMap<>();
        for (int index = 0; index < values.length; index += 2) {
            map.put((String) values[index], values[index + 1]);
        }
        return map;
    }
}
