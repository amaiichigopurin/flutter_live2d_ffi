#import "LAppLive2DManager.h"
#import <math.h>
#import <GLKit/GLKit.h>
#import "FlutterLive2DDelegate.h"
#import "ViewController.h"
#import "LAppDefine.h"
#import "LAppPal.h"

static NSString *const LAppManagerErrorDomain = @"flutter_live2d_ffi.ios";

namespace {
void BeganMotion(Csm::ACubismMotion *motion) {
    LAppPal::PrintLogLn("Motion began: %p", motion);
}

void FinishedMotion(Csm::ACubismMotion *motion) {
    LAppPal::PrintLogLn("Motion finished: %p", motion);
}
}

@interface LAppLive2DManager ()
@property(nonatomic, copy) NSArray<NSString *> *modelNames;
@property(nonatomic, copy) NSString *nativeTempDir;
@property(nonatomic) float modelScale;
@property(nonatomic) float offsetX;
@property(nonatomic) float offsetY;
@end

@implementation LAppLive2DManager

static LAppLive2DManager *s_instance = nil;

+ (LAppLive2DManager *)getInstance {
    @synchronized(self) {
        if (!s_instance) s_instance = [[LAppLive2DManager alloc] init];
    }
    return s_instance;
}

+ (void)releaseInstance {
    @synchronized(self) {
        [s_instance releaseAllModel];
        s_instance = nil;
    }
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _viewMatrix = new Csm::CubismMatrix44();
        _sceneIndex = -1;
        _modelScale = 1.0f;
        _modelNames = @[];
    }
    return self;
}

- (void)dealloc {
    [self releaseAllModel];
    delete _viewMatrix;
    _viewMatrix = nullptr;
}

- (NSError *)errorWithCode:(NSInteger)code description:(NSString *)description {
    return [NSError errorWithDomain:LAppManagerErrorDomain
                               code:code
                           userInfo:@{NSLocalizedDescriptionKey : description}];
}

- (BOOL)configureModelNames:(NSArray<NSString *> *)modelNames
             nativeTempDir:(NSString *)nativeTempDir
              initialIndex:(NSInteger)initialIndex
                     error:(NSError **)error {
    if (modelNames.count == 0 || nativeTempDir.length == 0) {
        if (error) *error = [self errorWithCode:1 description:@"Model list or native directory is empty."];
        return NO;
    }
    _modelNames = [modelNames copy];
    _nativeTempDir = [nativeTempDir copy];
    return [self setModelIndex:initialIndex error:error];
}

- (BOOL)setModelIndex:(NSInteger)index error:(NSError **)error {
    if (index < 0 || index >= (NSInteger)_modelNames.count) {
        if (error) *error = [self errorWithCode:2 description:@"Model index is out of range."];
        return NO;
    }

    NSString *modelName = _modelNames[index];
    NSString *directory = [[[_nativeTempDir stringByAppendingPathComponent:@"resources"]
                            stringByAppendingPathComponent:modelName]
                           stringByAppendingString:@"/"];
    NSString *jsonName = [modelName stringByAppendingString:@".model3.json"];
    NSString *jsonPath = [directory stringByAppendingPathComponent:jsonName];
    if (![NSFileManager.defaultManager fileExistsAtPath:jsonPath]) {
        if (error) {
            *error = [self errorWithCode:3
                             description:[NSString stringWithFormat:@"Model setting was not found: %@", jsonPath]];
        }
        return NO;
    }

    GLKView *view = (GLKView *)[FlutterLive2DDelegate sharedInstance].viewController.view;
    if (view.context) [EAGLContext setCurrentContext:view.context];

    LAppModel *candidate = new LAppModel();
    candidate->LoadAssets(directory.UTF8String, jsonName.UTF8String);
    if (!candidate->GetModel()) {
        delete candidate;
        if (error) *error = [self errorWithCode:4 description:@"Cubism failed to create the model."];
        return NO;
    }

    [self releaseAllModel];
    _models.PushBack(candidate);
    _sceneIndex = (Csm::csmInt32)index;
    return YES;
}

- (LAppModel *)getModel:(Csm::csmUint32)index {
    return index < _models.GetSize() ? _models[index] : nullptr;
}

- (void)releaseAllModel {
    for (Csm::csmUint32 i = 0; i < _models.GetSize(); ++i) delete _models[i];
    _models.Clear();
}

