import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../../../core/theme/colors.dart';
import '../../../core/widgets/custom_text.dart';
import '../models/shipment_model.dart';
import '../utils/embedded_map_html_builder.dart';
import '../utils/map_marker_icon_urls.dart';

/// OpenStreetMap embed for Flutter Web (Chrome, Safari, etc.).
class ShipmentsEmbeddedMapView extends StatefulWidget {
  const ShipmentsEmbeddedMapView({
    super.key,
    required this.shipments,
    required this.onMarkerTap,
    this.blockPointerEvents = false,
    this.initialLatitude,
    this.initialLongitude,
    this.initialZoom,
    this.onCameraChanged,
  });

  final List<ShipmentModel> shipments;
  final ValueChanged<String> onMarkerTap;
  final bool blockPointerEvents;
  final double? initialLatitude;
  final double? initialLongitude;
  final double? initialZoom;
  final void Function(double latitude, double longitude, double zoom)?
      onCameraChanged;

  @override
  State<ShipmentsEmbeddedMapView> createState() =>
      _ShipmentsEmbeddedMapViewState();
}

class _ShipmentsEmbeddedMapViewState extends State<ShipmentsEmbeddedMapView> {
  late final String _viewType;
  String? _mapErrorMessage;
  String? _initializedSignature;
  MapMarkerIconUrls? _iconUrls;
  bool _viewRegistered = false;
  bool _mapInitScheduled = false;
  int _activeInitGeneration = 0;
  web.HTMLIFrameElement? _iframe;

  static final List<_ShipmentsEmbeddedMapViewState> _messageListeners = [];
  static JSFunction? _sharedDispatcher;
  static const _dispatcherKey = '__khdoumHubMapMessageDispatcher';

  @override
  void initState() {
    super.initState();
    _viewType = 'shipments-map-${identityHashCode(this)}';
    _registerView();
    _bindWindowMessageHandler();
    _prepareIconsAndMap();
  }

  @override
  void didUpdateWidget(covariant ShipmentsEmbeddedMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final signature = _shipmentSignature(widget.shipments);
    if (signature != _initializedSignature) {
      _scheduleMapInitialization();
    }
    if (oldWidget.blockPointerEvents != widget.blockPointerEvents) {
      _syncPointerEvents();
    }
  }

  @override
  void dispose() {
    _unbindWindowMessageHandler();
    super.dispose();
  }

  void _bindWindowMessageHandler() {
    if (!_messageListeners.contains(this)) {
      _messageListeners.add(this);
    }
    if (_sharedDispatcher != null) {
      return;
    }

    final existing = globalContext.getProperty(_dispatcherKey.toJS);
    if (existing.isA<JSFunction>()) {
      web.window.removeEventListener('message', existing as JSFunction);
    }

    _sharedDispatcher = _dispatchSharedWindowMessage.toJS;
    globalContext.setProperty(_dispatcherKey.toJS, _sharedDispatcher);
    web.window.addEventListener('message', _sharedDispatcher!);
  }

  void _unbindWindowMessageHandler() {
    _messageListeners.remove(this);
    if (_messageListeners.isNotEmpty) {
      return;
    }

    final dispatcher = _sharedDispatcher ??
        globalContext.getProperty(_dispatcherKey.toJS);
    if (dispatcher.isA<JSFunction>()) {
      web.window.removeEventListener('message', dispatcher as JSFunction);
    }
    _sharedDispatcher = null;
    globalContext.setProperty(_dispatcherKey.toJS, null);
  }

  static void _dispatchSharedWindowMessage(web.Event event) {
    for (final listener in List<_ShipmentsEmbeddedMapViewState>.from(
      _messageListeners,
    )) {
      if (listener.mounted) {
        listener._handleWindowMessage(event);
      }
    }
  }

  String _shipmentSignature(List<ShipmentModel> shipments) {
    return 'hover-v10:${shipments.map((shipment) => shipment.trackingId).join(',')}';
  }

  void _handleCameraMessage(String message) {
    if (widget.blockPointerEvents) {
      return;
    }
    final onCameraChanged = widget.onCameraChanged;
    if (onCameraChanged == null) {
      return;
    }
    final parts = message.split(',');
    if (parts.length != 3) {
      return;
    }
    final latitude = double.tryParse(parts[0]);
    final longitude = double.tryParse(parts[1]);
    final zoom = double.tryParse(parts[2]);
    if (latitude == null || longitude == null || zoom == null) {
      return;
    }
    onCameraChanged(latitude, longitude, zoom);
  }

