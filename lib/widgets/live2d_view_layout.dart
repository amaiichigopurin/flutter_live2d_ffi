import 'package:flutter/material.dart';
import 'package:flutter_live2d_ffi/live2d.dart';

class Live2DViewLayout extends StatelessWidget {
  final Widget child;

  const Live2DViewLayout({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: AspectRatio(
            aspectRatio: Live2D.deviceAspectRatio,
            child: child,
          ),
        ),
      ],
    );
  }
}
