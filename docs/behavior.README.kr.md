Unity SDK와 Native SDK의 동작 차이
Unity용 SDK에서는 .motion3.json을 변환한 AnimationClip을 재생하여 모션을 실행합니다.
즉, CubismMotionController를 사용하더라도 AnimatorController 대신 PlayableGraph를 사용하여 AnimationClip을 재생하는 방식입니다.

반면, 네이티브 SDK 및 기타 환경에서는 .motion3.json에서 가져온 값을 현재 재생 시간에 따라 보간하여 모션 값을 얻는 방식으로 동작합니다.
이때, 재생 시간이 끝을 초과하면 항상 마지막 키프레임 값을 반환하도록 설계되어 있습니다.

🎯 Unity SDK와 Native SDK의 차이점
항목	Unity SDK	Native SDK
모션 처리 방식	.motion3.json → AnimationClip 변환 후 재생	.motion3.json에서 직접 보간(interpolation)
재생 시간 초과 시 동작	마지막 키프레임이 반환되지 않을 수도 있음	마지막 키프레임이 항상 반환됨
임의 시간 조작 가능 여부	❌ PlayableGraph로 인해 조작 불가	⭕ 직접 보간하므로 조작 가능
재생 종료 판별 방식	재생 시간이 끝났는지 확인	마지막 키프레임을 반환하면서 종료
특히 CubismMotionController.PlayAnimation()을 호출할 때,

isLoop = false (루프 ❌)
FadeOutTime = 0
위 설정을 적용하면 마지막 키프레임이 반환되지 않는 현상이 발생할 수 있습니다.

🎯 해결 방법
마지막 키프레임을 상대적으로 안정적으로 얻으려면 다음과 같이 변경할 수 있습니다.

모션 프레임 속도와 Application.targetFrameRate을 맞춘다.

예: 모션이 30FPS이면 Application.targetFrameRate = 30 설정.
CubismMotionController.Update()에서 Time.time을 Time.fixedTime으로 변경.

Time.fixedTime은 FixedUpdate()에서 일정한 간격으로 업데이트되므로 더 일정한 결과를 보장.
ProjectSettings → Time에서 Fixed Timestep을 Application.targetFrameRate과 맞춘다.

예: 30FPS라면 Fixed Timestep = 1 / 30 = 0.0333 설정.
void Update()
{
    float time = Time.fixedTime; // 기존 Time.time 대신 Time.fixedTime 사용
    // 모션 업데이트 로직
}

⚠️ 주의 사항
위 설정을 적용하면 마지막 키프레임이 반환될 가능성이 높아지지만,
애플리케이션 전체의 업데이트 타이밍에 영향을 미칠 수 있음.
따라서 프로젝트 전체의 성능 및 업데이트 로직을 고려해야 함.
대신 OnAnimationComplete 이벤트를 활용하여 마지막 프레임을 강제로 적용하는 방식도 고려 가능.
✅ 결론
Unity SDK는 PlayableGraph를 사용하기 때문에 애니메이션 종료 시 마지막 키프레임이 보장되지 않음.
이를 해결하려면 프레임 속도 조정, Time.fixedTime 사용, Fixed Timestep 조정 등의 방법이 있지만,
애플리케이션 전체에 영향을 줄 수 있으므로 신중한 적용이 필요함.