- (BOOL)startMotion:(NSString *)group index:(NSInteger)index priority:(NSInteger)priority {
    LAppModel *model = [self getModel:0];
    if (!model || group.length == 0 || index < 0) return NO;
    return model->StartMotion(group.UTF8String, (Csm::csmInt32)index,
                              (Csm::csmInt32)priority, FinishedMotion, BeganMotion)
        != Csm::InvalidMotionQueueEntryHandleValue;
}

- (BOOL)startRandomMotion:(NSString *)group priority:(NSInteger)priority {
    LAppModel *model = [self getModel:0];
    if (!model || group.length == 0) return NO;
    return model->StartRandomMotion(group.UTF8String, (Csm::csmInt32)priority,
                                    FinishedMotion, BeganMotion)
        != Csm::InvalidMotionQueueEntryHandleValue;
}

- (BOOL)setExpression:(NSString *)expressionId {
    LAppModel *model = [self getModel:0];
    if (!model || expressionId.length == 0) return NO;
    model->SetExpression(expressionId.UTF8String);
    return YES;
}

- (void)setRandomExpression {
    LAppModel *model = [self getModel:0];
    if (model) model->SetRandomExpression();
}

- (void)setLipSyncVolume:(float)volume {
    if (!isfinite(volume)) return;
    LAppDefine::LipSyncVolume = fmaxf(0.0f, fminf(volume, 1.0f));
    LAppDefine::LipSyncForm = 0.0f;
}

- (void)setLipSyncOpen:(float)open form:(float)form {
    if (!isfinite(open) || !isfinite(form)) return;
    LAppDefine::LipSyncVolume = fmaxf(0.0f, fminf(open, 1.0f));
    LAppDefine::LipSyncForm = fmaxf(-1.0f, fminf(form, 1.0f));
}

- (void)setScale:(float)scale { _modelScale = fmaxf(0.01f, scale); }
- (void)setOffsetX:(float)x y:(float)y { _offsetX = x; _offsetY = y; }

- (void)onDrag:(Csm::csmFloat32)x floatY:(Csm::csmFloat32)y {
    for (Csm::csmUint32 i = 0; i < _models.GetSize(); ++i) _models[i]->SetDragging(x, y);
}

- (NSInteger)onTap:(Csm::csmFloat32)x floatY:(Csm::csmFloat32)y {
    LAppModel *model = [self getModel:0];
    if (!model) return 0;
    if (model->HitTest(LAppDefine::HitAreaNameHead, x, y)) {
        model->SetRandomExpression();
        return 1;
    } else if (model->HitTest(LAppDefine::HitAreaNameBody, x, y)) {
        model->StartRandomMotion(LAppDefine::MotionGroupTapBody, LAppDefine::PriorityNormal,
                                 FinishedMotion, BeganMotion);
        return 2;
    }
    return 0;
}

- (void)onUpdate {
    ViewController *controller = [FlutterLive2DDelegate sharedInstance].viewController;
    if (!controller || _models.GetSize() == 0) return;
    CGSize size = controller.view.bounds.size;
    if (size.width <= 0.0 || size.height <= 0.0) return;

    for (Csm::csmUint32 i = 0; i < _models.GetSize(); ++i) {
        LAppModel *model = _models[i];
        if (!model || !model->GetModel()) continue;
        Csm::CubismMatrix44 projection;
        if (model->GetModel()->GetCanvasWidth() > 1.0f && size.width < size.height) {
            model->GetModelMatrix()->SetWidth(2.0f);
            projection.Scale(1.0f, (float)(size.width / size.height));
        } else {
            projection.Scale((float)(size.height / size.width), 1.0f);
        }
        projection.ScaleRelative(_modelScale, _modelScale);
        projection.TranslateRelative(_offsetX, _offsetY);
        if (_viewMatrix) projection.MultiplyByMatrix(_viewMatrix);
        [controller PreModelDraw:*model];
        model->Update();
        model->Draw(projection);
        [controller PostModelDraw:*model];
    }
}

- (Csm::csmUint32)GetModelNum { return _models.GetSize(); }

- (void)SetViewMatrix:(Csm::CubismMatrix44 *)matrix {
    if (!matrix || !_viewMatrix) return;
    for (int i = 0; i < 16; ++i) _viewMatrix->GetArray()[i] = matrix->GetArray()[i];
}

@end
