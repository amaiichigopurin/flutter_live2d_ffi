#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN

@interface Live2DNativeView : UIView
- (instancetype)initWithFrame:(CGRect)frame;
- (void)setModelList:(NSString *)modelList modelToDisplay:(int)modelToDisplay;
- (void)setModelIndex:(int)modelIndex;
- (void)startMotion:(NSString *)motionGroup no:(int)motionIndex priority:(int)priority;
- (void)startRandomMotion:(NSString *)motionGroup priority:(int)priority;
- (void)setExpression:(NSString *)expressionId;
- (void)setRandomExpression;
@end

NS_ASSUME_NONNULL_END