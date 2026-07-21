#import <Flutter/Flutter.h>
#import <UIKit/UIKit.h>
#import <GLKit/GLKit.h>

@class FlutterLive2DDelegate;

@interface Live2DPlatformView : NSObject <FlutterPlatformView>
- (instancetype)initWithFrame:(CGRect)frame viewIdentifier:(int64_t)viewId arguments:(id _Nullable)args delegate:(FlutterLive2DDelegate *)delegate;
@end
