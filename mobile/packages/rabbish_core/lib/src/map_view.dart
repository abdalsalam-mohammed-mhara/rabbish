import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config.dart';
import 'geo.dart';
import 'i18n.dart';
import 'theme.dart';
import 'widgets.dart';

export 'package:flutter_map/flutter_map.dart' show CameraFit, MapController;
export 'package:latlong2/latlong.dart' show LatLng;

/// Turn-by-turn directions in the phone's own maps app.
Future<void> openNavigation(LatLng p) =>
    launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${p.latitude},${p.longitude}'), mode: LaunchMode.externalApplication);

class MapPin {
  const MapPin({required this.point, required this.kind, this.label, this.onTap});
  final LatLng point;

  /// 'store' | 'driver' | 'driver_idle' | 'destination'
  final String kind;
  final String? label;
  final VoidCallback? onTap;
}

/// Softens the tiles so pins and routes stand out, as on the admin dashboard.
const _tileTone = ColorFilter.matrix([
  0.6063, 0.3576, 0.0361, 0, 10, //
  0.1063, 0.8576, 0.0361, 0, 8, //
  0.1063, 0.3576, 0.5361, 0, 4, //
  0, 0, 0, 1, 0,
]);

TileLayer _tiles() => TileLayer(
      urlTemplate: AppConfig.mapTilesUrl,
      userAgentPackageName: 'ly.rabbish.app',
      maxZoom: 19,
      tileBuilder: (_, tile, __) => ColorFiltered(colorFilter: _tileTone, child: tile),
    );

const _attribution = SimpleAttributionWidget(source: Text(AppConfig.mapAttribution, style: TextStyle(fontSize: 10)), backgroundColor: Color(0xCCFFFFFF));

/// Map with pins and, when [road] is given, the real road route between its two ends.
/// A straight dotted line shows until (or unless) the route arrives.
class RabbishMap extends StatefulWidget {
  const RabbishMap({super.key, required this.pins, this.road, this.height, this.controller, this.center, this.zoom = 13, this.onRoute, this.fitPadding = const EdgeInsets.all(56)});
  final List<MapPin> pins;
  final (LatLng from, LatLng to)? road;
  final double? height;
  final MapController? controller;

  /// Start here instead of fitting all pins.
  final LatLng? center;
  final double zoom;
  final ValueChanged<RoadRoute>? onRoute;
  final EdgeInsets fitPadding;

  @override
  State<RabbishMap> createState() => _RabbishMapState();
}

class _RabbishMapState extends State<RabbishMap> {
  RoadRoute? _route;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(RabbishMap old) {
    super.didUpdateWidget(old);
    if (old.road != widget.road) _load();
  }

  Future<void> _load() async {
    final road = widget.road;
    if (road == null) {
      _route = null;
      return;
    }
    final r = await Routing.between(road.$1, road.$2);
    if (!mounted || r == null || road != widget.road) return;
    setState(() => _route = r);
    widget.onRoute?.call(r);
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.pins.map((p) => p.point).toList();
    final road = widget.road;
    Widget map(LatLng center, double zoom) => FlutterMap(
      mapController: widget.controller,
      options: MapOptions(
        initialCenter: center,
        initialZoom: zoom,
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
        backgroundColor: const Color(0xFFE9E7E2),
        backgroundGridOptions: null,
      ),
      children: [
        _tiles(),
        if (road != null)
          PolylineLayer(polylines: [
            if (_route != null)
              Polyline(points: [road.$1, ..._route!.points, road.$2], strokeWidth: 5, color: RC.accent, borderColor: Colors.white, borderStrokeWidth: 2)
            else
              Polyline(points: [road.$1, road.$2], strokeWidth: 4, color: RC.ink600, pattern: const StrokePattern.dotted()),
          ]),
        MarkerLayer(markers: [
          for (final p in widget.pins)
            Marker(point: p.point, width: 42, height: 42, child: GestureDetector(onTap: p.onTap, child: Semantics(label: p.label, child: _Pin(p.kind)))),
        ]),
        _attribution,
      ],
    );
    final view = LayoutBuilder(builder: (context, box) {
      if (widget.center != null || points.length < 2) return map(widget.center ?? points.firstOrNull ?? Geo.tripoli, widget.zoom);
      // Not `initialCameraFit`: with flutter_map 8.4 it leaves the map without tiles until the user moves it.
      final fitted = CameraFit.coordinates(coordinates: points, padding: widget.fitPadding, maxZoom: 16)
          .fit(MapCamera(crs: const Epsg3857(), center: points.first, zoom: widget.zoom, rotation: 0, nonRotatedSize: box.biggest));
      return map(fitted.center, fitted.zoom);
    });
    return widget.height == null ? view : SizedBox(height: widget.height, child: ClipRRect(borderRadius: BorderRadius.circular(RC.radius), child: view));
  }
}

