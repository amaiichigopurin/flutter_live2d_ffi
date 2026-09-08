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
    // 5-r.5 부터 Cubism 모델 셰이더는 코드에 박히지 않고 파일에서 읽힌다.
    // Framework 는 파일명만 넘기므로("VertShaderSrc.vert"), 실제 위치인
    // <NativeTempDir>/shaders/ 를 여기서 붙여 준다.
    Csm::csmByte *LoadCubismShaderFile(const std::string filePath, Csm::csmSizeInt *outSize) {
        return LAppPal::LoadFileAsBytes(std::string(LAppSettings::ShaderPath) + filePath, outSize);
    }

    void ReleaseCubismShaderFile(Csm::csmByte *byteData) {
        LAppPal::ReleaseBytes(byteData);
    }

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
    _isActive = false;
    callJavaMethodFromNative("onRenderPaused");
}

void LAppDelegate::OnStop() {
    _isActive = false;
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
    NativeTempDir.clear();
    ModelListStr.clear();
    CurrentMotionGroup.clear();
    CurrentExpressionID.clear();

    callJavaMethodFromNative("onRenderDestroyed");
    ReleaseInstance();
}

void LAppDelegate::Run() {
    if (!_isActive || _isStopping) {
        return;
    }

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
    //
    // 5-r.5 주의: GetInstance() 가 그 자리에서 GenerateShaders() 를 돌리고,
    // 셰이더는 이제 <NativeTempDir>/shaders/ 의 파일에서 읽힌다. 첫 실행 순서가
    // GL surface 생성 → Dart 쪽 init(셰이더 복사 + NativeTempDir 전달) 이라
    // 여기서 GetInstance() 를 부르면 파일이 아직 없어서 전부 실패한 인스턴스가
    // 캐시로 남는다. 그러니 NativeTempDir 이 아직이면 손대지 않고, 생성은
    // 렌더러가 처음 쓸 때(=모델 로드 후, 파일이 있는 시점)로 미룬다.
    if (LAppSettings::NativeTempDir.empty()) {
        Live2D::Cubism::Framework::Rendering::CubismShader_OpenGLES2::DeleteInstance();
    } else {
        Live2D::Cubism::Framework::Rendering::CubismShader_OpenGLES2::GetInstance()->ReleaseInvalidShaderProgram();
    }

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
                               _width(0),
                               _height(0),
                               _captured(false),
                               _mouseX(0.0f),
                               _mouseY(0.0f),
                               _isActive(true),
                               _textureManager(NULL),
                               _view(NULL),
                               _isStopping(false) {
    // Setup Cubism
    _cubismOption.LogFunction = LAppPal::PrintMessageLn;
    _cubismOption.LoggingLevel = LAppSettings::CubismLoggingLevel;
    _cubismOption.LoadFileFunction = LoadCubismShaderFile;
    _cubismOption.ReleaseBytesFunction = ReleaseCubismShaderFile;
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

