#import "Live2DPlatformView.h"
#import "Live2DNativeView.h"
#import "FlutterLive2DDelegate.h"
 
@implementation Live2DPlatformView {
    Live2DNativeView *live2DView;
}

- (instancetype)initWithFrame:(CGRect)frame
               viewIdentifier:(int64_t)viewId
                    arguments:(id _Nullable)args
                     delegate:(FlutterLive2DDelegate *)delegate {
    self = [super init];
    if (self) {
        live2DView = [[Live2DNativeView alloc] initWithFrame:frame rendererView:[delegate rendererView]];
        [delegate attachToContainer:live2DView];
    }
    return self;
}

- (UIView*)view {
    return live2DView;
} 

@end
