#import "Live2DNativeView.h"
@implementation Live2DNativeView

- (instancetype)initWithFrame:(CGRect)frame rendererView:(UIView *)rendererView {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = UIColor.clearColor;
        self.clipsToBounds = YES;
        rendererView.frame = self.bounds;
        rendererView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self addSubview:rendererView];
    }
    return self;
}

@end
