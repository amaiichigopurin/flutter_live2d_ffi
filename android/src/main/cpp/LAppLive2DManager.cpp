/**
 * Copyright(c) Live2D Inc. All rights reserved.
 *
 * Use of this source code is governed by the Live2D Open Software license
 * that can be found at https://www.live2d.com/eula/live2d-open-software-license-agreement_en.html.
 */

#include "LAppLive2DManager.hpp"
#include <GLES2/gl2.h>
#include <Rendering/CubismRenderer.hpp>
#include "LAppPal.hpp"
#include "LAppSettings.hpp"
#include "LAppDelegate.hpp"
#include "LAppModel.hpp"
#include "LAppView.hpp"
#include <android/asset_manager_jni.h>
#include <Rendering/OpenGL/CubismShader_OpenGLES2.hpp>
// #include <__thread/this_thread.h>

// flutter plugin dependencies
#include "FlutterBridgeC.h"
#include <vector>
#include <string>
#include <chrono>

#define CLASS_NAME "LAppLive2DManager"


using namespace Csm;
using namespace LAppSettings;

namespace {
    LAppLive2DManager *s_instance = NULL;

    void BeganMotion(ACubismMotion *self) {
        logInfo(CLASS_NAME, "Motion Began: %x", self);
    }

    void FinishedMotion(ACubismMotion *self) {
        logInfo(CLASS_NAME, "Motion Finished: %x", self);
    }

}

LAppLive2DManager *LAppLive2DManager::GetInstance() {
    if (s_instance == NULL) {
        s_instance = new LAppLive2DManager();
    }

    return s_instance;
}

void LAppLive2DManager::ReleaseInstance() {
    if (s_instance != NULL) {
        delete s_instance;
    }

    s_instance = NULL;
}

LAppLive2DManager::LAppLive2DManager()
        : _viewMatrix(NULL) {

    _viewMatrix = new CubismMatrix44();

    // if (ModelListStr != NULL) {
    //     SetModelList(ModelListStr, CurrentModelIndex);
    // }

    // SetUpModel();
    // SetModelIndex(LAppDelegate::GetInstance()->GetSceneIndex());
}

LAppLive2DManager::~LAppLive2DManager() {
    ReleaseAllModel();
    delete _viewMatrix;
}

void LAppLive2DManager::ReleaseAllModel() {
    for (csmUint32 i = 0; i < _models.GetSize(); i++) {
        delete _models[i];
    }

    _models.Clear();
}

// void LAppLive2DManager::SetUpModel()
// {
//     const char MODEL3_JSON[] = u8".model3.json";
//     _modelDir.Clear();
//     Csm::csmVector<Csm::csmString> root = JniBridgeC::GetAssetList("");
//     for (size_t i = 0; i < root.GetSize(); i++)
//     {
//         Csm::csmString target(root[i]);
//         target.Append(MODEL3_JSON, sizeof(MODEL3_JSON) - 1);
//         Csm::csmVector<Csm::csmString> sub = JniBridgeC::GetAssetList(root[i].GetRawString());
//         for (size_t j = 0; j < sub.GetSize(); j++)
//         {
//             if (target == sub[j])
//             {
//                 _modelDir.PushBack(root[i]);
//                 break;
//             }
//         }
//     }
//     qsort(_modelDir.GetPtr(), _modelDir.GetSize(), sizeof(csmString), CompareCsmString);
// }

// Flutter용으로 교체된 함수
void LAppLive2DManager::SetModelList(const char *modelListStr, int modelToDisplay) {
    if (modelListStr == nullptr || modelListStr[0] == '\0') {
        logError(CLASS_NAME, "SetModelList requires at least one model");
        return;
    }

    ModelListStr = modelListStr;
    _modelPaths.Clear();

    std::string models(modelListStr);
    size_t start = 0;
    while (start <= models.length()) {
        const size_t separator = models.find(';', start);
        const size_t end = separator == std::string::npos ? models.length() : separator;
        const std::string token = models.substr(start, end - start);
        if (!token.empty()) {
            logInfo(CLASS_NAME, "SetModelList: model: %s", token.c_str());
            _modelPaths.PushBack(token);
        }
        if (separator == std::string::npos) {
            break;
        }
        start = separator + 1;
    }

    if (_modelPaths.GetSize() == 0) {
        logError(CLASS_NAME, "SetModelList did not contain a valid model name");
        return;
    }
    if (modelToDisplay < 0
        || static_cast<size_t>(modelToDisplay) >= _modelPaths.GetSize()) {
        logError(CLASS_NAME, "Model index %d is outside [0, %d)",
                 modelToDisplay, _modelPaths.GetSize());
        return;
    }

    SetUpModel();

    // 몇번째 모델을 보여줄지 로깅
    logInfo(CLASS_NAME, "SetModelList: modelToDisplay: %d", modelToDisplay);
    SetModelIndex(modelToDisplay);
}

