# **Cubism Native Samples for OpenGL (한글 번역)**

**[English](README.md) / [日本語](README.ja.md)**

---

## **Cubism Native Samples for OpenGL**

이 프로젝트는 OpenGL을 사용하여 구현된 **Live2D Cubism Native 샘플 애플리케이션**입니다.

---

## **개발 환경**

| 외부 라이브러리 | 버전 |
| --- | --- |
| [GLEW] | 2.2.0 |
| [GLFW] | 3.4 |
| [ios-cmake] | 4.5.0 |
| [stb_image.h] | 2.30 |

기타 개발 환경 및 실행 환경에 대한 자세한 내용은 상위 디렉터리에 있는 [README.md](/README.md) 파일을 참조하세요.

---

## **디렉터리 구조**

```
.
├─ Demo
│  ├─ proj.android.cmake
│  │  ├─Full                # 전체 기능을 포함한 Android Studio 프로젝트
│  │  └─Minimum             # 최소 기능만 포함한 Android Studio 프로젝트
│  ├─ proj.harmonyos.cmake
│  │  └─Full                # 전체 기능을 포함한 DevEco Studio 프로젝트 (HarmonyOS)
│  ├─ proj.ios.cmake        # iOS용 CMake 프로젝트
│  ├─ proj.linux.cmake      # Linux용 CMake 프로젝트
│  ├─ proj.mac.cmake        # macOS용 CMake 프로젝트
│  └─ proj.win.cmake        # Windows용 CMake 프로젝트
└─ thirdParty               # 외부 라이브러리 및 스크립트
```

---

## **샘플 프로젝트**

이 프로젝트는 **[Cubism Native Framework]**을 사용하여 구현된 샘플 프로젝트입니다.

Live2D의 기능을 사용하는 **"전체 버전(Full)"**과 **"최소 버전(Minimum)"**의 두 가지 샘플이 제공됩니다.

- **전체 버전(Full)**  
  - 모션 실행, 표정 설정, 포즈 전환, 물리 효과 적용 등의 다양한 기능을 제공  
  - 메뉴 버튼을 통해 모델 변경 가능  

- **최소 버전(Minimum)**  
  - 단일 모델 로드 및 표시, 단일 모션 실행, 표정 설정, 물리 효과 적용 가능  
  - **포즈 전환 및 모델 변경 기능 없음**  

> 기타 플랫폼용 샘플은 **전체 버전(Full)만 제공**됩니다.

[Cubism Native Framework]: https://github.com/Live2D/CubismNativeFramework

---

## **각 플랫폼별 설명**

### **proj.android.cmake (Android)**
이 디렉터리에는 **Android Studio 프로젝트**가 포함되어 있으며, 전체 기능을 포함한 **Full 버전**과 최소 기능만 포함한 **Minimum 버전**이 제공됩니다.

> **사전 요구 사항:**
> * Android SDK Build-Tools
> * NDK
> * CMake

---

### **proj.harmonyos.cmake (HarmonyOS)**
DevEco Studio에서 실행 가능한 **전체 기능을 포함한 프로젝트**가 포함되어 있습니다.

---

### **proj.ios.cmake (iOS)**
CMake를 사용하여 iOS 프로젝트를 빌드할 수 있습니다.

| 스크립트명 | 설명 |
| --- | --- |
| `proj_xcode` | Xcode 프로젝트 생성 |

> **Mac의 Apple Silicon에서 iOS 시뮬레이터를 빌드하려면:**
> 1. Xcode의 `Project Settings - TARGETS - Demo`에서 `Build Settings - Architectures - Architectures` 설정을 실행 환경에 맞게 변경하세요.

[ios-cmake] 툴체인을 사용하며, 필요 시 **thirdParty 섹션**에서 사전 다운로드해야 합니다.

[ios-cmake]: https://github.com/leetal/ios-cmake

---

### **proj.linux.cmake (Linux)**
CMake를 사용하여 Linux 환경에서 프로젝트를 빌드할 수 있습니다.

| 스크립트명 | 설명 |
| --- | --- |
| `make_gcc` | 실행 파일 생성 |

> `GLEW`와 `GLFW` 라이브러리를 추가적으로 사용합니다. `thirdParty` 섹션을 참조하여 사전 다운로드하세요.
>
> 빌드 중 `libpng` 또는 X Windows System 관련 패키지가 필요할 수 있으며, 필요 시 설치해야 합니다.

---

### **proj.mac.cmake (macOS)**
CMake를 사용하여 macOS 환경에서 프로젝트를 빌드할 수 있습니다.

| 스크립트명 | 설명 |
| --- | --- |
| `make_xcode` | 실행 파일 생성 |
| `proj_xcode` | Xcode 프로젝트 생성 |

> `GLEW`와 `GLFW` 라이브러리를 추가적으로 사용합니다. `thirdParty` 섹션을 참조하여 사전 다운로드하세요.

---

### **proj.win.cmake (Windows)**
CMake를 사용하여 Windows 환경에서 프로젝트를 빌드할 수 있습니다.

| 스크립트명 | 설명 |
| --- | --- |
| `nmake_msvcXXXX.bat` | 실행 파일 생성 |
| `proj_msvcXXXX.bat` | Visual Studio 프로젝트 생성 |

> `GLEW`와 `GLFW` 라이브러리를 추가적으로 사용합니다. `thirdParty` 섹션을 참조하여 사전 다운로드하세요.

---

## **thirdParty (외부 라이브러리 및 스크립트)**

샘플 프로젝트에서 사용되는 **외부 라이브러리 및 자동 배포 스크립트**가 포함되어 있습니다.

### **GLEW / GLFW 설정**
GLEW 및 GLFW를 다운로드하려면 `script` 디렉터리에서 해당 스크립트를 실행하세요.

| 플랫폼 | 스크립트명 |
| --- | --- |
| Linux / macOS | `setup_glew_glfw` |
| Windows | `setup_glew_glfw.bat` |

> 다운로드할 버전은 `setup_glew_glfw` 스크립트 내의 `GLEW_VERSION` 및 `GLFW_VERSION` 값을 변경하여 조정할 수 있습니다.

[GLEW]: https://github.com/nigels-com/glew  
[GLFW]: https://github.com/glfw/glfw  
[ios-cmake]: https://github.com/leetal/ios-cmake  
[stb_image.h]: https://github.com/nothings/stb/blob/master/stb_image.h

