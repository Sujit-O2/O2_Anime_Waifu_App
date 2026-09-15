import 'dart:async';
import 'package:flutter/widgets.dart';

enum DetectionSpeed { normal, noDuplicates, unrestricted }
enum CameraFacing { front, back, external }
enum BarcodeFormat { unknown, qrCode, ean13, ean8, code128, code39, upcA, upcE, dataMatrix, aztec, pdf417, itf, codabar }

class MobileScannerController {
  DetectionSpeed detectionSpeed;
  CameraFacing facing;
  TorchState? torchState;
  final void Function(BarcodeCapture)? onDetect;
  MobileScannerController({this.detectionSpeed = DetectionSpeed.normal, this.facing = CameraFacing.back, this.torchState, this.onDetect});
  Future<void> start() async {}
  Future<void> stop() async {}
  Future<void> dispose() async {}
  Future<void> toggleTorch() async {}
  Future<void> switchCamera() async {}
  bool get isRunning => false;
}
class MobileScanner extends StatelessWidget {
  final Function(BarcodeCapture)? onDetect;
  final MobileScannerController? controller;
  final BoxFit? fit;
  final Widget? placeholderBuilder;
  final Widget? errorBuilder;
  const MobileScanner({super.key, this.onDetect, this.controller, this.fit, this.placeholderBuilder, this.errorBuilder});
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
class BarcodeCapture {
  final List<Barcode> barcodes;
  const BarcodeCapture({this.barcodes = const []});
}
class Barcode {
  final String? rawValue;
  final BarcodeFormat format;
  const Barcode({this.rawValue, this.format = BarcodeFormat.unknown});
}
class TorchState { final bool isOn; const TorchState({this.isOn = false}); }
