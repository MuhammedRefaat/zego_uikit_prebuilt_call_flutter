import 'package:flutter/material.dart';
import 'call_action_bar.dart';

class CallActionButon extends StatelessWidget {
  final IconType iconType;
  final IconData icon;

  const CallActionButon({
    super.key,
    required this.iconType,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: iconType == IconType.endCall ? Color(0xFFF23030) : Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Color(0x1A000000), // Optional shadow
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        icon,
        color: iconType == IconType.endCall ? Colors.white : Color(0xFF535353),
        size: 24,
      ),
    );
  }
}
