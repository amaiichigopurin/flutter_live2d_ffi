#ifndef LAppLive2DManager_h
#define LAppLive2DManager_h

#import <Foundation/Foundation.h>
#import <CubismFramework.hpp>
#import <Math/CubismMatrix44.hpp>
#import <Type/csmVector.hpp>
#import "LAppModel.h"

@interface LAppLive2DManager : NSObject {
@private
    Csm::CubismMatrix44 *_viewMatrix;
    Csm::csmVector<LAppModel *> _models;
    Csm::csmInt32 _sceneIndex;
}

@property(nonatomic, readonly) Csm::csmInt32 sceneIndex;

+ (LAppLive2DManager *)getInstance;
+ (void)releaseInstance;

- (LAppModel *)getModel:(Csm::csmUint32)index;
- (void)releaseAllModel;
- (BOOL)configureModelNames:(NSArray<NSString *> *)modelNames
             nativeTempDir:(NSString *)nativeTempDir
              initialIndex:(NSInteger)initialIndex
                     error:(NSError * _Nullable * _Nullable)error;
- (BOOL)setModelIndex:(NSInteger)index error:(NSError * _Nullable * _Nullable)error;
- (BOOL)startMotion:(NSString *)group index:(NSInteger)index priority:(NSInteger)priority;
- (BOOL)startRandomMotion:(NSString *)group priority:(NSInteger)priority;
- (BOOL)setExpression:(NSString *)expressionId;
- (void)setRandomExpression;
- (void)setLipSyncVolume:(float)volume;
- (void)setLipSyncOpen:(float)open form:(float)form;
- (void)setScale:(float)scale;
- (void)setOffsetX:(float)x y:(float)y;
- (void)onDrag:(Csm::csmFloat32)x floatY:(Csm::csmFloat32)y;
- (NSInteger)onTap:(Csm::csmFloat32)x floatY:(Csm::csmFloat32)y;
- (void)onUpdate;
- (Csm::csmUint32)GetModelNum;
- (void)SetViewMatrix:(Csm::CubismMatrix44 *)matrix;

@end

#endif
