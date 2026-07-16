/**
 * Copyright(c) Live2D Inc. All rights reserved.
 *
 * Use of this source code is governed by the Live2D Open Software license
 * that can be found at https://www.live2d.com/eula/live2d-open-software-license-agreement_en.html.
 */

#include "LAppView.hpp"
#include <string>
#include "LAppPal.hpp"
#include "LAppDelegate.hpp"
#include "LAppLive2DManager.hpp"
#include "LAppTextureManager.hpp"
#include "LAppSettings.hpp"
#include "TouchManager.hpp"
#include "LAppSprite.hpp"
#include "LAppSpriteShader.hpp"
#include "LAppModel.hpp"

#include <Rendering/OpenGL/CubismOffscreenSurface_OpenGLES2.hpp>
#include <Rendering/OpenGL/CubismRenderer_OpenGLES2.hpp>

// flutter plugin dependencies
#include "FlutterBridgeC.h"

#define CLASS_NAME "LAppView"


using namespace std;
using namespace LAppSettings;

LAppView::LAppView() : _spriteShader(NULL),
                       _renderSprite(NULL),
                       _renderTarget(SelectTarget_None) {
    _clearColor[0] = 0.0f; // 기존값: 1.0f;
    _clearColor[1] = 0.0f; // 기존값: 1.0f;
    _clearColor[2] = 0.0f; // 기존값: 1.0f;
    _clearColor[3] = 0.0f;

    // タッチ関係のイベント管理
    _touchManager = new TouchManager();

    // デバイス座標からスクリーン座標に変換するための
    _deviceToScreen = new CubismMatrix44();

    // 画面の表示の拡大縮小や移動の変換を行う行列
    _viewMatrix = new CubismViewMatrix();
}

LAppView::~LAppView() {
    _renderBuffer.DestroyOffscreenSurface();
    if (_renderSprite) {
        delete _renderSprite;
    }
    if (_spriteShader) {
        delete _spriteShader;
    }
    if (_viewMatrix) {
        delete _viewMatrix;
    }
    if (_deviceToScreen) {
        delete _deviceToScreen;
    }
    if (_touchManager) {
        delete _touchManager;
    }
}

void LAppView::Initialize() {
    // 로그를 남긴다. 언제 호출되는지 확인
    logInfo(CLASS_NAME, "LAppView.Initialize()");

    int width = LAppDelegate::GetInstance()->GetWindowWidth();
    int height = LAppDelegate::GetInstance()->GetWindowHeight();

    // 縦サイズを基準とする
    float ratio = static_cast<float>(width) / static_cast<float>(height);
    float left = -ratio;
    float right = ratio;
    float bottom = ViewLogicalLeft;
    float top = ViewLogicalRight;

    _viewMatrix->SetScreenRect(left, right, bottom, top); // デバイスに対応する画面の範囲。 Xの左端, Xの右端, Yの下端, Yの上端
    _viewMatrix->Scale(ViewScale, ViewScale);

    _deviceToScreen->LoadIdentity();
    if (width > height) {
        float screenW = fabsf(right - left);
        _deviceToScreen->ScaleRelative(screenW / width, -screenW / width);
    } else {
        float screenH = fabsf(top - bottom);
        _deviceToScreen->ScaleRelative(screenH / height, -screenH / height);
    }
    _deviceToScreen->TranslateRelative(-width * 0.5f, -height * 0.5f);

    // 表示範囲の設定
    _viewMatrix->SetMaxScale(ViewMaxScale); // 限界拡大率
    _viewMatrix->SetMinScale(ViewMinScale); // 限界縮小率

    // 表示できる最大範囲
    _viewMatrix->SetMaxScreenRect(
            ViewLogicalMaxLeft,
            ViewLogicalMaxRight,
            ViewLogicalMaxBottom,
            ViewLogicalMaxTop);

    _spriteShader = new LAppSpriteShader();
}

