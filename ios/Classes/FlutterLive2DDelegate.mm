#import "FlutterLive2DDelegate.h"
#import <GLKit/GLKit.h>
#import <OpenGLES/ES2/gl.h>
#import "ViewController.h"
#import "LAppAllocator.h"
#import "LAppDefine.h"
#import "LAppLive2DManager.h"
#import "LAppPal.h"
#import "LAppTextureManager.h"

@interface FlutterLive2DDelegate () {
    LAppAllocator _cubismAllocator;
    Csm::CubismFramework::Option _cubismOption;
}
@property(nonatomic, readwrite) LAppTextureManager *textureManager;
@property(nonatomic, copy) NSString *nativeTempDir;
@property(nonatomic) BOOL cubismInitialized;
@property(nonatomic) BOOL rendererStarted;
@property(nonatomic) BOOL isEnd;
@property(nonatomic) BOOL enableHeadTap;
@property(nonatomic) BOOL enableBodyTap;
@end

@implementation FlutterLive2DDelegate

static __weak FlutterLive2DDelegate *s_sharedInstance = nil;

+ (instancetype)sharedInstance { return s_sharedInstance; }

- (instancetype)init {
    self = [super init];
    if (self) {
        s_sharedInstance = self;
        [self ensureRenderer];
    }
    return self;
}

- (void)ensureRenderer {
    if (!_cubismInitialized) [self initializeCubism];
    if (!_textureManager) _textureManager = [[LAppTextureManager alloc] init];
    if (!_viewController) {
        _viewController = [[ViewController alloc] initWithNibName:nil bundle:nil];
        (void)_viewController.view;
        _viewController.view.backgroundColor = UIColor.clearColor;
    }
    _isEnd = NO;
}

- (UIView *)rendererView {
    [self ensureRenderer];
    return self.viewController.view;
}

- (void)attachToContainer:(UIView *)container {
    UIView *renderer = self.rendererView;
    [renderer removeFromSuperview];
    renderer.frame = container.bounds;
    renderer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [container addSubview:renderer];
}

- (void)initializeWithNativeTempDir:(NSString *)nativeTempDir
                              scale:(float)scale
                            offsetX:(float)offsetX
                            offsetY:(float)offsetY
                      enableHeadTap:(BOOL)enableHeadTap
                      enableBodyTap:(BOOL)enableBodyTap {
    [self ensureRenderer];
    _nativeTempDir = [nativeTempDir copy];
    _enableHeadTap = enableHeadTap;
    _enableBodyTap = enableBodyTap;
    LAppLive2DManager *manager = [LAppLive2DManager getInstance];
    [manager setScale:scale];
    [manager setOffsetX:offsetX y:offsetY];
    if (_eventHandler) _eventHandler(@"onInitCompleted", nil);
}

- (BOOL)setModelList:(NSString *)modelList
      modelToDisplay:(NSInteger)modelToDisplay
                error:(NSError **)error {
    NSArray<NSString *> *rawNames = [modelList componentsSeparatedByString:@";"];
    NSMutableArray<NSString *> *names = [NSMutableArray arrayWithCapacity:rawNames.count];
    NSCharacterSet *whitespace = NSCharacterSet.whitespaceAndNewlineCharacterSet;
    for (NSString *rawName in rawNames) {
        NSString *name = [rawName stringByTrimmingCharactersInSet:whitespace];
        if (name.length > 0) [names addObject:name];
    }
    return [[LAppLive2DManager getInstance] configureModelNames:names
                                                nativeTempDir:_nativeTempDir
                                                 initialIndex:modelToDisplay
                                                        error:error];
}

- (BOOL)setModelIndex:(NSInteger)modelIndex error:(NSError **)error {
    return [[LAppLive2DManager getInstance] setModelIndex:modelIndex error:error];
}

- (BOOL)startMotion:(NSString *)group index:(NSInteger)index priority:(NSInteger)priority {
    return [[LAppLive2DManager getInstance] startMotion:group index:index priority:priority];
}

- (BOOL)startRandomMotion:(NSString *)group priority:(NSInteger)priority {
    return [[LAppLive2DManager getInstance] startRandomMotion:group priority:priority];
}