class _Pin extends StatelessWidget {
  const _Pin(this.kind);
  final String kind;
  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (kind) {
      'store' => (RC.ink800, Icons.store_rounded),
      'driver' => (RC.accent, Icons.local_shipping_rounded),
      'driver_idle' => (RC.good, Icons.local_shipping_outlined),
      _ => (RC.info, Icons.home_rounded),
    };
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: kind == 'store' ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: kind == 'store' ? BorderRadius.circular(11) : null,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }
}

/// Small non-interactive preview of one place.
class PlacePreview extends StatelessWidget {
  const PlacePreview(this.point, {super.key, this.kind = 'destination', this.height = 150, this.onTap});
  final LatLng point;
  final String kind;
  final double height;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AbsorbPointer(child: RabbishMap(key: ValueKey(point), height: height, zoom: 15, pins: [MapPin(point: point, kind: kind)])),
      );
}

/// Full-screen picker: the pin stays in the centre and the map moves under it. Pops with the chosen [LatLng].
class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key, required this.initial, this.locate = false});
  final LatLng initial;

  /// Jump to the phone's position when the screen opens.
  final bool locate;

  static Future<LatLng?> open(BuildContext context, {required LatLng initial, bool locate = false}) =>
      Navigator.of(context).push<LatLng>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => MapPickerScreen(initial: initial, locate: locate)));

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final _map = MapController();
  late LatLng _center = widget.initial;
  bool _locating = false;
  bool _moving = false;

  Future<void> _me({bool quiet = false}) async {
    setState(() => _locating = true);
    final p = await Geo.current();
    if (!mounted) return;
    setState(() => _locating = false);
    if (p != null) {
      _map.move(p, 17);
    } else if (!quiet) {
      toast(context, context.t('map.noGps'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final city = Geo.nearestCity(_center);
    final ok = Geo.inLibya(_center);
    return Scaffold(
      appBar: AppBar(title: Text(context.t('map.title'))),
      body: Column(children: [
        Expanded(
          child: Stack(alignment: Alignment.center, children: [
            FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: widget.initial,
                initialZoom: 14,
                minZoom: 5,
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                onMapReady: () {
                  if (widget.locate) _me(quiet: true);
                },
                onPositionChanged: (cam, gesture) => setState(() {
                  _center = cam.center;
                  _moving = gesture;
                }),
                onMapEvent: (e) {
                  if (_moving && (e is MapEventMoveEnd || e is MapEventFlingAnimationEnd)) setState(() => _moving = false);
                },
              ),
              children: [_tiles(), _attribution],
            ),
            // The tip of the pin marks the exact centre of the map.
            IgnorePointer(
              child: AnimatedPadding(
                duration: const Duration(milliseconds: 160),
                padding: EdgeInsets.only(bottom: _moving ? 58 : 44),
                child: const Icon(Icons.location_on_rounded, size: 48, color: RC.accent, shadows: [Shadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 3))]),
              ),
            ),
            IgnorePointer(child: Container(width: 6, height: 6, decoration: const BoxDecoration(color: RC.ink900, shape: BoxShape.circle))),
            PositionedDirectional(
              top: 12,
              start: 16,
              end: 16,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: RC.shadow),
                  child: Text(context.t('map.move'), style: const TextStyle(fontSize: 13, color: RC.text2), textAlign: TextAlign.center),
                ),
              ),
            ),
            PositionedDirectional(
              bottom: 30,
              end: 16,
              child: FloatingActionButton.small(
                tooltip: context.t('map.me'),
                backgroundColor: Colors.white,
                foregroundColor: RC.ink800,
                onPressed: _locating ? null : _me,
                child: _locating ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location_rounded),
              ),
            ),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const Icon(Icons.place_outlined, color: RC.accentInk, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    !ok ? context.t('map.outside') : city == null ? '' : cityName(context, city),
                    style: TextStyle(fontWeight: FontWeight.w600, color: ok ? RC.text1 : RC.bad),
                  ),
                ),
                Mono('${_center.latitude.toStringAsFixed(5)}, ${_center.longitude.toStringAsFixed(5)}', size: 11.5, color: RC.text3),
              ]),
              const SizedBox(height: 12),
              FilledButton(onPressed: ok ? () => Navigator.pop(context, _center) : null, child: Text(context.t('map.confirm'))),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// The API stores Arabic city names; show the English one when the app is in English.
String cityName(BuildContext context, String ar) =>
    context.lang == 'ar' ? ar : libyanCities.where((c) => c.$1 == ar).firstOrNull?.$2 ?? ar;

/// City dropdown shared by every form. Values are the Arabic names the API stores.
class CityField extends StatelessWidget {
  const CityField({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        key: ValueKey(value),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: context.t('app.city')),
        items: [
          if (!libyanCities.any((c) => c.$1 == value)) DropdownMenuItem(value: value, child: Text(value)),
          for (final c in libyanCities) DropdownMenuItem(value: c.$1, child: Text(cityName(context, c.$1))),
        ],
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      );
}
