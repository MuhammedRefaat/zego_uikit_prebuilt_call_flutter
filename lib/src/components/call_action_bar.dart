import 'package:flutter/material.dart';
import 'package:zego_uikit/zego_uikit.dart';

import 'call_action_button.dart';

class CallActionsBar extends StatelessWidget {
  final Function()? onEndCall;
  final Function(bool newstatus)? onMicStatusChange;
  final Function(bool newstatus)? onSpeakerStatusChange;

  const CallActionsBar({
    super.key,
    this.onEndCall,
    this.onMicStatusChange,
    this.onSpeakerStatusChange,
  });

  @override
  Widget build(BuildContext context) {
    final localUserId = ZegoUIKit().getLocalUser().id;

    return Container(
      width: MediaQuery.of(context).size.width * 0.75,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(50)),
        color: Colors.white.withValues(alpha: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          /// MIC ///
          if (onMicStatusChange != null)
            ValueListenableBuilder<bool>(
              valueListenable:
                  ZegoUIKit().getMicrophoneStateNotifier(localUserId),
              builder: (context, micIsOn, _) {
                return _actionButtonForCall(
                  micIsOn ? Icons.mic_none_outlined : Icons.mic_off_outlined,
                  () => onMicStatusChange!(!micIsOn),
                  IconType.callActions,
                );
              },
            ),

          /// END CALL ///
          if (onEndCall != null)
            _actionButtonForCall(
              Icons.call_end,
              () => onEndCall!(),
              IconType.endCall,
            ),

          /// SPEAKER ///
          if (onSpeakerStatusChange != null)
            ValueListenableBuilder<ZegoUIKitAudioRoute>(
              valueListenable:
                  ZegoUIKit().getAudioOutputDeviceNotifier(localUserId),
              builder: (context, route, _) {
                final speakerIsOn = route == ZegoUIKitAudioRoute.speaker;
                return _actionButtonForCall(
                  speakerIsOn
                      ? Icons.volume_up_outlined
                      : Icons.volume_off_outlined,
                  () => onSpeakerStatusChange!(!speakerIsOn),
                  IconType.callActions,
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _actionButtonForCall(
      IconData icon, VoidCallback action, IconType iconType) {
    return InkWell(
      onTap: action,
      child: CallActionButon(icon: icon, iconType: iconType),
    );
  }
}

enum IconType {
  endCall,
  callActions,
}
