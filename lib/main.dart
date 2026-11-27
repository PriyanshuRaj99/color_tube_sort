import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity_ads_plugin/unity_ads_plugin.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Color Tube Sort',
      home: GamePage(),
    ),
  );
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  late final WebViewController _controller;

  // Replace YOUR_ANDROID_GAME_ID with your Unity Dashboard Android Game ID
  static const String _gameId = String.fromEnvironment(
    'UNITY_GAME_ID',
    defaultValue: 'YOUR_ANDROID_GAME_ID',
  );

  // Set to false once you have verified test ads and want live Unity Ads
  static const bool _testMode = true;

  bool _adsReady = false;

  @override
  void initState() {
    super.initState();
    _initUnityAds();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF070B16))
      ..addJavaScriptChannel(
        'UnityAdsBridge',
        onMessageReceived: (JavaScriptMessage msg) {
          String type = 'interstitial';
          try {
            final decoded = jsonDecode(msg.message);
            if (decoded is Map && decoded['type'] != null) {
              type = decoded['type'].toString();
            }
          } catch (_) {
            type = msg.message;
          }
          final placement =
              type == 'reward' ? 'Rewarded_Android' : 'Interstitial_Android';
          _showUnityAd(placement);
        },
      )
      ..loadFlutterAsset('assets/color_tube_sort.html');
  }

  void _initUnityAds() {
    if (_gameId == 'YOUR_ANDROID_GAME_ID' || _gameId.isEmpty) {
      return;
    }
    UnityAds.init(
      gameId: _gameId,
      testMode: _testMode,
      onComplete: () {
        _adsReady = true;
        UnityAds.load(placementId: 'Interstitial_Android');
        UnityAds.load(placementId: 'Rewarded_Android');
      },
      onFailed: (error, message) {
        _adsReady = false;
      },
    );
  }

  void _showUnityAd(String placementId) {
    if (!_adsReady) {
      _controller.runJavaScript('window.onUnityAdComplete(true);');
      return;
    }

    UnityAds.showVideoAd(
      placementId: placementId,
      onComplete: (id) {
        _controller.runJavaScript('window.onUnityAdComplete(true);');
        UnityAds.load(placementId: id);
      },
      onSkipped: (id) {
        _controller.runJavaScript('window.onUnityAdComplete(false);');
        UnityAds.load(placementId: id);
      },
      onFailed: (id, err, msg) {
        _controller.runJavaScript('window.onUnityAdComplete(true);');
        UnityAds.load(placementId: id);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070B16),
      body: SafeArea(
        child: WebViewWidget(controller: _controller),
      ),
    );
  }
}
