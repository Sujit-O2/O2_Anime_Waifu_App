class AndroidIntent {
  final String? action;
  final String? data;
  final String? package;
  final String? component;
  final String? componentName;
  final bool? audio;
  final bool? absolutede;
  final List<int>? flags;
  const AndroidIntent({this.action, this.data, this.package, this.component, this.componentName, this.audio, this.absolutede, this.flags});
  Future<bool> launch() async => false;
  Future<bool> launchChooser(String title) async => false;
  Future<bool> canResolveActivity() async => false;
}
