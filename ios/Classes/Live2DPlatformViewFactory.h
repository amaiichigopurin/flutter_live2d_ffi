#import <Flutter/Flutter.h>

@class FlutterLive2DDelegate;

@interface Live2DPlatformViewFactory : NSObject <FlutterPlatformViewFactory>
- (instancetype)initWithDelegate:(FlutterLive2DDelegate *)delegate;
@end
