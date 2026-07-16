#import "Live2DNativeView.h"
#import "LAppLive2DManager.h"
#import "LAppDefine.h"
#import "LModelConfig.h"
#import "LAppView.h"

@implementation Live2DNativeView

// init
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupLive2DView];
    }
    return self;
}

/// 초기화: Live2D Native SDK에서 필요한 오브젝트들을 불러옵니다.
- (void)setupLive2DView {
    LAppLive2DManager *manager = [LAppLive2DManager getInstance];
    if (manager == nil) return;
    
    LAppView *appView = manager->createView(self.bounds);
    NSLog(@"[Live2D] AppView created: %@", appView);
    if (appView) {
        [self addSubview:appView];  // ✅ OpenGL 렌더링 체크 필요
    } else {
        NSLog(@"[Live2D] Failed to create LAppView.");
    }
} 

- (void)drawRect:(CGRect)rect {
    // 매니저가 싱글톤으로 변경되었음으로 getInstance를 사용합니다.
    LAppLive2DManager *manager = [LAppLive2DManager getInstance];
    if (manager == nil) return;
    LAppView *appView = manager->createView(rect);
    [self addSubview:appView];
} 

- (void)setModelList:(NSString *)modelList modelToDisplay:(int)modelToDisplay {
    LAppLive2DManager *manager = [LAppLive2DManager getInstance];
    if (manager == nil) return;

    const char *modelListCStr = strdup([modelList UTF8String]); // 복사
    manager->setModelList(modelListCStr, modelToDisplay);
    free((void*)modelListCStr); // 해제
}

- (void)setModelIndex:(int)modelIndex {
    LAppLive2DManager *manager = [LAppLive2DManager getInstance];
    if (manager == nil) {
        NSLog(@"[Live2D] Manager is nil. Cannot set model index.");
        return;
    }
    manager->setModelIndex(modelIndex);
}


-(void)startMotion:(NSString *)motionGroup motionIndex:(int)motionIndex priority:(int)priority{
    LAppLive2DManager *manager = [LAppLive2DManager getInstance];
    if (manager == nil) return;
    manager->startMotion([motionGroup UTF8String], motionIndex, priority);
}

-(void)startRandomMotion:(NSString *)motionGroup priority:(int)priority{
    LAppLive2DManager *manager = [LAppLive2DManager getInstance];
    if (manager == nil) return;
    manager->startRandomMotion([motionGroup UTF8String], priority);
}

-(void)setExpression:(NSString *)expressionId{
    LAppLive2DManager *manager = [LAppLive2DManager getInstance];
    if (manager == nil) return;
    manager->setExpression([expressionId UTF8String]);   
}

-(void)setRandomExpression{
    LAppLive2DManager *manager = [LAppLive2DManager getInstance];
    if (manager == nil) return;
    manager->setRandomExpression();
} 

@end