import 'dart:typed_data';

class OnnxRuntime {
  Future<OrtSession> createSession(String modelPath, {OrtSessionOptions? options}) async {
    throw UnsupportedError('ONNX Runtime not available on Linux');
  }

  Future<OrtSession> createSessionFromAsset(String assetKey, {OrtSessionOptions? options}) async {
    throw UnsupportedError('ONNX Runtime not available on Linux');
  }

  Future<List<OrtProvider>> getAvailableProviders() async => [];
  Future<String?> getPlatformVersion() async => 'linux-stub';
}

class OrtSession {
  final String id;
  final List<String> inputNames;
  final List<String> outputNames;

  OrtSession._({required this.id, required this.inputNames, required this.outputNames});

  factory OrtSession.fromMap(Map<String, dynamic> map) {
    return OrtSession._(
      id: map['sessionId'] as String? ?? '',
      inputNames: List<String>.from(map['inputNames'] ?? []),
      outputNames: List<String>.from(map['outputNames'] ?? []),
    );
  }

  Future<Map<String, OrtValue>> run(Map<String, OrtValue> inputs, {OrtRunOptions? options}) async => {};
  Future<void> close() async {}
  Future<OrtModelMetadata> getMetadata() async => OrtModelMetadata(producerName: '', graphName: '', domain: '', description: '', version: 0, customMetadataMap: {});
  Future<List<Map<String, dynamic>>> getInputInfo() async => [];
  Future<List<Map<String, dynamic>>> getOutputInfo() async => [];
}

class OrtSessionOptions {
  final int? intraOpNumThreads;
  final int? interOpNumThreads;
  final List<OrtProvider>? providers;
  final bool? useArena;
  final int? deviceId;

  OrtSessionOptions({this.intraOpNumThreads, this.interOpNumThreads, this.providers, this.useArena, this.deviceId});

  Map<String, dynamic> toMap() => {};
}

class OrtRunOptions {
  final int? logSeverityLevel;
  final int? logVerbosityLevel;
  final bool? terminate;

  OrtRunOptions({this.logSeverityLevel, this.logVerbosityLevel, this.terminate});

  Map<String, dynamic> toMap() => {};
}

enum OrtDataType {
  float32, float16, int32, int64, int16, int8, uint8, uint16, uint32, uint64, bool,
  string, complex64, complex128, bfloat16,
}

class OrtValue {
  final String id;
  final OrtDataType dataType;
  final List<int> shape;

  OrtValue._({required this.id, required this.dataType, required this.shape});

  factory OrtValue.fromMap(Map<String, dynamic> map) {
    return OrtValue._(
      id: map['valueId'] as String? ?? '',
      dataType: OrtDataType.float32,
      shape: List<int>.from(map['shape'] ?? []),
    );
  }

  static Future<OrtValue> fromList(dynamic data, List<int> shape) async {
    return OrtValue._(id: '', dataType: OrtDataType.float32, shape: shape);
  }

  Future<List<dynamic>> asList() async => [];
  Future<List<dynamic>> asFlattenedList() async => [];
  Future<void> dispose() async {}
}

enum OrtProvider {
  ACL, ARM_NN, AZURE, CORE_ML, CPU, CUDA, DIRECT_ML, DNNL, NNAPI,
  OPEN_VINO, QNN, ROCM, TENSOR_RT, XNNPACK, WEB_ASSEMBLY, WEB_GL, WEB_GPU, WEB_NN,
}

class OrtModelMetadata {
  final String producerName;
  final String graphName;
  final String domain;
  final String description;
  final int version;
  final Map<String, String> customMetadataMap;

  OrtModelMetadata({
    required this.producerName,
    required this.graphName,
    required this.domain,
    required this.description,
    required this.version,
    required this.customMetadataMap,
  });

  factory OrtModelMetadata.fromMap(Map<String, dynamic> map) {
    return OrtModelMetadata(
      producerName: '', graphName: '', domain: '', description: '', version: 0, customMetadataMap: {},
    );
  }
}
