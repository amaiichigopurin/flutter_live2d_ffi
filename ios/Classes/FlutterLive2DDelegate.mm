/**
 * Copyright(c) Live2D Inc. All rights reserved.
 *
 * Use of this source code is governed by the Live2D Open Software license
 * that can be found at https://www.live2d.com/eula/live2d-open-software-license-agreement_en.html.
 */

#import "AppDelegate.h"
#import "ViewController.h"
#import "LAppAllocator.h"
#import <iostream>
#import <OpenGLES/ES2/gl.h>
#import <OpenGLES/ES2/glext.h>
#import "LAppPal.h"
#import "LAppDefine.h"
#import "LAppLive2DManager.h"
#import "LAppTextureManager.h"


@interface FlutterLive2DDelegate ()

@property (nonatomic) LAppAllocator cubismAllocator; // Cubism SDK Allocator
@property (nonatomic) Csm::CubismFramework::Option cubismOption; // Cubism SDK Option
@property (nonatomic) bool captured; // クリックしているか
@property (nonatomic) float mouseX; // マウスX座標
@property (nonatomic) float mouseY; // マウスY座標
@property (nonatomic) bool isEnd; // APPを終了しているか
@property (nonatomic, readwrite) LAppTextureManager *textureManager; // テクスチャマネージャー
@property (nonatomic) Csm::csmInt32 sceneIndex;  //アプリケーションをバッググラウンド実行するときに一時的にシーンインデックス値を保存する

@end

@implementation FlutterLive2DDelegate

- (instancetype)init {
    self = [super init];
    if (self) { 
        [self initializeLive2D];
    }
    return self;
}

- (void)initializeLive2D {
    _textureManager = [[LAppTextureManager alloc]init];

    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    self.viewController = [[ViewController alloc] initWithNibName:nil bundle:nil];
    self.window.rootViewController = self.viewController;
    [self.window makeKeyAndVisible];

    [self initializeCubism];

    [self.viewController initializeSprite]; 
}

- (void)onApplicationDidEnterBackground
{
    self.viewController.mOpenGLRun = false;

    _textureManager = nil;

    _sceneIndex = [[LAppLive2DManager getInstance] sceneIndex];
}


- (void)onApplicationWillEnterForeground
{
    self.viewController.mOpenGLRun = true;

    _textureManager = [[LAppTextureManager alloc]init];

    [[LAppLive2DManager getInstance] changeScene:_sceneIndex];
}

- (void)onApplicationWillTerminate{
    self.viewController = nil;
}

- (void)initializeCubism
{
    _cubismOption.LogFunction = LAppPal::PrintMessageLn;
    _cubismOption.LoggingLevel = LAppDefine::CubismLoggingLevel;

    Csm::CubismFramework::StartUp(&_cubismAllocator,&_cubismOption);

    Csm::CubismFramework::Initialize();

    // 한번 불러야지 여러가지 로드 됨
    [LAppLive2DManager getInstance];

    Csm::CubismMatrix44 projection;

    LAppPal::UpdateTime();
}

- (bool)getIsEnd
{
    return _isEnd;
}

- (void)onFinishApplication
{
    [self.viewController releaseView];

    _textureManager = nil;

    [LAppLive2DManager releaseInstance];

    Csm::CubismFramework::Dispose();

    self.window = nil;

    self.viewController = nil;

    _isEnd = true;

    //exit(0);
}

@end
