// Dart imports:
import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

// Package imports:
import 'package:zego_uikit/zego_uikit.dart';

// Project imports:
import 'package:zego_uikit_prebuilt_call/src/components/effects/beauty_effect_button.dart';
import 'package:zego_uikit_prebuilt_call/src/components/effects/sound_effect_button.dart';
import 'package:zego_uikit_prebuilt_call/src/components/member/list_button.dart';
import 'package:zego_uikit_prebuilt_call/src/components/message/in_room_message_button.dart';
import 'package:zego_uikit_prebuilt_call/src/components/pip_button.dart';
import 'package:zego_uikit_prebuilt_call/src/components/pop_up_manager.dart';
import 'package:zego_uikit_prebuilt_call/src/config.dart';
import 'package:zego_uikit_prebuilt_call/src/controller.dart';
import 'package:zego_uikit_prebuilt_call/src/defines.dart';
import 'package:zego_uikit_prebuilt_call/src/events.dart';
import 'package:zego_uikit_prebuilt_call/src/events.defines.dart';
import 'package:zego_uikit_prebuilt_call/src/invitation/service.dart';
import 'package:zego_uikit_prebuilt_call/src/minimizing/data.dart';
import 'package:zego_uikit_prebuilt_call/src/minimizing/defines.dart';
import 'package:zego_uikit_prebuilt_call/src/minimizing/mini_button.dart';
import 'package:zego_uikit_prebuilt_call/src/minimizing/overlay_machine.dart';

import 'call_action_bar.dart';
import 'call_action_button.dart';

/// @nodoc
class ZegoCallBottomMenuBar extends StatefulWidget {
  final ZegoUIKitPrebuiltCallConfig config;
  final ZegoUIKitPrebuiltCallEvents events;
  final void Function(ZegoCallEndEvent event) defaultEndAction;
  final Future<bool> Function(ZegoCallHangUpConfirmationEvent event)
      defaultHangUpConfirmationAction;

  final Size buttonSize;
  final ValueNotifier<bool> visibilityNotifier;
  final int autoHideSeconds;
  final ValueNotifier<int> restartHideTimerNotifier;
  final ValueNotifier<bool>? isHangUpRequestingNotifier;

  final double? height;
  final double? borderRadius;
  final Color? backgroundColor;

  final ZegoCallMinimizeData minimizeData;

  final ValueNotifier<bool> chatViewVisibleNotifier;
  final ZegoCallPopUpManager popUpManager;

  final String? callRecordedText;

  const ZegoCallBottomMenuBar({
    super.key,
    required this.config,
    required this.events,
    required this.defaultEndAction,
    required this.defaultHangUpConfirmationAction,
    required this.visibilityNotifier,
    required this.restartHideTimerNotifier,
    required this.minimizeData,
    required this.isHangUpRequestingNotifier,
    required this.chatViewVisibleNotifier,
    required this.popUpManager,
    this.autoHideSeconds = 3,
    this.buttonSize = const Size(60, 60),
    this.height,
    this.borderRadius,
    this.backgroundColor,
    this.callRecordedText,
  });

  @override
  State<ZegoCallBottomMenuBar> createState() => _ZegoCallBottomMenuBarState();
}

/// @nodoc
class _ZegoCallBottomMenuBarState extends State<ZegoCallBottomMenuBar> {
  Timer? hideTimerOfMenuBar;

  final hangupButtonClickableNotifier = ValueNotifier<bool>(true);

  @override
  void initState() {
    super.initState();

    countdownToHideBar();
    widget.restartHideTimerNotifier.addListener(onHideTimerRestartNotify);

    widget.visibilityNotifier.addListener(onVisibilityNotifierChanged);

    widget.isHangUpRequestingNotifier?.addListener(oHangUpRequestingChanged);
  }

