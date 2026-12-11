import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

const String brandMarkAsset = 'assets/lottie/easyride_mark.json';

const double brandMarkCanvasSize = 288;

const Color brandSplashBackground = Color(0xFFFFFFFF);

Future<LottieComposition?> loadBrandMark() async {
  try {
    return await AssetLottie(brandMarkAsset).load();
  } on Object {
    return null;
  }
}

extension BrandMarkSegments on LottieComposition {
  double get rideStart => _start('ride', 0);

  double get idleEnd => _end('idle', 1);

  double get exitPoint => _start('exit', 1);

  double _start(String name, double fallback) =>
      (getMarker(name)?.start ?? fallback).clamp(0, 1);

  double _end(String name, double fallback) =>
      (getMarker(name)?.end ?? fallback).clamp(0, 1);
}
