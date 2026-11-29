import 'dart:convert';

import '../../../core/config/maps_config.dart';
import 'map_marker_assets.dart';
import 'shipment_map_markers_data.dart';
import '../models/shipment_model.dart';

/// JavaScript that initializes a Leaflet + OpenStreetMap embed inside [containerId].
String buildOpenStreetMapInitScript({
  required String containerId,
  required List<ShipmentModel> shipments,
  required String pickupIconUrl,
  required String dropOffIconUrl,
  required String readyToken,
  int initGeneration = 0,
  bool embeddedInIframe = false,
  double? initialLatitude,
  double? initialLongitude,
  double? initialZoom,
}) {
  final markersJson = jsonEncode(buildShipmentMapMarkersData(shipments));
  final lat = MapsConfig.defaultLatitude;
  final lng = MapsConfig.defaultLongitude;
  final iconWidth = MapMarkerAssets.displayWidth;
  final iconHeight = MapMarkerAssets.displayHeight;
  final escapedPickupUrl = _escapeJsString(pickupIconUrl);
  final escapedDropOffUrl = _escapeJsString(dropOffIconUrl);
  final escapedReadyToken = _escapeJsString(readyToken);
  final savedLat = initialLatitude?.toString() ?? 'null';
  final savedLng = initialLongitude?.toString() ?? 'null';
  final savedZoom = initialZoom?.toString() ?? 'null';

  return '''
(function() {
  const containerId = '$containerId';
  const markers = $markersJson;
  const defaultCenter = [$lat, $lng];
  const pickupIconUrl = '$escapedPickupUrl';
  const dropOffIconUrl = '$escapedDropOffUrl';
  const iconWidth = $iconWidth;
  const iconHeight = $iconHeight;
  const readyToken = '$escapedReadyToken';
  const initGeneration = $initGeneration;
  const embeddedInIframe = $embeddedInIframe;
  const savedLat = $savedLat;
  const savedLng = $savedLng;
  const savedZoom = $savedZoom;
  const hasSavedCamera = savedLat !== null && savedLng !== null && savedZoom !== null;

  function postToHost(message) {
    if (window.MarkerChannel) {
      return;
    }
    if (embeddedInIframe && window.parent !== window) {
      window.parent.postMessage(message, '*');
      return;
    }
    window.postMessage(message, window.location.origin);
  }

  function notifyTap(trackingId) {
    if (window.MarkerChannel) {
      window.MarkerChannel.postMessage(trackingId);
      return;
    }
    postToHost('shipment:' + trackingId);
  }

  function notifyCamera(lat, lng, zoom) {
    if (window.CameraChannel) {
      window.CameraChannel.postMessage(lat + ',' + lng + ',' + zoom);
      return;
    }
    postToHost('map:camera:' + lat + ',' + lng + ',' + zoom);
  }

  function notifyMapError(code, detail) {
    postToHost('map:error:' + initGeneration + ':' + code + ':' + (detail || ''));
  }

  function loadStylesheet(href) {
    return new Promise(function(resolve, reject) {
      if (document.querySelector('link[data-khdoum-leaflet-css]')) {
        resolve();
        return;
      }
      const link = document.createElement('link');
      link.rel = 'stylesheet';
      link.href = href;
      link.setAttribute('data-khdoum-leaflet-css', 'true');
      link.onload = function() { resolve(); };
      link.onerror = function() { reject(new Error('Failed to load Leaflet CSS')); };
      document.head.appendChild(link);
    });
  }

  function loadScript(src) {
    return new Promise(function(resolve, reject) {
      if (window.L) {
        resolve();
        return;
      }
      const existing = document.querySelector('script[data-khdoum-leaflet-js]');
      if (existing) {
        existing.addEventListener('load', function() { resolve(); }, { once: true });
        existing.addEventListener('error', function() { reject(new Error('Failed to load Leaflet JS')); }, { once: true });
        return;
      }
      const script = document.createElement('script');
      script.src = src;
      script.setAttribute('data-khdoum-leaflet-js', 'true');
      script.onload = function() { resolve(); };
      script.onerror = function() { reject(new Error('Failed to load Leaflet JS')); };
      document.head.appendChild(script);
    });
  }

  function notifyMapReady() {
    postToHost('map:ready:' + initGeneration + ':' + readyToken);
  }

  async function waitForLeaflet() {
    if (window.L) {
      return;
    }
    for (let attempt = 0; attempt < 80; attempt += 1) {
      if (window.L) {
        return;
      }
      await new Promise(function(resolve) {
        window.setTimeout(resolve, 50);
      });
    }
    throw new Error('Failed to load Leaflet JS');
  }

  async function waitForContainer() {
    const maxAttempts = embeddedInIframe ? 20 : 120;
    for (let attempt = 0; attempt < maxAttempts; attempt += 1) {
      const container = document.getElementById(containerId);
      if (container) {
        if (container.offsetHeight === 0) {
          container.style.height = '100%';
          container.style.minHeight = '100%';
        }
        if (container.offsetHeight > 0 || embeddedInIframe || attempt >= 40) {
          return container;
        }
      }
      await new Promise(function(resolve) {
        window.setTimeout(resolve, 50);
      });
    }
    return null;
  }

  function fitMapToMarkers(map, bounds) {
    if (bounds.length === 0) {
      return;
    }
    if (bounds.length === 1) {
      map.setView(bounds[0], 14);
      return;
    }
    try {
      map.fitBounds(bounds, { padding: [72, 72], maxZoom: 16 });
    } catch (error) {
      map.setView(bounds[0], 12);
    }
  }

  function createMarkerIcon(kind) {
    const iconUrl = kind === 'pickup' ? pickupIconUrl : dropOffIconUrl;
    return window.L.icon({
      iconUrl: iconUrl,
      iconSize: [iconWidth, iconHeight],
      iconAnchor: [iconWidth / 2, iconHeight],
      popupAnchor: [0, -iconHeight + 8],
    });
  }

  function escapeHtml(value) {
    return String(value == null ? '' : value)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  function markerTooltipHtml(markerData) {
    let html =
      '<div class="khdoum-marker-tooltip-title">' + escapeHtml(markerData.title) + '</div>' +
      '<div><span class="khdoum-marker-tooltip-label">Tracking ID: </span>' +
        escapeHtml(markerData.trackingId) + '</div>' +
      '<div><span class="khdoum-marker-tooltip-label">Tracking status: </span>' +
        escapeHtml(markerData.trackingStatus) + '</div>' +
      '<div><span class="khdoum-marker-tooltip-label">Route type: </span>' +
        escapeHtml(markerData.routeType || '—') + '</div>';
    if (markerData.hubDirection) {
      html += '<div>' + escapeHtml(markerData.hubDirection) + '</div>';
    }
    return html;
  }

  function getHoverCard() {
    var el = document.getElementById('khdoum-hover-card');
    if (!el) {
      el = document.createElement('div');
      el.id = 'khdoum-hover-card';
      document.body.appendChild(el);
    }
    return el;
  }

  function moveHoverCard(event) {
    var el = getHoverCard();
    var oe = event && event.originalEvent ? event.originalEvent : event;
    var x = oe && oe.clientX ? oe.clientX : 0;
    var y = oe && oe.clientY ? oe.clientY : 0;
    el.style.left = (x + 16) + 'px';
    el.style.top = (y + 16) + 'px';
  }

  function showHoverCard(markerData, event) {
    var el = getHoverCard();
    el.innerHTML = markerTooltipHtml(markerData);
    el.style.display = 'block';
    moveHoverCard(event);
  }

  function hideHoverCard() {
    var el = document.getElementById('khdoum-hover-card');
    if (el) {
      el.style.display = 'none';
    }
  }

  async function initShipmentsMap() {
    const container = await waitForContainer();
    if (!container) {
      throw new Error('Map container was not ready');
    }

    if (embeddedInIframe) {
      await waitForLeaflet();
    } else {
      await loadStylesheet('https://unpkg.com/leaflet@1.9.4/dist/leaflet.css');
      await loadScript('https://unpkg.com/leaflet@1.9.4/dist/leaflet.js');
    }

    container.replaceChildren();

    const mapDiv = document.createElement('div');
    mapDiv.style.width = '100%';
    mapDiv.style.height = '100%';
    container.appendChild(mapDiv);

    const map = window.L.map(mapDiv, {
      zoomControl: true,
      attributionControl: false,
    }).setView(defaultCenter, 11);

    window.L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 19,
      attribution: '',
    }).addTo(map);

    const bounds = [];

    markers.forEach(function(markerData) {
      const marker = window.L.marker(
        [markerData.lat, markerData.lng],
        { icon: createMarkerIcon(markerData.kind) },
      ).addTo(map);

      marker.on('mouseover', function(event) {
        showHoverCard(markerData, event);
      });
      marker.on('mousemove', function(event) {
        moveHoverCard(event);
      });
      marker.on('mouseout', function() {
        hideHoverCard();
      });

      marker.on('click', function() {
        hideHoverCard();
        notifyTap(markerData.trackingId);
      });

      bounds.push([markerData.lat, markerData.lng]);
    });

    if (hasSavedCamera) {
      map.setView([savedLat, savedLng], savedZoom, { animate: false });
    } else if (bounds.length > 0) {
      fitMapToMarkers(map, bounds);
    }

    let skipCameraNotify = true;
    map.on('moveend', function() {
      if (skipCameraNotify) {
        return;
      }
      const center = map.getCenter();
      notifyCamera(center.lat, center.lng, map.getZoom());
    });

    window.setTimeout(function() {
      map.invalidateSize(false);
      if (hasSavedCamera) {
        map.setView([savedLat, savedLng], savedZoom, { animate: false });
      } else if (bounds.length > 0) {
        fitMapToMarkers(map, bounds);
      }
    }, 150);

    window.setTimeout(function() {
      map.invalidateSize(false);
      if (hasSavedCamera) {
        map.setView([savedLat, savedLng], savedZoom, { animate: false });
      }
      skipCameraNotify = false;
      notifyMapReady();
    }, 350);

    return true;
  }

  initShipmentsMap().catch(function(error) {
    console.error('Failed to initialize shipments map', error);
    notifyMapError('init_failed', String(error));
  });
})();
''';
}

String _escapeJsString(String value) {
  return value
      .replaceAll(r'\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r');
}
