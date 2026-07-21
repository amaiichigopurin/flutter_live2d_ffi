import 'package:flutter/material.dart';
import 'package:flutter_live2d_ffi/live2d.dart';

import 'live2d_test_view.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _switched = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Flutter Live2D FFI Plugin Example'),
          foregroundColor: Colors.white,
          backgroundColor: Colors.indigo[900],
          actions: [
            Switch(
              value: _switched,
              onChanged: (value) {
                setState(() {
                  _switched = value;
                });
              },
            ),
          ],
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (_switched) ...[
              Container(
                color: Colors.indigo[900],
                child: Live2DView.single(model: Live2DSamples.haru),
              ),
            ] else ...[
              const Live2DTestView(),
            ],
          ],
        ),
      ),
    );
  }
}