  String? _readMessageData(web.Event event) {
    try {
      final raw = (event as JSObject).getProperty('data'.toJS);
      final decoded = raw?.dartify();
      if (decoded is String && decoded.isNotEmpty) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  void _handleWindowMessage(web.Event event) {
    final data = _readMessageData(event);
    if (data == null) {
      return;
    }

    if (data.startsWith('shipment:')) {
      if (!mounted || widget.blockPointerEvents) {
        return;
      }
      final trackingId = data.substring('shipment:'.length);
      widget.onMarkerTap(trackingId);
      return;
    }

    if (data.startsWith('map:camera:')) {
      _handleCameraMessage(data.substring('map:camera:'.length));
      return;
    }

    if (data.startsWith('map:ready:')) {
      final payload = data.substring('map:ready:'.length);
      final separatorIndex = payload.indexOf(':');
      if (separatorIndex == -1) {
        return;
      }
      final generation = int.tryParse(payload.substring(0, separatorIndex));
      final signature = payload.substring(separatorIndex + 1);
      if (generation == null || generation != _activeInitGeneration) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _initializedSignature = signature;
          _mapErrorMessage = null;
        });
      });
      return;
    }

    if (data.startsWith('map:error:')) {
      final payload = data.substring('map:error:'.length);
      final separatorIndex = payload.indexOf(':');
      if (separatorIndex == -1) {
        return;
      }
      final generation = int.tryParse(payload.substring(0, separatorIndex));
      if (generation == null || generation != _activeInitGeneration) {
        return;
      }
      final errorPayload = payload.substring(separatorIndex + 1);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _mapErrorMessage = _formatMapError(errorPayload);
        });
      });
    }
  }

  String _formatMapError(String payload) {
    if (payload.startsWith('init_failed')) {
      return 'Unable to load the map. Check your network connection and try again.';
    }
    return 'Unable to load the map.';
  }

  Future<void> _prepareIconsAndMap() async {
    final iconUrls = await resolveMapMarkerIconUrls();
    if (!mounted) return;
    setState(() => _iconUrls = iconUrls);
    _scheduleMapInitialization();
  }

  void _registerView() {
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final iframe = web.HTMLIFrameElement()
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.display = 'block';

      _iframe = iframe;
      _viewRegistered = true;
      _syncPointerEvents();
      _scheduleMapInitialization();
      return iframe;
    });
  }

  void _syncPointerEvents() {
    final iframe = _iframe;
    if (iframe == null) {
      return;
    }
    iframe.style.pointerEvents = widget.blockPointerEvents ? 'none' : 'auto';
  }

  void _scheduleMapInitialization() {
    if (_mapInitScheduled || _iconUrls == null || !_viewRegistered) {
      return;
    }

    _mapInitScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _mapInitScheduled = false;
      if (!mounted) return;
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!mounted) return;
      await _initializeMap();
    });
  }

  Future<void> _initializeMap() async {
    if (_iconUrls == null || !_viewRegistered || _iframe == null) {
      return;
    }

    final signature = _shipmentSignature(widget.shipments);
    if (signature == _initializedSignature) {
      return;
    }

    final generation = ++_activeInitGeneration;
    _mapErrorMessage = null;

    final html = await buildShipmentsEmbeddedMapHtml(
      widget.shipments,
      iconUrls: _iconUrls,
      readyToken: signature,
      initGeneration: generation,
      embeddedInIframe: true,
      initialLatitude: widget.initialLatitude,
      initialLongitude: widget.initialLongitude,
      initialZoom: widget.initialZoom,
    );

    if (!mounted || generation != _activeInitGeneration) {
      return;
    }

    _iframe!.srcdoc = html.toJS;

    Future<void>.delayed(const Duration(seconds: 12), () {
      if (!mounted || generation != _activeInitGeneration) {
        return;
      }
      if (_initializedSignature == signature) {
        return;
      }
      setState(() {
        _mapErrorMessage ??=
            'Unable to load the map. Check your network connection and try again.';
      });
    });

    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        SizedBox.expand(child: HtmlElementView(viewType: _viewType)),
        if (_mapErrorMessage != null)
          ColoredBox(
            color: const Color(0xEEEEEAE0),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 480),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.map_outlined, color: kSacredOrange, size: 40),
                      const SizedBox(height: 12),
                      CustomText(
                        text: _mapErrorMessage!,
                        fontSize: 14,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