  @override
  void dispose() {
    stopCountdownHideBar();
    widget.restartHideTimerNotifier.removeListener(onHideTimerRestartNotify);

    widget.visibilityNotifier.removeListener(onVisibilityNotifierChanged);

    widget.isHangUpRequestingNotifier?.removeListener(oHangUpRequestingChanged);

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: widget.config.bottomMenuBar.margin,
      padding: widget.config.bottomMenuBar.padding,
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? Colors.transparent,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(widget.borderRadius ?? 0),
          topRight: Radius.circular(widget.borderRadius ?? 0),
        ),
      ),
      child: bottomArea(),
    );
  }

  Widget bottomArea() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 7.5, horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(50)),
            color: Colors.white.withValues(alpha: 0.3),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SvgPicture.asset(
                'assets/icons/warning_call.svg',
                package: 'zego_uikit_prebuilt_call',
                height: 18,
                width: 18,
                colorFilter:
                    const ColorFilter.mode(Colors.white, BlendMode.srcIn),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 1.0),
                child: Text(
                  widget.callRecordedText ?? 'All calls are recorded.',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    fontFamily: 'IBMPlexSansArabic',
                    package: 'zego_uikit_prebuilt_call',
                    height: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        CallActionsBar(
          onEndCall: () => _handleHangUp(),
          onMicStatusChange: (micStatus) {
            ZegoUIKit().turnMicrophoneOn(micStatus);
          },
          onSpeakerStatusChange: (speakerStatus) {
            ZegoUIKit().setAudioOutputToSpeaker(speakerStatus);
          },
        ),
      ],
    );
  }

  Future<void> _handleHangUp() async {
    if (!hangupButtonClickableNotifier.value) return;

    /// prevent controller's hangUp function call after leave button click
    widget.isHangUpRequestingNotifier?.value = true;

    final hangUpConfirmationEvent =
        ZegoCallHangUpConfirmationEvent(context: context);
    Future<bool> defaultConfirmation() async {
      return widget.defaultHangUpConfirmationAction(hangUpConfirmationEvent);
    }

    var canHangUp = true;
    if (widget.events.onHangUpConfirmation != null) {
      canHangUp = await widget.events.onHangUpConfirmation?.call(
            hangUpConfirmationEvent,
            defaultConfirmation,
          ) ??
          true;
    } else {
      canHangUp = await defaultConfirmation.call();
    }
    if (!canHangUp) {
      /// restore controller's leave status
      widget.isHangUpRequestingNotifier?.value = false;
      return;
    }

    ZegoLoggerService.logInfo(
      'restore mini state by hang up',
      tag: 'call',
      subTag: 'bottom bar',
    );
    ZegoCallMiniOverlayMachine().changeState(
      ZegoCallMiniOverlayPageState.idle,
    );

    await ZegoUIKitPrebuiltCallController().pip.cancelBackground();

    final callEndEvent = ZegoCallEndEvent(
      callID: widget.minimizeData.callID,
      reason: ZegoCallEndReason.localHangUp,
      isFromMinimizing: ZegoCallMiniOverlayPageState.inCallMinimized ==
          ZegoUIKitPrebuiltCallController().minimize.state,
      invitationData: ZegoUIKitPrebuiltCallInvitationService()
          .private
          .currentCallInvitationData,
    );
    defaultEndAction() {
      widget.defaultEndAction(callEndEvent);
    }

    if (widget.events.onCallEnd != null) {
      widget.events.onCallEnd!.call(callEndEvent, defaultEndAction);
    } else {
      defaultEndAction.call();
    }

    /// restore controller's leave status
    widget.isHangUpRequestingNotifier?.value = false;
  }

  List<Widget> getDisplayButtons(BuildContext context) {
    final needRestoreDeviceState = widget.minimizeData.inCall?.isPrebuiltFromMinimizing == true ||
        ZegoUIKitPrebuiltCallController().pip.private.pipImpl().isRestoredFromPIP;

    final buttonList = <Widget>[
      ...getDefaultButtons(
        context,
        cameraDefaultValueFunc: needRestoreDeviceState
            ? () {
                /// if is minimizing, take the local device state
                return ZegoUIKit().getCameraStateNotifier(ZegoUIKit().getLocalUser().id).value;
              }
            : null,
        microphoneDefaultValueFunc: needRestoreDeviceState
            ? () {
                /// if is minimizing, take the local device state
                return ZegoUIKit().getMicrophoneStateNotifier(ZegoUIKit().getLocalUser().id).value;
              }
            : null,
        speakerDefaultValueFunc: needRestoreDeviceState
            ? () {
                /// if is minimizing, take the local device state
                return ZegoUIKitAudioRoute.speaker ==
                    ZegoUIKit()
                        .getAudioOutputDeviceNotifier(
                          ZegoUIKit().getLocalUser().id,
                        )
                        .value;
              }
            : null,
      ),
      ...widget.config.bottomMenuBar.extendButtons
          .map((extendButton) => buttonWrapper(child: extendButton))
    ];

    var displayButtonList = <Widget>[];
    if (buttonList.length > widget.config.bottomMenuBar.maxCount) {
      /// the list count exceeds the limit, so divided into two parts,
      /// one part display in the Menu bar, the other part display in the menu with more buttons
      displayButtonList = buttonList.sublist(0, widget.config.bottomMenuBar.maxCount - 1)
        ..add(
          buttonWrapper(
            child: ZegoMoreButton(
              menuButtonListFunc: () {
                final buttonList = <Widget>[
                  ...getDefaultButtons(
                    context,
                    cameraDefaultValueFunc: () {
                      return ZegoUIKit()
                          .getCameraStateNotifier(ZegoUIKit().getLocalUser().id)
                          .value;
                    },
                    microphoneDefaultValueFunc: () {
                      return ZegoUIKit()
                          .getMicrophoneStateNotifier(ZegoUIKit().getLocalUser().id)
                          .value;
                    },
                    speakerDefaultValueFunc: () {
                      /// if is minimizing, take the local device state
                      return ZegoUIKitAudioRoute.speaker ==
                          ZegoUIKit()
                              .getAudioOutputDeviceNotifier(
                                ZegoUIKit().getLocalUser().id,
                              )
                              .value;
                    },
                  ),
                  ...widget.config.bottomMenuBar.extendButtons
                      .map((extendButton) => buttonWrapper(child: extendButton))
                ]..removeRange(
                    0,
                    widget.config.bottomMenuBar.maxCount - 1,
                  );

                return buttonList;
              },
            ),
          ),
        );
    } else {
      displayButtonList = buttonList;
    }

    return displayButtonList;
  }

  void onHideTimerRestartNotify() {
    stopCountdownHideBar();
    countdownToHideBar();
  }

  void onVisibilityNotifierChanged() {
    if (widget.visibilityNotifier.value) {
      countdownToHideBar();
    } else {
      stopCountdownHideBar();
    }
  }

  void countdownToHideBar() {
    if (!widget.config.bottomMenuBar.hideAutomatically) {
      return;
    }

    hideTimerOfMenuBar?.cancel();
    hideTimerOfMenuBar = Timer(Duration(seconds: widget.autoHideSeconds), () {
      widget.visibilityNotifier.value = false;
    });
  }

  void stopCountdownHideBar() {
    hideTimerOfMenuBar?.cancel();
  }

  Widget buttonWrapper({required Widget child}) {
    return SizedBox(
      width: widget.buttonSize.width,
      height: widget.buttonSize.height,
      child: child,
    );
  }

  List<Widget> getDefaultButtons(
    BuildContext context, {
    bool Function()? cameraDefaultValueFunc,
    bool Function()? microphoneDefaultValueFunc,
    bool Function()? speakerDefaultValueFunc,
  }) {
    if (widget.config.bottomMenuBar.buttons.isEmpty) {
      return [];
    }

    return widget.config.bottomMenuBar.buttons
        .map(
          (buttonName) => buttonWrapper(
            child: generateDefaultButtonsByEnum(
              context,
              buttonName,
              cameraDefaultValueFunc: cameraDefaultValueFunc,
              microphoneDefaultValueFunc: microphoneDefaultValueFunc,
              speakerDefaultValueFunc: speakerDefaultValueFunc,
            ),
          ),
        )
        .toList();
  }

  Widget generateDefaultButtonsByEnum(
    BuildContext context,
    ZegoCallMenuBarButtonName buttonName, {
    bool Function()? cameraDefaultValueFunc,
    bool Function()? microphoneDefaultValueFunc,
    bool Function()? speakerDefaultValueFunc,
  }) {
    final buttonSize = Size(96.zR, 96.zR);
    final iconSize = Size(56.zR, 56.zR);

    switch (buttonName) {
      case ZegoCallMenuBarButtonName.toggleMicrophoneButton:
        return ValueListenableBuilder<bool>(
          valueListenable: ZegoUIKit().getMicrophoneStateNotifier(
            ZegoUIKit().getLocalUser().id,
          ),
          builder: (context, micIsOn, _) {
            return GestureDetector(
              onTap: () => ZegoUIKit().turnMicrophoneOn(!micIsOn),
              child: CallActionButon(
                icon: micIsOn ? Icons.mic_none_outlined : Icons.mic_off_outlined,
                iconType: IconType.callActions,
              ),
            );
          },
        );
      case ZegoCallMenuBarButtonName.switchAudioOutputButton:
        return ValueListenableBuilder<ZegoUIKitAudioRoute>(
          valueListenable: ZegoUIKit().getAudioOutputDeviceNotifier(
            ZegoUIKit().getLocalUser().id,
          ),
          builder: (context, route, _) {
            final speakerIsOn = route == ZegoUIKitAudioRoute.speaker;
            return GestureDetector(
              onTap: () => ZegoUIKit().setAudioOutputToSpeaker(!speakerIsOn),
              child: CallActionButon(
                icon: speakerIsOn
                    ? Icons.volume_up_outlined
                    : Icons.volume_off_outlined,
                iconType: IconType.callActions,
              ),
            );
          },
        );
      case ZegoCallMenuBarButtonName.toggleCameraButton:
        return ZegoToggleCameraButton(
          buttonSize: buttonSize,
          iconSize: iconSize,
          defaultOn: cameraDefaultValueFunc?.call() ?? widget.config.turnOnCameraWhenJoining,
        );
      case ZegoCallMenuBarButtonName.switchCameraButton:
        return ZegoSwitchCameraButton(
          buttonSize: buttonSize,
          iconSize: iconSize,
          defaultUseFrontFacingCamera:
              ZegoUIKit().getUseFrontFacingCameraStateNotifier(ZegoUIKit().getLocalUser().id).value,
        );
      case ZegoCallMenuBarButtonName.hangUpButton:
        return ValueListenableBuilder<bool>(
          valueListenable: hangupButtonClickableNotifier,
          builder: (context, isClickable, _) {
            return GestureDetector(
              onTap: !isClickable
                  ? null
                  : () async {
                      /// prevent controller's hangUp function call after leave button click
                      widget.isHangUpRequestingNotifier?.value = true;

                      final hangUpConfirmationEvent =
                          ZegoCallHangUpConfirmationEvent(context: context);
                      Future<bool> defaultConfirmation() async {
                        return widget.defaultHangUpConfirmationAction(
                            hangUpConfirmationEvent);
                      }

                      var canHangUp = true;
                      if (widget.events.onHangUpConfirmation != null) {
                        canHangUp = await widget.events.onHangUpConfirmation
                                ?.call(
                                  hangUpConfirmationEvent,
                                  defaultConfirmation,
                                ) ??
                            true;
                      } else {
                        canHangUp = await defaultConfirmation.call();
                      }
                      if (!canHangUp) {
                        /// restore controller's leave status
                        widget.isHangUpRequestingNotifier?.value = false;
                        return;
                      }

                      ZegoLoggerService.logInfo(
                        'restore mini state by hang up',
                        tag: 'call',
                        subTag: 'bottom bar',
                      );
                      ZegoCallMiniOverlayMachine().changeState(
                        ZegoCallMiniOverlayPageState.idle,
                      );

                      await ZegoUIKitPrebuiltCallController()
                          .pip
                          .cancelBackground();

                      final callEndEvent = ZegoCallEndEvent(
                        callID: widget.minimizeData.callID,
                        reason: ZegoCallEndReason.localHangUp,
                        isFromMinimizing:
                            ZegoCallMiniOverlayPageState.inCallMinimized ==
                                ZegoUIKitPrebuiltCallController().minimize.state,
                        invitationData: ZegoUIKitPrebuiltCallInvitationService()
                            .private
                            .currentCallInvitationData,
                      );
                      defaultEndAction() {
                        widget.defaultEndAction(callEndEvent);
                      }

                      if (widget.events.onCallEnd != null) {
                        widget.events.onCallEnd!
                            .call(callEndEvent, defaultEndAction);
                      } else {
                        defaultEndAction.call();
                      }

                      /// restore controller's leave status
                      widget.isHangUpRequestingNotifier?.value = false;
                    },
              child: Opacity(
                opacity: isClickable ? 1.0 : 0.5,
                child: const CallActionButon(
                  icon: Icons.call_end,
                  iconType: IconType.endCall,
                ),
              ),
            );
          },
        );
      case ZegoCallMenuBarButtonName.showMemberListButton:
        return ZegoCallMemberListButton(
          config: widget.config.memberList,
          avatarBuilder: widget.config.avatarBuilder,
          buttonSize: buttonSize,
          iconSize: iconSize,
        );
      case ZegoCallMenuBarButtonName.toggleScreenSharingButton:
        return ZegoScreenSharingToggleButton(
          buttonSize: buttonSize,
          iconSize: iconSize,
          onPressed: (isScreenSharing) {},
        );
      case ZegoCallMenuBarButtonName.minimizingButton:
        return ZegoCallMinimizingButton(
          rootNavigator: widget.config.rootNavigator,
        );
      case ZegoCallMenuBarButtonName.pipButton:
        return ZegoCallPIPButton(
          aspectWidth: widget.config.pip.aspectWidth,
          aspectHeight: widget.config.pip.aspectHeight,
        );
      case ZegoCallMenuBarButtonName.beautyEffectButton:
        return ZegoCallBeautyEffectButton(
          buttonSize: buttonSize,
          iconSize: iconSize,
          rootNavigator: widget.config.rootNavigator,
        );
      case ZegoCallMenuBarButtonName.chatButton:
        return ZegoCallInRoomMessageButton(
          buttonSize: buttonSize,
          iconSize: iconSize,
          avatarBuilder: widget.config.avatarBuilder,
          itemBuilder: widget.config.chatView.itemBuilder,
          viewVisibleNotifier: widget.chatViewVisibleNotifier,
          popUpManager: widget.popUpManager,
        );
      case ZegoCallMenuBarButtonName.soundEffectButton:
        return ZegoCallSoundEffectButton(
          effectConfig: widget.config.audioEffect,
          translationText: widget.config.translationText,
          voiceChangeEffect: widget.config.audioEffect.voiceChangeEffect,
          reverbEffect: widget.config.audioEffect.reverbEffect,
          buttonSize: buttonSize,
          iconSize: iconSize,
          rootNavigator: widget.config.rootNavigator,
          popUpManager: widget.popUpManager,
        );
    }
  }

  void oHangUpRequestingChanged() {
    hangupButtonClickableNotifier.value = !(widget.isHangUpRequestingNotifier?.value ?? false);
  }
}
