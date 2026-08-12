/**
 * Copyright(c) Live2D Inc. All rights reserved.
 *
 * Use of this source code is governed by the Live2D Open Software license
 * that can be found at https://www.live2d.com/eula/live2d-open-software-license-agreement_en.html.
 */

#pragma once

#include <CubismFramework.hpp>
#include <string>

/**
* @brief  원래는 LAppDefined이라는 클래스.
 * 하지만 더 이상 const로 사용하기 않고,
 * Flutter에서 설정할 수 있는 변수로 변경하였기때문에
 * 클래스명을 LAppSettings로 변경하였다.
*
*/
namespace LAppSettings {

    using namespace Csm;

    // 초기 설정을 위해 추가
    extern std::string NativeTempDir;
    extern std::string ModelListStr;

    // 뷰가 사라졌을 때 모델 복구를 위해 추가
    extern csmInt32 CurrentModelIndex;

    // 립 싱크를 위해 추가
    extern csmFloat32 LipSyncVolume;
    extern csmFloat32 LipSyncForm;

    // 크래시 방지를 위해 추가
    extern csmBool IsLoadingModel;
    extern csmBool IsLoadingAssets;
    extern csmBool RequiresIsLoadingCompleteCallback;
    extern csmBool IsDestroyingSurfaceTexture;

    // Flutter에서 모션 제어
    extern std::string CurrentMotionGroup;
    extern csmInt32 CurrentMotionIndex;
    extern std::string CurrentExpressionID;

    // 네이티브 터치 기능 ON/OFF
    extern csmBool IsHeadTapEnabled; // 머리 터치 활성화 여부
    extern csmBool IsBodyTapEnabled; // 몸통 터치 활성화 여부

    // 아래 3개는 const를 제거 (런타임 변경을 위해)
    extern csmFloat32 ViewScale;              ///< 拡大縮小率
    extern csmFloat32 ViewMaxScale;           ///< 拡大縮小率の最大値
    extern csmFloat32 ViewMinScale;           ///< 拡大縮小率の最小値

    extern csmFloat32 ModelScale;             ///< 모델의 크기
    extern csmFloat32 ModelOffsetX;          ///< 모델의 X 위치
    extern csmFloat32 ModelOffsetY;          ///< 모델의 Y 위치

    extern const csmFloat32 ViewLogicalLeft;        ///< 論理的なビュー座標系の左端の値
    extern const csmFloat32 ViewLogicalRight;       ///< 論理的なビュー座標系の右端の値
    extern const csmFloat32 ViewLogicalBottom;      ///< 論理的なビュー座標系の下端の値
    extern const csmFloat32 ViewLogicalTop;         ///< 論理的なビュー座標系の上端の値

    extern const csmFloat32 ViewLogicalMaxLeft;     ///< 論理的なビュー座標系の左端の最大値
    extern const csmFloat32 ViewLogicalMaxRight;    ///< 論理的なビュー座標系の右端の最大値
    extern const csmFloat32 ViewLogicalMaxBottom;   ///< 論理的なビュー座標系の下端の最大値
    extern const csmFloat32 ViewLogicalMaxTop;      ///< 論理的なビュー座標系の上端の最大値

    extern const csmChar *ResourcesPath;            ///< 素材パス
    extern const csmChar *ShaderPath;               ///< シェーダーパス
    extern const csmChar *VertShaderName;         ///< 頂点シェーダー
    extern const csmChar *FragShaderName;       ///< フラグメントシェーダー

    // モデル定義--------------------------------------------
    // 外部定義ファイル(json)と合わせる
    extern const csmChar *MotionGroupIdle;          ///< アイドリング時に再生するモーションのリスト
    extern const csmChar *MotionGroupTapBody;       ///< 体をタップした時に再生するモーションのリスト

    // 外部定義ファイル(json)と合わせる
    extern const csmChar *HitAreaNameHead;          ///< 当たり判定の[Head]タグ
    extern const csmChar *HitAreaNameBody;          ///< 当たり判定の[Body]タグ

    // モーションの優先度定数
    extern const csmInt32 PriorityNone;             ///< モーションの優先度定数: 0
    extern const csmInt32 PriorityIdle;             ///< モーションの優先度定数: 1
    extern const csmInt32 PriorityNormal;           ///< モーションの優先度定数: 2
    extern const csmInt32 PriorityForce;            ///< モーションの優先度定数: 3

    // Frameworkから出力するログのレベル設定
    extern const CubismFramework::Option::LogLevel CubismLoggingLevel;
}
