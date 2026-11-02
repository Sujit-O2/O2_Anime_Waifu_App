import 'dart:ui';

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

class _VrmCompanionOverlayState extends State<VrmCompanionOverlay> {
  Offset _pos = const Offset(20, 120);
  bool _expanded = false;
  bool _loading = false;
  String? _uri;
  String? _error;

  Future<void> _ensureLoaded() async {
    if (_uri != null || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final uri = await VrmCompanionService.instance.getVrmFileUri();
    if (!mounted) return;
    setState(() {
      _uri = uri;
      _loading = false;
      if (uri == null) _error = 'VRM model unavailable';
    });
  }

  void _toggleExpanded() {
    setState(() => _expanded = !_expanded);
    if (_expanded) _ensureLoaded();
  }

  String _sceneHtml(String modelUri) =>
      '''
<!doctype html><html><head><meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">
<style>html,body,#scene{width:100%;height:100%;margin:0;overflow:hidden;background:transparent}canvas{display:block}</style>
<script type="importmap">{"imports":{"three":"https://esm.sh/three@0.160.0","three/addons/":"https://esm.sh/three@0.160.0/examples/jsm/","@pixiv/three-vrm":"https://esm.sh/@pixiv/three-vrm@2.1.0?external=three"}}</script>
</head><body><div id="scene"></div><script type="module">
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { VRMLoaderPlugin, VRMUtils } from '@pixiv/three-vrm';
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(32, innerWidth/innerHeight, 0.1, 100);
camera.position.set(0, 1.25, 3.2);
const renderer = new THREE.WebGLRenderer({alpha:true, antialias:true});
renderer.setPixelRatio(Math.min(devicePixelRatio, 2)); renderer.setSize(innerWidth,innerHeight);
renderer.outputColorSpace=THREE.SRGBColorSpace; document.querySelector('#scene').appendChild(renderer.domElement);
scene.add(new THREE.HemisphereLight(0xffffff,0x705090,2));
const key=new THREE.DirectionalLight(0xffffff,2.2); key.position.set(1,2,3); scene.add(key);
let vrm=null;
const loader=new GLTFLoader(); loader.register(parser=>new VRMLoaderPlugin(parser));
loader.load(${_jsString(modelUri)}, gltf=>{vrm=gltf.userData.vrm; VRMUtils.removeUnnecessaryVertices(gltf.scene); VRMUtils.removeUnnecessaryJoints(gltf.scene); scene.add(vrm.scene); vrm.scene.rotation.y=Math.PI; window.vrmReady=true;}, undefined, e=>{window.vrmError=String(e);});
addEventListener('resize',()=>{camera.aspect=innerWidth/innerHeight;camera.updateProjectionMatrix();renderer.setSize(innerWidth,innerHeight)});
const clock=new THREE.Clock(); function animate(){requestAnimationFrame(animate); const dt=clock.getDelta(); if(vrm) vrm.update(dt); renderer.render(scene,camera)} animate();
</script></body></html>''';

  String _jsString(String value) =>
      "'${value.replaceAll('\\', '\\\\').replaceAll("'", "\\'")}'";

  Widget _buildModelView() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFB57BFF)),
      );
    }
    if (_error != null || _uri == null) {
      return Center(
        child: Text(
          _error ?? 'VRM model unavailable',
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      );
    }
    return InAppWebView(
      key: ValueKey(_uri),
      initialData: InAppWebViewInitialData(
        data: _sceneHtml(_uri!),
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
      ),
      onReceivedError: (_, _, error) {
        if (mounted) setState(() => _error = error.description);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = _expanded ? 260.0 : 56.0;
    final height = _expanded ? 340.0 : 56.0;
    final left = _pos.dx
        .clamp(0.0, (size.width - width).clamp(0.0, double.infinity))
        .toDouble();
    final top = _pos.dy
        .clamp(0.0, (size.height - height).clamp(0.0, double.infinity))
        .toDouble();

    return Positioned(
      left: left,
      top: top,
      child: ListenableBuilder(
        listenable: AutonomousCompanionEngine.instance,
        builder: (context, _) {
          final isWorking =
              AutonomousCompanionEngine.instance.state.mode !=
              CompanionMode.idle;
          return GestureDetector(
            onPanUpdate: (details) => setState(() {
              _pos = Offset(
                _pos.dx + details.delta.dx,
                _pos.dy + details.delta.dy,
              );
            }),
            onTap: _toggleExpanded,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_expanded ? 18 : 28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: width,
                  height: height,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(_expanded ? 18 : 28),
                    gradient: const LinearGradient(
                      colors: [Color(0x995D3A88), Color(0xDD160F24)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(color: const Color(0x99B57BFF)),
                    boxShadow: const [
                      BoxShadow(color: Color(0x554F2A85), blurRadius: 20),
                    ],
                  ),
                  child: _expanded
                      ? Column(
                          children: [
                            SizedBox(
                              height: 36,
                              child: Row(
                                children: [
                                  const SizedBox(width: 12),
                                  Icon(
                                    Icons.circle,
                                    size: 8,
                                    color: isWorking
                                        ? const Color(0xFF75E0B2)
                                        : const Color(0xFFB57BFF),
                                  ),
                                  const SizedBox(width: 7),
                                  const Expanded(
                                    child: Text(
                                      'O2 Companion',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    onPressed: _toggleExpanded,
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: _buildModelView(),
                              ),
                            ),
                          ],
                        )
                      : const Center(
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
