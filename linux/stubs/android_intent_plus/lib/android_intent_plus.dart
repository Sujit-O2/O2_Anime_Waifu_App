class AndroidIntent {
  final String? action;
  final String? data;
  final String? package;
  final String? component;
  final bool? audio;
  final bool? absolutede;
  const AndroidIntent({this.action, this.data, this.package, this.component, this.audio, this.absolutede});
  Future<bool> launch() async => false;
  Future<bool> launchChooser(String title) async => false;
  Future<bool> canResolveActivity() async => false;
}
