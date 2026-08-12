/**
 * Copyright(c) Live2D Inc. All rights reserved.
 *
 * Use of this source code is governed by the Live2D Open Software license
 * that can be found at https://www.live2d.com/eula/live2d-open-software-license-agreement_en.html.
 */

#include "LAppSettings.hpp"
#include <CubismFramework.hpp>

namespace LAppSettings {

    using namespace Csm;

    // 초기 설정을 위해 추가
    std::string NativeTempDir;
    std::string ModelListStr;

    // 립 싱크를 위해 추가
    csmFloat32 LipSyncVolume = 0.0f;
    csmFloat32 LipSyncForm = 0.0f;

    // 뷰가 사라졌을 때 모델 복구를 위해 추가
    csmInt32 CurrentModelIndex = 0;

    // 크래시 방지를 위해 추가
    csmBool IsLoadingModel = false;
    csmBool IsLoadingAssets = false;
    csmBool RequiresIsLoadingCompleteCallback = false;
    csmBool IsDestroyingSurfaceTexture = false;

    // Flutter에서 모션 제어
    std::string CurrentMotionGroup;
    csmInt32 CurrentMotionIndex = 0;
    std::string CurrentExpressionID;

    // 네이티브 터치 기능 ON/OFF
    csmBool IsHeadTapEnabled = true; // 머리 터치 활성화 여부
    csmBool IsBodyTapEnabled = true; // 몸통 터치 활성화 여부
    csmBool IsDragLookAtEnabled = true; // 드래그로 바라보기 활성화 여부

    // 画面
    // 아래 3개는 const를 제거 (런타임 변경을 위해)
    csmFloat32 ViewScale = 1.0f;
    csmFloat32 ViewMaxScale = 2.0f;
    csmFloat32 ViewMinScale = 0.8f;

    csmFloat32 ModelScale = 1.0f; // 모델의 크기
    csmFloat32 ModelOffsetX = 0.0f; // 모델의 X 위치
    csmFloat32 ModelOffsetY = 0.0f; // 모델의 Y 위치

    const csmFloat32 ViewLogicalLeft = -1.0f;
    const csmFloat32 ViewLogicalRight = 1.0f;
    const csmFloat32 ViewLogicalBottom = -1.0f;
    const csmFloat32 ViewLogicalTop = 1.0f;

    const csmFloat32 ViewLogicalMaxLeft = -2.0f;
    const csmFloat32 ViewLogicalMaxRight = 2.0f;
    const csmFloat32 ViewLogicalMaxBottom = -2.0f;
    const csmFloat32 ViewLogicalMaxTop = 2.0f;

    // 相対パス
    const csmChar *ResourcesPath = "resources/";
    // シェーダー相対パス
    const csmChar *ShaderPath = "shaders/";
    // 頂点シェーダー
    const csmChar *VertShaderName = "VertSprite.vert";
    // フラグメントシェーダー
    const csmChar *FragShaderName = "FragSprite.frag";

    // モデル定義------------------------------------------
    // 外部定義ファイル(json)と合わせる
    const csmChar *MotionGroupIdle = "Idle"; // アイドリング
    const csmChar *MotionGroupTapBody = "TapBody"; // 体をタップしたとき

    // 外部定義ファイル(json)と合わせる
    const csmChar *HitAreaNameHead = "Head";
    const csmChar *HitAreaNameBody = "Body";

    // モーションの優先度定数
    const csmInt32 PriorityNone = 0;
    const csmInt32 PriorityIdle = 1;
    const csmInt32 PriorityNormal = 2;
    const csmInt32 PriorityForce = 3;

    // Frameworkから出力するログのレベル設定
    const CubismFramework::Option::LogLevel CubismLoggingLevel = CubismFramework::Option::LogLevel_Verbose;
}
