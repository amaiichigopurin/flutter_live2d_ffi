#import "Live2DPlatformViewFactory.h"
#import "Live2DPlatformView.h"
#import "FlutterLive2DDelegate.h"

@implementation Live2DPlatformViewFactory {
    FlutterLive2DDelegate *_delegate;
}

- (instancetype)initWithDelegate:(FlutterLive2DDelegate *)delegate {
    self = [super init];
    if (self) {
        _delegate = delegate;
    }
    return self;
}

- (NSObject<FlutterMessageCodec>*)createArgsCodec {
    return [FlutterStandardMessageCodec sharedInstance];
}

- (nonnull id<FlutterPlatformView>)createWithFrame:(CGRect)frame
                                    viewIdentifier:(int64_t)viewId
                                         arguments:(nullable id)args {
    return [[Live2DPlatformView alloc] initWithFrame:frame viewIdentifier:viewId arguments:args delegate:_delegate];
}

@end