void LAppView::InitializeSprite() {
    // 로그를 남긴다
    logInfo(CLASS_NAME, "LAppView.InitializeSprite()");

    GLuint programId = _spriteShader->GetShaderId();

    int width = LAppDelegate::GetInstance()->GetWindowWidth();
    int height = LAppDelegate::GetInstance()->GetWindowHeight();

    // 내가 추가
    float x = width * 0.5f; // 화면 중앙
    float y = height * 0.5f; // 화면 중앙

    x += ModelOffsetX; // 뷰의 X 위치
    y += ModelOffsetY; // 뷰의 Y 위치
    // 추가 끝

    if (_renderSprite == NULL) {
        _renderSprite = new LAppSprite(x, y, width, height, 0, programId);
    } else {
        _renderSprite->ReSize(x, y, width, height);
    }
}

void LAppView::Render() {
    // 画面サイズを取得する
    int maxWidth = LAppDelegate::GetInstance()->GetWindowWidth();
    int maxHeight = LAppDelegate::GetInstance()->GetWindowHeight();

    //_back->Render();
    //_gear->Render();
    //_power->Render();

    LAppLive2DManager *Live2DManager = LAppLive2DManager::GetInstance();

    // Live2DManager->SetViewMatrix(_viewMatrix);

    // Cubism更新・描画
    Live2DManager->OnUpdate();

    // 各モデルが持つ描画ターゲットをテクスチャとする場合
    if (_renderTarget == SelectTarget_ModelFrameBuffer && _renderSprite) {
        const GLfloat uvVertex[] =
                {
                        1.0f,
                        1.0f,
                        0.0f,
                        1.0f,
                        0.0f,
                        0.0f,
                        1.0f,
                        0.0f,
                };

        for (csmUint32 i = 0; i < Live2DManager->GetModelNum(); i++) {
            LAppModel *model = Live2DManager->GetModel(i);
            float alpha = i < 1 ? 1.0f : model->GetOpacity(); // 片方のみ不透明度を取得できるようにする
            _renderSprite->SetColor(1.0f, 1.0f, 1.0f, alpha);

            if (model) {
                _renderSprite->SetWindowSize(maxWidth, maxHeight);
                _renderSprite->RenderImmediately(model->GetRenderBuffer().GetColorBuffer(),
                                                 uvVertex);
            }
        }
    }
}

void LAppView::OnTouchesBegan(float pointX, float pointY) const {
    _touchManager->TouchesBegan(pointX, pointY);
}

void LAppView::OnTouchesMoved(float pointX, float pointY) const {
    float viewX = this->TransformViewX(_touchManager->GetX());
    float viewY = this->TransformViewY(_touchManager->GetY());

    _touchManager->TouchesMoved(pointX, pointY);
    LAppLive2DManager::GetInstance()->OnDrag(viewX, viewY);
}

void LAppView::OnTouchesEnded(float pointX, float pointY) {
    // タッチ終了
    LAppLive2DManager *live2DManager = LAppLive2DManager::GetInstance();
    live2DManager->OnDrag(0.0f, 0.0f);
    {
        // シングルタップ
        float x = _deviceToScreen->TransformX(_touchManager->GetX()); // 論理座標変換した座標を取得。
        float y = _deviceToScreen->TransformY(_touchManager->GetY()); // 論理座標変換した座標を取得。
        logTouchInfo(CLASS_NAME, "[APP]touchesEnded x:%.2f y:%.2f", x, y);

        live2DManager->OnTap(x, y);

        // 歯車にタップしたか
        // if (_gear->IsHit(pointX, pointY)) {
        //_changeModel = true;
        //}

        // 電源ボタンにタップしたか
        // if (_power->IsHit(pointX, pointY)) {
        // LAppDelegate::GetInstance()->DeActivateApp();
        //}
    }
}

void LAppView::OnTouch(float pointX, float pointY) {
    logTouchInfo(CLASS_NAME, "APP]OnTouch 1 x:%.2f y:%.2f", pointX, pointY);

    _touchManager->TouchesBegan(pointX, pointY);

    float viewX = this->TransformViewX(_touchManager->GetX());
    float viewY = this->TransformViewY(_touchManager->GetY());

    logTouchInfo(CLASS_NAME, "[APP]OnTouch 2 x:%.2f y:%.2f", viewX, viewY);

    LAppLive2DManager::GetInstance()->OnTap(viewX, viewY);
}

