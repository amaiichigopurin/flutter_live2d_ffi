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

@interface FlutterLive2DDelegate : NSObject

@property(strong, nonatomic) UIWindow *window;
@property(strong, nonatomic) ViewController *viewController;
@property(nonatomic, readonly, getter=getTextureManager) LAppTextureManager *textureManager; // テクスチャマネージャー

// Flutter Plugin용으로 변경
// 더이상 UIApplicationDelegate이 아님으로 기존의 메소드를 콜백형태의 메소드로 변경
// 예) applicationDidEnterBackground -> onApplicationDidEnterBackground
// 예) applicationWillTerminate -> ApplicationWillTerminate

- (void)onApplicationDidEnterBackground;
- (void)onApplicationWillEnterForeground;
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
