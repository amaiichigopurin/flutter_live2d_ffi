#import "Live2DPlatformView.h"
#import "Live2DNativeView.h"
 
@implementation Live2DPlatformView {
    Live2DNativeView *live2DView;
}

- (instancetype)initWithFrame:(CGRect)frame
               viewIdentifier:(int64_t)viewId
                    arguments:(id _Nullable)args
              binaryMessenger:(NSObject<FlutterBinaryMessenger>*)messenger {
    self = [super init];
    if (self) {
        live2DView = [[Live2DNativeView alloc] initWithFrame:frame];
        FlutterMethodChannel* channel = [FlutterMethodChannel methodChannelWithName:@"flutter_live2d_ffi"
                                                                    binaryMessenger:messenger];
        [channel setMethodCallHandler:^(FlutterMethodCall* call, FlutterResult result) {
           [self methodCallHandler:call result:result];
        }];
    }
    return self;
}

- (UIView*)view {
    return live2DView;
} 

// Flutter에서 iOS 네이티브 함수 호출
- (void)dealloc {
    nativeOnDestroy();
}

/// Flutter에서 네이티브 함수 호출 
- (void)methodCallHandler:(FlutterMethodCall* )call result:(FlutterResult)result{
    if ([@"getPlatformVersion" isEqualToString:call.method]) {
      result([@"iOS " stringByAppendingString:[[UIDevice currentDevice] systemVersion]]);
    }else if ([@"setModelList" isEqualToString:call.method]) {
        
        [live2DView setModelList:call.arguments[@"modelList"] modelToDisplay:[call.arguments[@"modelToDisplay"] intValue]];
    }else if ([@"setModelIndex" isEqualToString:call.method]) {
        
        [live2DView setModelIndex:[call.arguments[@"modelIndex"] intValue]];
    }else if ([@"startMotion" isEqualToString:call.method]){
         
        [live2DView startMotion:call.arguments[@"motionGroup"] no:[call.arguments[@"motionIndex"] intValue] priority:[call.arguments[@"priority"] intValue]];
    
    }else if ([@"startRandomMotion" isEqualToString:call.method]) {
        
      [live2DView startRandomMotion:call.arguments[@"motionGroup"] priority:[call.arguments[@"priority"] intValue]];
    }else if ([@"setExpression" isEqualToString:call.method]){
     
        [live2DView setExpression:call.arguments[@"expressionId"]];
    }else if ([@"setRandomExpression" isEqualToString:call.method]){
        
        [live2DView setRandomExpression];

    }else {
      result(FlutterMethodNotImplemented);
    }
}

// 네이티브 OpenGL 함수 연결
extern void nativeOnSurfaceCreated();
extern void nativeOnDestroy();

@end
