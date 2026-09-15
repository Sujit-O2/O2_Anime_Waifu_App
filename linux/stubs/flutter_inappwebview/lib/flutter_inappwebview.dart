import 'dart:async';
import 'package:flutter/widgets.dart';

class InAppWebView extends StatelessWidget {
  final InAppWebViewInitialSettings? initialSettings;
  final URLRequest? initialUrlRequest;
  final void Function(InAppWebViewController)? onWebViewCreated;
  final void Function(InAppWebViewController, String)? onLoadStart;
  final void Function(InAppWebViewController, String)? onLoadStop;
  final void Function(InAppWebViewController, int, String)? onReceivedError;
  final void Function(InAppWebViewController, String)? onTitleChanged;
  final void Function(InAppWebViewController, int)? onProgressChanged;
  final Future<dynamic> Function(InAppWebViewController, dynamic)? shouldOverrideUrlLoading;
  final Future<dynamic> Function(InAppWebViewController, dynamic)? onReceivedServerTrustAuthRequest;
  final Future<bool> Function(InAppWebViewController, dynamic)? onCreateWindow;
  const InAppWebView({super.key, this.initialSettings, this.initialUrlRequest, this.onWebViewCreated, this.onLoadStart, this.onLoadStop, this.onReceivedError, this.onTitleChanged, this.onProgressChanged, this.shouldOverrideUrlLoading, this.onReceivedServerTrustAuthRequest, this.onCreateWindow});
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class InAppWebViewInitialSettings {
  final bool? javaScriptEnabled;
  final bool? javaScriptCanOpenWindowsAutomatically;
  final bool? mediaPlaybackRequiresUserGesture;
  const InAppWebViewInitialSettings({this.javaScriptEnabled, this.javaScriptCanOpenWindowsAutomatically, this.mediaPlaybackRequiresUserGesture});
}

class InAppWebViewSettings extends InAppWebViewInitialSettings {
  final bool? useWideViewPort;
  final bool? loadWithOverviewMode;
  final bool? verticalScrollBarEnabled;
  final bool? horizontalScrollBarEnabled;
  final MixedContentMode? mixedContentMode;
  final bool? transparentBackground;
  final bool? supportZoom;
  final bool? builtInZoomControls;
  final bool? displayZoomControls;
  final bool? allowFileAccess;
  final bool? allowUniversalAccessFromFileURLs;
  final bool? allowFileAccessFromFileURLs;
  final bool? domStorageEnabled;
  final bool? databaseEnabled;
  final bool? cacheEnabled;
  final bool? incognitoMode;
  final String? userAgent;
  final bool? useHybridComposition;
  final bool? allowsInlineMediaPlayback;
  final bool? useShouldOverrideUrlLoading;
  final bool? supportMultipleWindows;
  final bool? hardwareAcceleration;
  const InAppWebViewSettings({
    this.useWideViewPort, this.loadWithOverviewMode, this.verticalScrollBarEnabled,
    this.horizontalScrollBarEnabled, this.mixedContentMode, this.transparentBackground,
    this.supportZoom, this.builtInZoomControls, this.displayZoomControls,
    this.allowFileAccess, this.allowUniversalAccessFromFileURLs, this.allowFileAccessFromFileURLs,
    this.domStorageEnabled, this.databaseEnabled, this.cacheEnabled, this.incognitoMode, this.userAgent, this.useHybridComposition, this.allowsInlineMediaPlayback, this.useShouldOverrideUrlLoading, this.supportMultipleWindows, this.hardwareAcceleration,
    bool? javaScriptEnabled, bool? javaScriptCanOpenWindowsAutomatically, bool? mediaPlaybackRequiresUserGesture,
  }) : super(javaScriptEnabled: javaScriptEnabled, javaScriptCanOpenWindowsAutomatically: javaScriptCanOpenWindowsAutomatically, mediaPlaybackRequiresUserGesture: mediaPlaybackRequiresUserGesture);
}

enum MixedContentMode { MIXED_CONTENT_ALWAYS_ALLOW, MIXED_CONTENT_NEVER_ALLOW, MIXED_CONTENT_COMPATIBILITY_MODE }
enum NavigationActionPolicy { ALLOW, CANCEL, DOWNLOAD, IN_NEW_OTHER_APPLICATION }
enum ServerTrustAuthResponseAction { PROCEED, CANCEL }

class ServerTrustAuthResponse {
  final ServerTrustAuthResponseAction action;
  const ServerTrustAuthResponse({required this.action});
}

class URLRequest {
  final dynamic url;
  final String? method;
  final Map<String, String>? headers;
  final String? body;
  const URLRequest({this.url, this.method, this.headers, this.body});
}

class WebUri {
  final String uri;
  const WebUri(this.uri);
  Uri toUri() => Uri.parse(uri);
  @override
  String toString() => uri;
}

class InAppWebViewController {
  Future<void> loadUrl({required URLRequest urlRequest}) async {}
  Future<void> loadFlutterAsset(String key) async {}
  Future<void> loadHtmlString(String html, {String? baseUrl}) async {}
  Future<String?> getUrl() async => null;
  Future<void> goBack() async {}
  Future<void> goForward() async {}
  Future<void> reload() async {}
  Future<bool> canGoBack() async => false;
  Future<bool> canGoForward() async => false;
  Future<void> stopLoading() async {}
  Future<String?> evaluateJavascript({required String source}) async => null;
  Future<void> injectJavascriptFileFromUrl({required Uri url}) async {}
  Future<void> injectCSS({required String css}) async {}
  Future<void> scrollTo(int x, int y) async {}
}