void LAppLive2DManager::SetUpModel() {
    _modelDir.Clear();

    for (size_t i = 0; i < _modelPaths.GetSize(); i++) {
        // log
        logInfo(CLASS_NAME, "Setting up Live2D model: index: %d, path: %s", i,
                _modelPaths[i].c_str());
        _modelDir.PushBack(_modelPaths[i].c_str());
    }

}

// Flutter용 코드 교체 끝

LAppModel *LAppLive2DManager::GetModel(csmUint32 no) const {
    if (no < _models.GetSize()) {
        return _models[no];
    }

    return NULL;
}

void LAppLive2DManager::OnDrag(csmFloat32 x, csmFloat32 y) const {
    for (csmUint32 i = 0; i < _models.GetSize(); i++) {
        LAppModel *model = GetModel(i);

        logTouchInfo(CLASS_NAME, "Looking at x: %f, y: %f", x, y);
        model->SetDragging(x, y);
    }
}

void LAppLive2DManager::OnTap(csmFloat32 x, csmFloat32 y) {
    logTouchInfo(CLASS_NAME, "tap point: {x:%.2f y:%.2f}", x, y);

    for (csmUint32 i = 0; i < _models.GetSize(); i++) {
        if (IsHeadTapEnabled && _models[i]->HitTest(HitAreaNameHead, x, y)) {
            logTouchInfo(CLASS_NAME, "hit area: [%s]", HitAreaNameHead);

            callJavaMethodFromNative("onTapHead");
            sendTapDetailsToJava(x, y);
        } else if (IsBodyTapEnabled && _models[i]->HitTest(HitAreaNameBody, x, y)) {
            logTouchInfo(CLASS_NAME, "[APP]hit area: [%s]", HitAreaNameBody);

            callJavaMethodFromNative("onTapBody");
            sendTapDetailsToJava(x, y);
        }
    }
}

/// Live2D 모델을 업데이트하고 렌더링
void LAppLive2DManager::OnUpdate() const {
    if (IsLoadingModel || IsLoadingAssets) {
        logWarning(CLASS_NAME, "Skipping frame while loading model");
        return;
    }

    if (LAppDelegate::GetInstance()->IsStopping()) {
        logWarning(CLASS_NAME, "Skipping frame while stopping");
        return;
    }

    if (IsDestroyingSurfaceTexture) {
        logWarning(CLASS_NAME, "Skipping frame while destroying surface texture");
        return;
    }

    // LAppPal::PrintLogLn("[APP] LAppLive2DManager::OnUpdate()");

    int width = LAppDelegate::GetInstance()->GetWindowWidth();
    int height = LAppDelegate::GetInstance()->GetWindowHeight();

    csmUint32 modelCount = _models.GetSize();

    // 1개 이상의 모델을 화면의 표시하기 위해 루프
    for (csmUint32 i = 0; i < modelCount; ++i) {
        CubismMatrix44 projection;
        LAppModel *model = GetModel(i);

        if (model->GetModel() == NULL) {
            logError(CLASS_NAME, "Model with index %d is NULL", i);
            continue;
        }

        csmFloat32 scaleX;
        csmFloat32 scaleY;

        if (model->GetModel()->GetCanvasWidth() > 1.0f && width < height) {
            // 横に長いモデルを縦長ウィンドウに表示する際モデルの横サイズでscaleを算出する
            // width가 긴 모델을 세로로 긴 창에 표시할 때 모델의 width로 scale을 계산합니다.
            model->GetModelMatrix()->SetWidth(2.0f);
            //projection.Scale(1.0f, static_cast<float>(width) / static_cast<float>(height));
            scaleX = 1.0f;
            scaleY = static_cast<float>(width) / static_cast<float>(height);
        } else {
            //projection.Scale(static_cast<float>(height) / static_cast<float>(width), 1.0f);
            scaleX = static_cast<float>(height) / static_cast<float>(width);
            scaleY = 1.0f;
        }

        // 모델의 확대율을 설정
        scaleX *= ModelScale;
        scaleY *= ModelScale;
        projection.Scale(scaleX, scaleY);

        // 모델의 위치를 설정 (추가)
        projection.Translate(ModelOffsetX, ModelOffsetY);

        // 必要があればここで乗算
        if (_viewMatrix != NULL) {
            projection.MultiplyByMatrix(_viewMatrix);
        }

        // モデル1体描画前コール
        LAppDelegate::GetInstance()->GetView()->PreModelDraw(*model);

        model->Update();
        model->Draw(projection); ///< 参照渡しなのでprojectionは変質する

        // モデル1体描画後コール
        LAppDelegate::GetInstance()->GetView()->PostModelDraw(*model);
    }
}