float LAppView::TransformViewX(float deviceX) const {
    float screenX = _deviceToScreen->TransformX(deviceX); // 論理座標変換した座標を取得。
    return _viewMatrix->InvertTransformX(screenX);        // 拡大、縮小、移動後の値。
}

float LAppView::TransformViewY(float deviceY) const {
    float screenY = _deviceToScreen->TransformY(deviceY); // 論理座標変換した座標を取得。
    return _viewMatrix->InvertTransformY(screenY);        // 拡大、縮小、移動後の値。
}

float LAppView::TransformScreenX(float deviceX) const {
    return _deviceToScreen->TransformX(deviceX);
}

float LAppView::TransformScreenY(float deviceY) const {
    return _deviceToScreen->TransformY(deviceY);
}

void LAppView::SetScale(float scale) {
    _viewMatrix->AdjustScale(0, 0, scale);
}


void LAppView::PreModelDraw(LAppModel &refModel) {
    // 別のレンダリングターゲットへ向けて描画する場合の使用するフレームバッファ
    Csm::Rendering::CubismOffscreenSurface_OpenGLES2 *useTarget = NULL;

    if (_renderTarget != SelectTarget_None) { // 別のレンダリングターゲットへ向けて描画する場合

        // 使用するターゲット
        useTarget = (_renderTarget == SelectTarget_ViewFrameBuffer) ? &_renderBuffer
                                                                    : &refModel.GetRenderBuffer();

        if (!useTarget->IsValid()) { // 描画ターゲット内部未作成の場合はここで作成
            int width = LAppDelegate::GetInstance()->GetWindowWidth();
            int height = LAppDelegate::GetInstance()->GetWindowHeight();

            // モデル描画キャンバス
            useTarget->CreateOffscreenSurface(static_cast<csmUint32>(width),
                                              static_cast<csmUint32>(height));
        }

        // レンダリング開始
        useTarget->BeginDraw();
        useTarget->Clear(_clearColor[0], _clearColor[1], _clearColor[2],
                         _clearColor[3]); // 背景クリアカラー
    }
}

void LAppView::PostModelDraw(LAppModel &refModel) {
    // 別のレンダリングターゲットへ向けて描画する場合の使用するフレームバッファ
    Csm::Rendering::CubismOffscreenSurface_OpenGLES2 *useTarget = NULL;

    if (_renderTarget != SelectTarget_None) { // 別のレンダリングターゲットへ向けて描画する場合

        // 使用するターゲット
        useTarget = (_renderTarget == SelectTarget_ViewFrameBuffer) ? &_renderBuffer
                                                                    : &refModel.GetRenderBuffer();

        // レンダリング終了
        useTarget->EndDraw();

        // LAppViewの持つフレームバッファを使うなら、スプライトへの描画はここ
        if (_renderTarget == SelectTarget_ViewFrameBuffer && _renderSprite) {
            const GLfloat uvVertex[] =
                    {
                            1.0f,
                            1.0f,
                            0.0f,
                            1.0f,
                            0.0f,
                            0.0f,
                            1.0f,
                            0.0f,
                    };

            _renderSprite->SetColor(1.0f, 1.0f, 1.0f, GetSpriteAlpha(0));

            // 画面サイズを取得する
            int maxWidth = LAppDelegate::GetInstance()->GetWindowWidth();
            int maxHeight = LAppDelegate::GetInstance()->GetWindowHeight();
            _renderSprite->SetWindowSize(maxWidth, maxHeight);

            _renderSprite->RenderImmediately(useTarget->GetColorBuffer(), uvVertex);
        }
    }
}

void LAppView::SwitchRenderingTarget(SelectTarget targetType) {
    _renderTarget = targetType;
}

void LAppView::SetRenderTargetClearColor(float r, float g, float b) {
    _clearColor[0] = r;
    _clearColor[1] = g;
    _clearColor[2] = b;
}

float LAppView::GetSpriteAlpha(int assign) const {
    // assignの数値に応じて適当に決定
    float alpha = 0.25f + static_cast<float>(assign) * 0.5f; // サンプルとしてαに適当な差をつける
    if (alpha > 1.0f) {
        alpha = 1.0f;
    }
    if (alpha < 0.1f) {
        alpha = 0.1f;
    }

    return alpha;
}
