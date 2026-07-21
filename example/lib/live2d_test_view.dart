import 'package:flutter/material.dart';
import 'package:flutter_live2d_ffi/live2d.dart';
import 'package:flutter_live2d_ffi/utils/live2d_utils.dart';

class Live2DTestView extends StatefulWidget {
  const Live2DTestView({super.key});

  @override
  State<StatefulWidget> createState() => _Live2DTestViewState();
}

class _Live2DTestViewState extends State<Live2DTestView> {
  final c = Live2DController();
  String _currentBackground = 'bg_haru.jpg';

  Widget _buildStatusMessage(String statusName, Live2DRx<String> message) {
    return ValueListenableBuilder<String?>(
      valueListenable: message,
      builder: (context, value, child) {
        return Row(
          children: [
            SizedBox(
              width: 120,
              child: Text(statusName,
                  style: const TextStyle(color: Colors.white54)),
            ),
            const SizedBox(width: 30),
            Expanded(
              child: Text(value ?? '',
                  style: const TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildButton(IconData icon, VoidCallback onPressed) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black54,
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 40),
        onPressed: onPressed,
      ),
    );
  }

  void _updateView() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(
                alignment: Alignment.bottomRight,
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/images/$_currentBackground'),
                    fit: BoxFit.cover,
                  ),
                ),
                padding: EdgeInsets.all(10),
              ),
              Live2DView.samples(
                controller: c,
                onLoadComplete: () => _updateView(),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                left: 14,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildButton(
                          Icons.man,
                          () => c.startRandomMotion(
                              motionGroup: 'Idle', priority: 5)),
                      const SizedBox(height: 10),
                      _buildButton(
                          Icons.touch_app,
                          () => c.startRandomMotion(
                              motionGroup: 'TapBody', priority: 5)),
                      const SizedBox(height: 10),
                      _buildButton(
                          Icons.emoji_emotions, () => c.setRandomExpression()),
                    ],
                  ),
                ),
              ),
              Text(
                'Background Art: みんちりえ(https://min-chi.material.jp/)',
                style: TextStyle(color: Colors.black, fontSize: 10),
                textAlign: TextAlign.right,
              ),
            ],
          ),
        ),
        Container(
          height: 220,
          color: Colors.indigo[900],
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStatusMessage("Error Message", Live2D.errorMessage),
              const SizedBox(height: 20),
              Wrap(
                  spacing: 10,
                  children: c.modelList.map((model) {
                    return ElevatedButton(
                      onPressed: () {
                        c.setModelIndex(modelIndex: model.index);
                        _currentBackground =
                            'bg_${model.name.toLowerCase()}.jpg';
                        setState(() {});
                      },
                      child: Text(model.name),
                    );
                  }).toList()),
            ],
          ),
        )
      ],
    );
  }
}
