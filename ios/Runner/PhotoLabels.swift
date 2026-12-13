import CoreML
import Flutter
import UIKit
import Vision

/// Suggests what is in a photo with Apple's on-device image classifier, for
/// naming a new item. Answers on the "stashly/photo_labels" channel with
/// [{label, confidence}]; any problem just answers with no labels.
enum PhotoLabels {
  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "stashly/photo_labels", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "label" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let args = call.arguments as? [String: Any],
            let path = args["path"] as? String else {
        result([])
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let labels = classify(path: path)
        DispatchQueue.main.async { result(labels) }
      }
    }
  }

  private static func classify(path: String) -> [[String: Any]] {
    guard let image = UIImage(contentsOfFile: path), let cgImage = image.cgImage else {
      return []
    }
    let request = VNClassifyImageRequest()
    #if targetEnvironment(simulator)
      // The simulator has no Neural Engine; run the model on the CPU so the
      // channel can be exercised there. Its labels are not representative;
      // judge suggestions on a real iPhone.
      if #available(iOS 17.0, *) {
        let cpu = MLComputeDevice.allComputeDevices.first {
          if case .cpu = $0 { return true }
          return false
        }
        if let cpu { request.setComputeDevice(cpu, for: .main) }
      } else {
        request.usesCPUOnly = true
      }
    #endif
    let handler = VNImageRequestHandler(
      cgImage: cgImage,
      orientation: CGImagePropertyOrientation(image.imageOrientation),
      options: [:]
    )
    do {
      try handler.perform([request])
    } catch {
      #if DEBUG
        print("PhotoLabels: \(error)")
      #endif
      return []
    }
    // Keep labels Apple considers reliable at this level, best first.
    return (request.results ?? [])
      .filter { $0.confidence > 0.3 && $0.hasMinimumPrecision(0.1, forRecall: 0.8) }
      .sorted { $0.confidence > $1.confidence }
      .prefix(8)
      .map { ["label": $0.identifier, "confidence": Double($0.confidence)] }
  }
}

private extension CGImagePropertyOrientation {
  init(_ orientation: UIImage.Orientation) {
    switch orientation {
    case .up: self = .up
    case .upMirrored: self = .upMirrored
    case .down: self = .down
    case .downMirrored: self = .downMirrored
    case .left: self = .left
    case .leftMirrored: self = .leftMirrored
    case .right: self = .right
    case .rightMirrored: self = .rightMirrored
    @unknown default: self = .up
    }
  }
}
