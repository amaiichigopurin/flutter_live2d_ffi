#import "FlutterLive2DFFIPlugin.h"
#import "FlutterLive2DDelegate.h"
#import "Live2DPlatformViewFactory.h"
#import <math.h>

static NSString *const kLive2DChannelName = @"flutter_live2d_ffi";
static NSString *const kLive2DViewType = @"live2d_view";

@interface FlutterLive2DFFIPlugin ()
@property(nonatomic, strong) FlutterMethodChannel *channel;
@property(nonatomic, strong) FlutterLive2DDelegate *delegate;
@end

@implementation FlutterLive2DFFIPlugin

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    FlutterLive2DFFIPlugin *instance = [[FlutterLive2DFFIPlugin alloc] init];
    instance.channel = [FlutterMethodChannel methodChannelWithName:kLive2DChannelName
                                                  binaryMessenger:registrar.messenger];
    instance.delegate = [[FlutterLive2DDelegate alloc] init];

    __weak FlutterLive2DFFIPlugin *weakInstance = instance;
    instance.delegate.eventHandler = ^(NSString *method, id arguments) {
        [weakInstance.channel invokeMethod:method arguments:arguments];
    };

    [registrar addMethodCallDelegate:instance channel:instance.channel];
    Live2DPlatformViewFactory *factory =
        [[Live2DPlatformViewFactory alloc] initWithDelegate:instance.delegate];
    [registrar registerViewFactory:factory withId:kLive2DViewType];
}

- (NSDictionary *)argumentsForCall:(FlutterMethodCall *)call result:(FlutterResult)result {
    if (call.arguments == nil) {
        return @{};
    }
    if (![call.arguments isKindOfClass:NSDictionary.class]) {
        result([FlutterError errorWithCode:@"invalid_arguments"
                                   message:@"Expected a map of arguments."
                                   details:nil]);
        return nil;
    }
    return call.arguments;
}

