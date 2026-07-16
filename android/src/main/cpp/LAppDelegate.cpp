/**
 * Copyright(c) Live2D Inc. All rights reserved.
 *
 * Use of this source code is governed by the Live2D Open Software license
 * that can be found at https://www.live2d.com/eula/live2d-open-software-license-agreement_en.html.
 */

#include "LAppDelegate.hpp"
#include <iostream>
#include <GLES2/gl2.h>
#include "LAppView.hpp"
#include "LAppPal.hpp"
#include "LAppSettings.hpp"
#include "LAppLive2DManager.hpp"
#include "LAppTextureManager.hpp"
#include "LAppModel.hpp"
#include <Rendering/OpenGL/CubismShader_OpenGLES2.hpp>

// flutter plugin dependencies
#include "FlutterBridgeC.h"

#define CLASS_NAME "LAppDelegate"


using namespace Csm;
using namespace std;
using namespace LAppSettings;

namespace {
    LAppDelegate *s_instance = NULL;
}

LAppDelegate *LAppDelegate::GetInstance() {
    if (s_instance == NULL) {
        s_instance = new LAppDelegate();
    }

    return s_instance;
}

void LAppDelegate::ReleaseInstance() {
    if (s_instance != NULL) {
        delete s_instance;
    }

    s_instance = NULL;
}

void LAppDelegate::OnStart() {
    _isActive = true;
    callJavaMethodFromNative("onRenderStarted");
}

void LAppDelegate::OnPause() {
    callJavaMethodFromNative("onRenderPaused");
}

void LAppDelegate::OnStop() {
    _isStopping = true;

    if (_view) {
        delete _view;
        _view = NULL;
    }
    if (_textureManager) {
        delete _textureManager;
        _textureManager = NULL;
    }

    // リソースを解放
    LAppLive2DManager::ReleaseInstance();

    CubismFramework::Dispose();

    callJavaMethodFromNative("onRenderStopped");
}

void LAppDelegate::OnDestroy() {

    // 저장된 string들을 삭제
    if (NativeTempDir) {
        delete NativeTempDir;
        NativeTempDir = NULL;
    }
    if (ModelListStr) {
        delete ModelListStr;
        ModelListStr = NULL;
    }
    if (CurrentMotionGroup) {
        delete CurrentMotionGroup;
        CurrentMotionGroup = NULL;
    }
    if (CurrentExpressionID) {
        delete CurrentExpressionID;
        CurrentExpressionID = NULL;
    }

    ReleaseInstance();
    callJavaMethodFromNative("onRenderDestroyed");
}

void LAppDelegate::Run() {
    // 시간 갱신
    LAppPal::UpdateTime();

    // OpenGL 초기화
    glClearColor(0.0f, 0.0f, 0.0f, 0.0f); // 배경 투명
    glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
    glClearDepthf(1.0f);

    if (IsLoadingModel || IsLoadingAssets) {
        logInfo(CLASS_NAME, "Skipping frame while loading model");
        return;
    }

    // Live2D를 렌더링
    if (_view != NULL) {
        _view->Render();
    }
}

void LAppDelegate::OnSurfaceCreate() {
    logInfo(CLASS_NAME, "OnSurfaceCreate -------------------------");

    // テクスチャサンプリング設定
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);

    // 透過設定
    glEnable(GL_BLEND);
    glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);

    if (_textureManager == nullptr) {
        _textureManager = new LAppTextureManager();
    } else {
        // 無効になっているOpenGLリソースを破棄
        _textureManager->ReleaseInvalidTextures();
    }
    if (_view != NULL) {
        delete _view;
    }
    _view = new LAppView();
    LAppPal::UpdateTime();

    // Initialize cubism
    if (!CubismFramework::IsInitialized()) {
        CubismFramework::Initialize();
    }

    // 無効になっているOpenGLリソースを破棄
    Live2D::Cubism::Framework::Rendering::CubismShader_OpenGLES2::GetInstance()->ReleaseInvalidShaderProgram();

    LAppLive2DManager *live2DManager = LAppLive2DManager::GetInstance();
    for (Csm::csmUint32 i = 0; i < live2DManager->GetModelNum(); i++) {
        live2DManager->GetModel(i)->ReloadRenderer();
    }
}

void LAppDelegate::OnSurfaceChanged(int width, int height) {
    callJavaMethodFromNative("onRenderPaused");

    glViewport(0, 0, width, height);
    _width = width;
    _height = height;

    // AppViewの初期化
    _view->Initialize();
    // Spriteの初期化
    _view->InitializeSprite();

    callJavaMethodFromNative("onRenderResumed");
    _isStopping = false;
}

LAppDelegate::LAppDelegate() : _cubismOption(),
                               _captured(false),
                               _mouseX(0.0f),
                               _mouseY(0.0f),
                               _isActive(true),
                               _textureManager(NULL),
                               _view(NULL) {
    // Setup Cubism
    _cubismOption.LogFunction = LAppPal::PrintMessageLn;
    _cubismOption.LoggingLevel = LAppSettings::CubismLoggingLevel;
    CubismFramework::CleanUp();
    CubismFramework::StartUp(&_cubismAllocator, &_cubismOption);
}

LAppDelegate::~LAppDelegate() {
}

void LAppDelegate::OnTouchBegan(double x, double y) {
    _mouseX = static_cast<float>(x);
    _mouseY = static_cast<float>(y);

    if (_view != NULL) {
        _captured = true;
        _view->OnTouchesBegan(_mouseX, _mouseY);
    }
}

void LAppDelegate::OnTouchEnded(double x, double y) {
    _mouseX = static_cast<float>(x);
    _mouseY = static_cast<float>(y);

    if (_view != NULL) {
        _captured = false;
        _view->OnTouchesEnded(_mouseX, _mouseY);
    }
}

void LAppDelegate::OnTouchMoved(double x, double y) {
    _mouseX = static_cast<float>(x);
    _mouseY = static_cast<float>(y);

    if (_captured && _view != NULL) {
        // LOGI("[Live2D C++] Touch Moved: (%f, %f)", _mouseX, _mouseY);
        _view->OnTouchesMoved(_mouseX, _mouseY);
    }
}

void LAppDelegate::OnTouch(double x, double y) {
    _mouseX = static_cast<float>(x);
    _mouseY = static_cast<float>(y);

    if (_view != NULL) {
        _view->OnTouch(_mouseX, _mouseY);
    }
}



