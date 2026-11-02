import 'dart:async';
import 'dart:ui';

import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/services/companion/autonomous_companion_engine.dart';
import 'package:anime_waifu/services/vrm/vrm_companion_service.dart';
import 'package:anime_waifu/models/companion/companion_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

class VrmCompanionOverlay extends StatefulWidget {
  const VrmCompanionOverlay({super.key});

  @override
  State<VrmCompanionOverlay> createState() => _VrmCompanionOverlayState();
}

class _VrmCompanionOverlayState extends State<VrmCompanionOverlay> with WidgetsBindingObserver {
  Offset _pos = const Offset(20, 100);
  bool _expanded = false;
  bool _loading = false;
  String? _uri;
  String? _error;
  bool _initializedPosition = false;
  int _retryCount = 0;
  static const int _maxRetries = 3;
  
  InAppWebViewController? _webViewController;
  bool _isLowEndDevice = false;
  double _dragStartY = 0;
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _webViewController?.dispose();
    _webViewController = null;
    _retryCount = 0;
    super.dispose();
  }
  
  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (mounted) {
      setState(() {});
    }
  }
  
  void _detectDevicePerformance() {
    final size = MediaQuery.maybeOf(context)?.size;
    if (size == null) {
      _isLowEndDevice = false;
      return;
    }
    final totalPixels = size.width * size.height;
    final pixelRatio = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 1.0;
    final logicalPixels = totalPixels * pixelRatio;
    _isLowEndDevice = logicalPixels < 2.5e6;
  }

  Future<void> _ensureLoaded() async {
    if (_uri != null || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final uri = await VrmCompanionService.instance.getVrmFileUri();
      if (!mounted) return;
      if (uri == null) {
        setState(() {
          _loading = false;
          _error = 'VRM model file not found. Please reinstall the app.';
        });
        return;
      }
      setState(() {
        _uri = uri;
        _loading = false;
        _retryCount = 0;
      });
    } catch (e) {
      if (!mounted) return;
      _retryCount++;
      if (_retryCount >= _maxRetries) {
        setState(() {
          _loading = false;
          _error = 'Failed to load VRM model. Please try again.';
        });
      } else {
        setState(() {
          _loading = true;
          _error = null;
        });
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) unawaited(_ensureLoaded());
      }
    }
  }

  void _retryLoad() {
    setState(() {
      _uri = null;
      _error = null;
      _loading = false;
      _retryCount = 0;
    });
    if (_expanded) {
      _ensureLoaded();
    }
  }

  void _toggleExpanded() {
    setState(() => _expanded = !_expanded);
    if (_expanded) {
      if (_uri == null && !_loading && _error == null) {
        _ensureLoaded();
      }
    }
  }

  String _sceneHtml(String modelUri, {bool lowPerformance = false}) =>
      '''
<!doctype html><html><head><meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">
<style>html,body,#scene{width:100%;height:100%;margin:0;overflow:hidden;background:transparent}canvas{display:block}</style>
<script type="importmap">{"imports":{"three":"https://esm.sh/three@0.160.0","three/addons/":"https://esm.sh/three@0.160.0/examples/jsm/","@pixiv/three-vrm":"https://esm.sh/@pixiv/three-vrm@2.1.0?external=three"}}</script>
</head><body><div id="scene"></div>
<div id="error" style="display:none;position:absolute;top:0;left:0;right:0;bottom:0;background:rgba(0,0,0,0.8);color:white;align-items:center;justify-content:center;font-family:Arial,sans-serif;">
  <div style="text-align:center;padding:20px;">
    <h3 id="error-title" style="margin:0 0 10px 0;color:#ff6b9d;">Error</h3>
    <p id="error-msg" style="margin:0;color:#ccc;"></p>
    <button id="retry-btn" onclick="window.location.reload()" style="margin-top:15px;padding:10px 20px;background:#ff2d6f;border:none;border-radius:20px;color:white;cursor:pointer;font-size:14px;">Retry</button>
  </div>
</div>
<script>
// Check WebGL support first
function checkWebGL() {
  try {
    const canvas = document.createElement('canvas');
    const gl = canvas.getContext('webgl') || canvas.getContext('experimental-webgl');
    return !!gl;
  } catch (e) {
    return false;
  }
}

function checkOnline() {
  return navigator.onLine;
}

function showError(title, message) {
  const errorDiv = document.getElementById('error');
  const titleEl = document.getElementById('error-title');
  const msgEl = document.getElementById('error-msg');
  titleEl.textContent = title;
  msgEl.textContent = message;
  errorDiv.style.display = 'flex';
  window.vrmError = title + ': ' + message;
}

if (!checkWebGL()) {
  showError('Not Supported', 'WebGL is not available on this device');
} else if (!checkOnline()) {
  showError('Offline', 'Internet connection required for 3D renderer. Please connect and refresh.');
} else {
  // WebGL is available, load Three.js
  document.getElementById('error').style.display = 'none';
}</script>
<script type="module">
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { VRMLoaderPlugin, VRMUtils } from '@pixiv/three-vrm';
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(45, innerWidth/innerHeight, 0.1, 100);
camera.position.set(0, 1.4, 2.5);
const renderer = new THREE.WebGLRenderer({alpha:true, antialias:${lowPerformance ? 'false' : 'true'}, powerPreference:"${lowPerformance ? 'low-power' : 'high-performance'}"});
renderer.setPixelRatio(${lowPerformance ? '1' : 'Math.min(devicePixelRatio, 2)'}); 
renderer.setSize(innerWidth,innerHeight);
renderer.outputColorSpace=THREE.SRGBColorSpace;
renderer.setClearColor(0x000000, 0);
document.querySelector('#scene').appendChild(renderer.domElement);
const ambient = new THREE.AmbientLight(0xffffff, 0.8);
scene.add(ambient);
const key = new THREE.DirectionalLight(0xfff5eb, ${lowPerformance ? '1.0' : '1.5'});
key.position.set(1, 2, 3);
key.castShadow = ${lowPerformance ? 'false' : 'true'};
if (key.castShadow) {
  key.shadow.mapSize.width = ${lowPerformance ? '512' : '1024'};
  key.shadow.mapSize.height = ${lowPerformance ? '512' : '1024'};
}
scene.add(key);
const back = new THREE.DirectionalLight(0x80c0ff, ${lowPerformance ? '0.3' : '0.5'});
back.position.set(-1, -1, -1);
scene.add(back);
let vrm=null;
const loader=new GLTFLoader(); 
loader.register(parser=>new VRMLoaderPlugin(parser));
loader.load(${_jsString(modelUri)}, gltf=>{
  vrm=gltf.userData.vrm;
  VRMUtils.removeUnnecessaryVertices(gltf.scene);
  VRMUtils.removeUnnecessaryJoints(gltf.scene);
  scene.add(vrm.scene);
  vrm.scene.rotation.y=Math.PI;
  vrm.scene.traverse(function(node) {
    if (node.isMesh) {
      node.frustumCulled = false;
    }
  });
  window.vrmReady=true;
}, undefined, e=>{window.vrmError=String(e); showError('Loading Error', String(e))});
addEventListener('resize',()=>{camera.aspect=innerWidth/innerHeight;camera.updateProjectionMatrix();renderer.setSize(innerWidth,innerHeight)});
const clock=new THREE.Clock(); 
function animate(){requestAnimationFrame(animate); const dt=clock.getDelta(); if(vrm) vrm.update(dt); renderer.render(scene,camera)} 
animate();
</script></body></html>''';

  String _jsString(String value) =>
      "'${value.replaceAll('\\', '\\\\').replaceAll("'", "\\'")}'";

  Widget _buildModelView() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(
          color: LauncherColors.accent,
          strokeWidth: 2.5,
        ),
      );
    }
    if (_error != null || _uri == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: LauncherColors.red.withValues(alpha: 0.7),
                size: 32,
              ),
              const SizedBox(height: 12),
              Text(
                _error ?? 'VRM model unavailable',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: LauncherColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                label: 'Retry loading 3D model',
                child: ElevatedButton.icon(
                  onPressed: _retryLoad,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LauncherColors.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text(
                    'Retry',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return InAppWebView(
      key: ValueKey('$_uri $_isLowEndDevice'),
      initialData: InAppWebViewInitialData(
        data: _sceneHtml(_uri!, lowPerformance: _isLowEndDevice),
        baseUrl: WebUri('file:///'),
        encoding: 'utf-8',
      ),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        transparentBackground: true,
        supportZoom: false,
        verticalScrollBarEnabled: false,
        horizontalScrollBarEnabled: false,
        allowFileAccessFromFileURLs: true,
        allowUniversalAccessFromFileURLs: true,
        mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
        domStorageEnabled: true,
        databaseEnabled: true,
      ),
      onWebViewCreated: (controller) {
        _webViewController = controller;
      },
      onLoadStop: (controller, url) async {
        _webViewController = controller;
        try {
          await controller.evaluateJavascript(source: '''
            if (window.vrmReady) {
              true;
            } else if (window.vrmError) {
              throw new Error(window.vrmError);
            } else {
              throw new Error('Model failed to load');
            }
          ''');
        } catch (e) {
          if (mounted) {
            setState(() {
              _loading = false;
            });
          }
        }
      },
      onReceivedError: (controller, request, error) {
        _webViewController = controller;
        if (mounted) {
          setState(() {
            _error = error.description;
            _loading = false;
          });
        }
      },
      onConsoleMessage: (controller, consoleMessage) {
        _webViewController = controller;
        if (consoleMessage.messageLevel == ConsoleMessageLevel.ERROR) {
          if (mounted) {
            setState(() {
              _error = 'JavaScript error: ${consoleMessage.message}';
              _loading = false;
            });
          }
        }
      },
      androidOnPermissionRequest: (controller, origin, resources) async {
        _webViewController = controller;
        return PermissionRequestResponse(
          resources: resources,
          action: PermissionRequestResponseAction.GRANT,
        );
      },
      onReceivedHttpError: (controller, request, errorResponse) {
        _webViewController = controller;
        if (mounted) {
          setState(() {
            _error = 'HTTP error: ${errorResponse.statusCode}';
            _loading = false;
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    _detectDevicePerformance();
    final size = MediaQuery.sizeOf(context);
    final isSmallScreen = size.width < 360 || size.height < 640;
    final expandedWidth = isSmallScreen ? 240.0 : 280.0;
    final expandedHeight = isSmallScreen ? 320.0 : 380.0;
    final collapsedSize = isSmallScreen ? 52.0 : 56.0;
    
    final width = _expanded ? expandedWidth : collapsedSize;
    final height = _expanded ? expandedHeight : collapsedSize;
    
    if (!_initializedPosition) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_initializedPosition) {
          setState(() {
            _pos = Offset(size.width - width - 16, size.height - height - 16);
            _initializedPosition = true;
          });
        }
      });
    }
    
    final left = _pos.dx
        .clamp(0.0, (size.width - width).clamp(0.0, double.infinity))
        .toDouble();
    final top = _pos.dy
        .clamp(0.0, (size.height - height).clamp(0.0, double.infinity))
        .toDouble();

    return Positioned(
      left: left,
      top: top,
      child: Semantics(
        label: _expanded ? 'O2 Companion 3D Model' : 'O2 Companion',
        hint: _expanded ? 'Drag to move, swipe down to collapse' : 'Tap to expand',
        child: ListenableBuilder(
          listenable: AutonomousCompanionEngine.instance,
          builder: (context, _) {
            final isWorking =
                AutonomousCompanionEngine.instance.state.mode !=
                CompanionMode.idle;
            return GestureDetector(
              excludeFromSemantics: true,
            onPanStart: (details) {
              _dragStartY = details.globalPosition.dy;
            },
            onPanUpdate: (details) => setState(() {
              _pos = Offset(
                _pos.dx + details.delta.dx,
                _pos.dy + details.delta.dy,
              );
            }),
            onPanEnd: (details) {
              final dragDistance = _dragStartY - details.globalPosition.dy;
              if (_expanded && dragDistance > 50) {
                _toggleExpanded();
              }
            },
            onTap: _toggleExpanded,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_expanded ? 18 : 28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  width: width,
                  height: height,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(_expanded ? 18 : 28),
                    gradient: LinearGradient(
                      colors: [
                        LauncherColors.surfaceDark.withValues(alpha: 0.95),
                        LauncherColors.surface.withValues(alpha: 0.92),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: LauncherColors.accent.withValues(alpha: 0.35),
                      width: 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: LauncherColors.accent.withValues(alpha: 0.15),
                        blurRadius: 20,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: _expanded
                      ? Column(
                          children: [
                            SizedBox(
                              height: 40,
                              child: Row(
                                children: [
                                  const SizedBox(width: 12),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isWorking
                                          ? LauncherColors.green.withValues(alpha: 0.2)
                                          : LauncherColors.accent.withValues(alpha: 0.2),
                                    ),
                                    child: Icon(
                                      Icons.circle,
                                      size: 8,
                                      color: isWorking
                                          ? LauncherColors.green
                                          : LauncherColors.accent,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'O2 Companion',
                                      style: TextStyle(
                                        color: LauncherColors.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Semantics(
                                    label: 'Collapse O2 Companion',
                                    child: IconButton(
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: _toggleExpanded,
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: LauncherColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                              ),
                            ),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(14),
                                ),
                                child: _buildModelView(),
                              ),
                            ),
                          ],
                        )
                      : const Center(
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            color: LauncherColors.accent,
                            size: 28,
                          ),
                        ),
                ),
              ),
            ),
          );
        },
      ),
      ),
    );
  }
}
