Differences in behavior from Native, Web, and Java
In SDK for Unity, motion playback is achieved by playing back an AnimationClip converted from .motion3.json.
Even if CubismMotionController is used instead of AnimatorController, the parameter values of the model are manipulated with PlayableGraph to play the AnimationClip.

In contrast, SDK for Native and others use the value obtained from .motion3.json and interpolate it with the current playback time to obtain the value.
At this time, the system is designed to always return the value of the last keyframe once when the end of playback time is exceeded.

Because the SDK for Unity uses Unity’s PlayableGraph and AnimationClip functions, it is not possible to interfere with their values at arbitrary times during playback.
Also, the end-of-playback check is managed by the end-of-playback time, so the end flag is set regardless of whether the AnimationClip has returned the last keyframe.
Therefore, the processing when the end of playback time is exceeded differs from SDK for Native, etc., and the last keyframe may not be returned depending on the update time.
This phenomenon may appear especially when playing the AnimationClip with isLoop, which is the argument of CubismMotionController.PlayAnimation(), set to false and FadeOutTime set to 0.

If necessary, make the following changes to obtain the last keyframe with relative stability.

Set Application.targetFramerate to match the frame rate of the motion.
Where Time.time is used in CubismMotionController.Update(), change Time.time to Time.fixedTime.
Adjust Fixed Timestep in ProjectSettings.Time to match Application.targetFramerate.

However, these settings are not recommended as they affect the entire application.