/**
 * Copyright(c) Live2D Inc. All rights reserved.
 *
 * Use of this source code is governed by the Live2D Open Software license
 * that can be found at https://www.live2d.com/eula/live2d-open-software-license-agreement_en.html.
 */

#import <UIKit/UIKit.h>

@class ViewController;
@class LAppView;
@class LAppTextureManager;

typedef void (^FlutterLive2DEventHandler)(NSString *method, id _Nullable arguments);

@interface FlutterLive2DDelegate : NSObject

@property(strong, nonatomic) ViewController *viewController;
@property(nonatomic, readonly, getter=getTextureManager) LAppTextureManager *textureManager; // テクスチャマネージャー
@property(nonatomic, copy, nullable) FlutterLive2DEventHandler eventHandler;

+ (nullable instancetype)sharedInstance;

- (UIView *)rendererView;
- (void)attachToContainer:(UIView *)container;
- (void)initializeWithNativeTempDir:(NSString *)nativeTempDir
                              scale:(float)scale
                            offsetX:(float)offsetX
                            offsetY:(float)offsetY
                      enableHeadTap:(BOOL)enableHeadTap
                      enableBodyTap:(BOOL)enableBodyTap;
- (BOOL)setModelList:(NSString *)modelList
      modelToDisplay:(NSInteger)modelToDisplay
                error:(NSError * _Nullable * _Nullable)error;
- (BOOL)setModelIndex:(NSInteger)modelIndex error:(NSError * _Nullable * _Nullable)error;
- (BOOL)startMotion:(NSString *)group index:(NSInteger)index priority:(NSInteger)priority;
- (BOOL)startRandomMotion:(NSString *)group priority:(NSInteger)priority;
- (BOOL)setExpression:(NSString *)expressionId;
- (void)setRandomExpression;
- (void)setLipSyncVolume:(float)volume;
- (void)setLipSyncOpen:(float)open form:(float)form;
- (void)setScale:(float)scale;
- (void)setOffsetX:(float)x y:(float)y;
- (void)setSurfaceWidth:(NSInteger)width height:(NSInteger)height;
- (void)touchBeganAtX:(float)x y:(float)y;
- (void)touchMovedAtX:(float)x y:(float)y;
- (void)touchEndedAtX:(float)x y:(float)y;

// Flutter Plugin용으로 변경
// 더이상 UIApplicationDelegate이 아님으로 기존의 메소드를 콜백형태의 메소드로 변경
// 예) applicationDidEnterBackground -> onApplicationDidEnterBackground
// 예) applicationWillTerminate -> ApplicationWillTerminate

- (void)onApplicationDidEnterBackground;
- (void)onApplicationWillEnterForeground;
- (void)onApplicationDidStop;
- (void)onApplicationWillTerminate;
- (void)onFinishApplication;

/**
 * @brief   Cubism SDK の初期化
 */
- (void)initializeCubism;

/**
 * @brief   アプリケーションを終了するかどうか。
 */
- (bool)getIsEnd;

// /**
//  * @brief   アプリケーションを終了する。
//  */
// - (void)finishApplication;

@end