void LAppLive2DManager::SetModelIndex(Csm::csmInt32 index) {
    if (IsLoadingModel || IsLoadingAssets) {
        logWarning(CLASS_NAME, "Model is still loading. Please wait.");
        return;
    }
    if (index < 0 || static_cast<csmUint32>(index) >= _modelDir.GetSize()) {
        logError(CLASS_NAME, "Invalid model index: %d (model count: %d)",
                 index, _modelDir.GetSize());
        return;
    }

    IsLoadingModel = true;
    callJavaMethodFromNative("onModelLoadStart");

    logInfo(CLASS_NAME, "model index: %d", index);

    // 추가 끝

    // model3.jsonのパスを決定する.
    // ディレクトリ名とmodel3.jsonの名前を一致していることが条件
    csmString modelPath(ResourcesPath);
    modelPath += _modelDir[index] + "/";
    csmString modelJsonName(_modelDir[index]);
    modelJsonName += ".model3.json";

    LAppModel *newModel = new LAppModel();
    newModel->LoadAssets(modelPath.GetRawString(), modelJsonName.GetRawString());
    if (newModel->GetModel() == NULL) {
        logError(CLASS_NAME, "Failed to load model at index %d", index);
        delete newModel;
        IsLoadingModel = false;
        callJavaMethodFromNative("onModelLoadError");
        return;
    }

    ReleaseAllModel();
    _models.PushBack(newModel);

    /*
     * モデル半透明表示を行うサンプルを提示する。
     * ここでUSE_RENDER_TARGET、USE_MODEL_RENDER_TARGETが定義されている場合
     * 別のレンダリングターゲットにモデルを描画し、描画結果をテクスチャとして別のスプライトに張り付ける。
     */
    {
#if defined(USE_RENDER_TARGET)
        // LAppViewの持つターゲットに描画を行う場合、こちらを選択
        LAppView::SelectTarget useRenderTarget = LAppView::SelectTarget_ViewFrameBuffer;
#elif defined(USE_MODEL_RENDER_TARGET)
        // 各LAppModelの持つターゲットに描画を行う場合、こちらを選択
        LAppView::SelectTarget useRenderTarget = LAppView::SelectTarget_ModelFrameBuffer;
#else
        // デフォルトのメインフレームバッファへレンダリングする(通常)
        LAppView::SelectTarget useRenderTarget = LAppView::SelectTarget_None;
#endif

#if defined(USE_RENDER_TARGET) || defined(USE_MODEL_RENDER_TARGET)
        // モデル個別にαを付けるサンプルとして、もう1体モデルを作成し、少し位置をずらす
        _models.PushBack(new LAppModel());
        _models[1]->LoadAssets(modelPath.GetRawString(), modelJsonName.GetRawString());
        _models[1]->GetModelMatrix()->TranslateX(0.2f);
#endif

        LAppDelegate::GetInstance()->GetView()->SwitchRenderingTarget(useRenderTarget);

        // 別レンダリング先を選択した際の背景クリア色
        float clearColor[3] = {0.0f, 0.0f, 0.0f};
        LAppDelegate::GetInstance()->GetView()->SetRenderTargetClearColor(clearColor[0],
                                                                          clearColor[1],
                                                                          clearColor[2]);
    }

    // Live2D 로딩 끝 추가
    CurrentModelIndex = index;
    IsLoadingModel = false;
    logInfo(CLASS_NAME, "SetModelList: Loading finished"); // 로딩 끝이라고 로깅

    if (!IsLoadingAssets) {
        callJavaMethodFromNative("onModelLoadComplete");
    } else {
        RequiresIsLoadingCompleteCallback = true;
    }
    // Live2D 로딩 끝 추가 끝
}

csmUint32 LAppLive2DManager::GetModelNum() const {
    return _models.GetSize();
}

void LAppLive2DManager::SetViewMatrix(CubismMatrix44 *m) {
    for (int i = 0; i < 16; i++) {
        _viewMatrix->GetArray()[i] = m->GetArray()[i];
    }
}