- (BOOL)setExpression:(NSString *)expressionId {
    return [[LAppLive2DManager getInstance] setExpression:expressionId];
}

- (void)setRandomExpression { [[LAppLive2DManager getInstance] setRandomExpression]; }
- (void)setLipSyncVolume:(float)volume { [[LAppLive2DManager getInstance] setLipSyncVolume:volume]; }
- (void)setLipSyncOpen:(float)open form:(float)form {
    [[LAppLive2DManager getInstance] setLipSyncOpen:open form:form];
}
- (void)setScale:(float)scale { [[LAppLive2DManager getInstance] setScale:scale]; }
- (void)setOffsetX:(float)x y:(float)y { [[LAppLive2DManager getInstance] setOffsetX:x y:y]; }

- (void)setSurfaceWidth:(NSInteger)width height:(NSInteger)height {
    if (width <= 0 || height <= 0) return;
    [self.viewController.view setNeedsLayout];
}

- (void)touchBeganAtX:(float)x y:(float)y {
    CGPoint point = CGPointMake([self.viewController transformViewX:x],
                                [self.viewController transformViewY:y]);
    [[LAppLive2DManager getInstance] onDrag:point.x floatY:point.y];
}

- (void)touchMovedAtX:(float)x y:(float)y {
    CGPoint point = CGPointMake([self.viewController transformViewX:x],
                                [self.viewController transformViewY:y]);
    [[LAppLive2DManager getInstance] onDrag:point.x floatY:point.y];
}

- (void)touchEndedAtX:(float)x y:(float)y {
    CGPoint point = CGPointMake([self.viewController transformScreenX:x],
                                [self.viewController transformScreenY:y]);
    [[LAppLive2DManager getInstance] onDrag:0.0f floatY:0.0f];
    NSInteger hitArea = [[LAppLive2DManager getInstance] onTap:point.x floatY:point.y];
    if (_eventHandler) _eventHandler(@"onTapModel", @{@"x" : @(x), @"y" : @(y)});
    if (hitArea == 1 && _enableHeadTap && _eventHandler) _eventHandler(@"onTapHead", nil);
    if (hitArea == 2 && _enableBodyTap && _eventHandler) _eventHandler(@"onTapBody", nil);
}

- (void)onApplicationDidEnterBackground {
    self.viewController.mOpenGLRun = false;
    if (_rendererStarted && _eventHandler) _eventHandler(@"onRenderPaused", nil);
}

- (void)onApplicationWillEnterForeground {
    [self ensureRenderer];
    self.viewController.mOpenGLRun = true;
    NSString *event = _rendererStarted ? @"onRenderResumed" : @"onRenderStarted";
    _rendererStarted = YES;
    if (_eventHandler) _eventHandler(event, nil);
}

- (void)onApplicationDidStop {
    self.viewController.mOpenGLRun = false;
    if (_eventHandler) _eventHandler(@"onRenderStopped", nil);
}

- (void)onApplicationWillTerminate { [self onFinishApplication]; }

- (void)initializeCubism {
    if (_cubismInitialized) return;
    _cubismOption.LogFunction = LAppPal::PrintMessageLn;
    _cubismOption.LoggingLevel = LAppDefine::CubismLoggingLevel;
    if (!Csm::CubismFramework::StartUp(&_cubismAllocator, &_cubismOption)) return;
    Csm::CubismFramework::Initialize();
    LAppPal::UpdateTime();
    _cubismInitialized = YES;
}

- (bool)getIsEnd { return _isEnd; }

- (void)onFinishApplication {
    if (_isEnd) return;
    GLKView *view = (GLKView *)self.viewController.view;
    if (view.context) [EAGLContext setCurrentContext:view.context];
    self.viewController.mOpenGLRun = false;
    [LAppLive2DManager releaseInstance];
    [_textureManager releaseTextures];
    _textureManager = nil;
    [self.viewController releaseView];
    [self.viewController.view removeFromSuperview];
    self.viewController = nil;
    if (_cubismInitialized) {
        Csm::CubismFramework::Dispose();
        Csm::CubismFramework::CleanUp();
        _cubismInitialized = NO;
    }
    _rendererStarted = NO;
    _isEnd = YES;
    if (_eventHandler) _eventHandler(@"onRenderDestroyed", nil);
}

@end