- (void)handleMethodCall:(FlutterMethodCall *)call result:(FlutterResult)result {
    NSDictionary *args = [self argumentsForCall:call result:result];
    if (!args) return;

    if ([call.method isEqualToString:@"getPlatformVersion"]) {
        result([@"iOS " stringByAppendingString:UIDevice.currentDevice.systemVersion]);
        return;
    }

    if ([call.method isEqualToString:@"createSurfaceTexture"]) {
        (void)self.delegate.rendererView;
        [self.channel invokeMethod:@"onSurfaceCreated" arguments:@{@"textureId" : @0}];
        result(@0);
        return;
    }

    if ([call.method isEqualToString:@"nativeOnInit"]) {
        NSString *nativeTempDir = args[@"nativeTempDir"];
        if (![nativeTempDir isKindOfClass:NSString.class] || nativeTempDir.length == 0) {
            result([FlutterError errorWithCode:@"invalid_native_temp_dir"
                                       message:@"nativeTempDir must be a non-empty path."
                                       details:nil]);
            return;
        }
        [self.delegate initializeWithNativeTempDir:nativeTempDir
                                             scale:[args[@"scale"] floatValue]
                                           offsetX:[args[@"offsetX"] floatValue]
                                           offsetY:[args[@"offsetY"] floatValue]
                                     enableHeadTap:[args[@"enableHeadTap"] boolValue]
                                     enableBodyTap:[args[@"enableBodyTap"] boolValue]];
        result(nil);
        return;
    }

    if ([call.method isEqualToString:@"nativeSetSurfaceSize"] ||
        [call.method isEqualToString:@"nativeOnSurfaceChanged"]) {
        [self.delegate setSurfaceWidth:[args[@"width"] integerValue]
                                height:[args[@"height"] integerValue]];
        result(nil);
        return;
    }

    if ([call.method isEqualToString:@"nativeOnStart"] ||
        [call.method isEqualToString:@"nativeOnResume"]) {
        [self.delegate onApplicationWillEnterForeground];
        result(nil);
        return;
    }
    if ([call.method isEqualToString:@"nativeOnPause"]) {
        [self.delegate onApplicationDidEnterBackground];
        result(nil);
        return;
    }
    if ([call.method isEqualToString:@"nativeOnStop"]) {
        [self.delegate onApplicationDidStop];
        result(nil);
        return;
    }
    if ([call.method isEqualToString:@"nativeOnDestroy"]) {
        [self.delegate onFinishApplication];
        [self.channel invokeMethod:@"onSurfaceDestroyed" arguments:nil];
        result(nil);
        return;
    }

    if ([call.method isEqualToString:@"nativeSetScale"]) {
        [self.delegate setScale:[args[@"scale"] floatValue]];
        result(nil);
        return;
    }
    if ([call.method isEqualToString:@"nativeSetOffset"]) {
        [self.delegate setOffsetX:[args[@"offsetX"] floatValue] y:[args[@"offsetY"] floatValue]];
        result(nil);
        return;
    }

    if ([call.method isEqualToString:@"nativeSetModelList"]) {
        NSString *modelList = args[@"modelList"];
        if (![modelList isKindOfClass:NSString.class] || modelList.length == 0) {
            result([FlutterError errorWithCode:@"invalid_model_list"
                                       message:@"modelList must not be empty."
                                       details:nil]);
            return;
        }
        [self.channel invokeMethod:@"onModelLoadStart" arguments:nil];
        NSError *error = nil;
        BOOL loaded = [self.delegate setModelList:modelList
                                  modelToDisplay:[args[@"modelToDisplay"] integerValue]
                                            error:&error];
        if (!loaded) {
            [self.channel invokeMethod:@"onModelLoadError"
                             arguments:@{@"message" : error.localizedDescription ?: @"Unknown model error"}];
            result([FlutterError errorWithCode:@"model_load_failed"
                                       message:error.localizedDescription
                                       details:nil]);
            return;
        }
        [self.channel invokeMethod:@"onModelLoadComplete" arguments:nil];
        result(nil);
        return;
    }

    if ([call.method isEqualToString:@"nativeSetModelIndex"]) {
        NSError *error = nil;
        BOOL loaded = [self.delegate setModelIndex:[args[@"modelIndex"] integerValue] error:&error];
        if (!loaded) {
            result([FlutterError errorWithCode:@"model_index_failed"
                                       message:error.localizedDescription
                                       details:nil]);
            return;
        }
        result(nil);
        return;
    }

    if ([call.method isEqualToString:@"nativeStartMotion"]) {
        BOOL started = [self.delegate startMotion:args[@"motionGroup"]
                                            index:[args[@"motionIndex"] integerValue]
                                         priority:[args[@"priority"] integerValue]];
        if (!started) {
            result([FlutterError errorWithCode:@"motion_start_failed"
                                       message:@"Motion group or index is invalid."
                                       details:nil]);
        } else {
            result(nil);
        }
        return;
    }
    if ([call.method isEqualToString:@"nativeStartRandomMotion"]) {
        BOOL started = [self.delegate startRandomMotion:args[@"motionGroup"]
                                               priority:[args[@"priority"] integerValue]];
        if (!started) {
            result([FlutterError errorWithCode:@"motion_start_failed"
                                       message:@"Motion group has no playable motions."
                                       details:nil]);
        } else {
            result(nil);
        }
        return;
    }
    if ([call.method isEqualToString:@"nativeSetExpression"]) {
        NSString *expressionId = args[@"expressionID"] ?: args[@"expressionId"];
        if (![self.delegate setExpression:expressionId]) {
            result([FlutterError errorWithCode:@"expression_failed"
                                       message:@"Expression id is empty or no model is loaded."
                                       details:nil]);
        } else {
            result(nil);
        }
        return;
    }
    if ([call.method isEqualToString:@"nativeSetRandomExpression"]) {
        [self.delegate setRandomExpression];
        result(nil);
        return;
    }
    if ([call.method isEqualToString:@"nativeSetLipSyncVolume"]) {
        [self.delegate setLipSyncVolume:[args[@"volume"] floatValue]];
        result(nil);
        return;
    }
    if ([call.method isEqualToString:@"nativeSetLipSync"]) {
        NSNumber *openNumber = args[@"open"];
        NSNumber *formNumber = args[@"form"];
        double open = [openNumber doubleValue];
        double form = [formNumber doubleValue];
        if (![openNumber isKindOfClass:[NSNumber class]] ||
            ![formNumber isKindOfClass:[NSNumber class]] ||
            !isfinite(open) || open < 0.0 || open > 1.0 ||
            !isfinite(form) || form < -1.0 || form > 1.0) {
            result([FlutterError errorWithCode:@"invalid_argument"
                                       message:@"Lip-sync open/form values are out of range."
                                       details:nil]);
            return;
        }
        [self.delegate setLipSyncOpen:(float)open form:(float)form];
        result(nil);
        return;
    }

    float x = [args[@"pointX"] floatValue];
    float y = [args[@"pointY"] floatValue];
    if ([call.method isEqualToString:@"nativeOnTouchesBegan"]) {
        [self.delegate touchBeganAtX:x y:y];
        result(nil);
        return;
    }
    if ([call.method isEqualToString:@"nativeOnTouchesMoved"]) {
        [self.delegate touchMovedAtX:x y:y];
        result(nil);
        return;
    }
    if ([call.method isEqualToString:@"nativeOnTouchesEnded"] ||
        [call.method isEqualToString:@"nativeOnTouch"]) {
        [self.delegate touchEndedAtX:x y:y];
        result(nil);
        return;
    }

    result(FlutterMethodNotImplemented);
}

@end
