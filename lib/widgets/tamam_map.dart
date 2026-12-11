import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// The map used by the Map tab, the location picker and Task details.
///
/// It shows OpenStreetMap tiles (free, no API key) with an attribution
/// line, plus whatever layers you pass in [children] (pins, etc.). The tiles
/// need an internet connection; everything else in the app stays offline.
class TamamMap extends StatelessWidget {
  const TamamMap({
    super.key,
    this.controller,
    this.center = TamamMap.campus,
    this.zoom = 15,
    this.fitPoints,
    this.interactive = true,
    this.onTap,
    this.children = const [],
  });

  /// Where the map opens when there is nothing else to show: the IAU main
  /// campus in Dammam.
  static const LatLng campus = LatLng(26.3927, 50.1916);

  /// Tests turn this off so no network images are requested.
  static bool showTiles = true;

  final MapController? controller;
  final LatLng center;
  final double zoom;

  /// If set, the map opens zoomed so all these points are visible.
  final List<LatLng>? fitPoints;

  /// False for a small preview map that can't be dragged or zoomed.
  final bool interactive;

  final void Function(LatLng point)? onTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final points = fitPoints;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter:
            points != null && points.length == 1 ? points.first : center,
        initialZoom: zoom,
        initialCameraFit: points != null && points.length > 1
            ? CameraFit.coordinates(
                coordinates: points,
                padding: const EdgeInsets.all(48),
                maxZoom: 16,
              )
            : null,
        minZoom: 3,
        maxZoom: 19,
        backgroundColor:
            dark ? const Color(0xFF263238) : const Color(0xFFE8EEE9),
        interactionOptions: InteractionOptions(
          flags: interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
        onTap: onTap == null ? null : (_, point) => onTap!(point),
      ),
      children: [
        if (showTiles)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.tamam',
            maxNativeZoom: 19,
          ),
        ...children,
        const SimpleAttributionWidget(
          source: Text('OpenStreetMap contributors'),
        ),
      ],
    );
  }
}

/// A map pin in the given color (the task's list color).
class TamamPin extends StatelessWidget {
  const TamamPin({super.key, required this.color, this.selected = false});

  static const double size = 46;

  final Color color;
  final bool selected;

  /// Pins point down at their spot, so the bottom-center goes on the point.
  static Marker marker({
    required LatLng point,
    required Color color,
    bool selected = false,
    VoidCallback? onTap,
    Key? key,
  }) {
    final pin = TamamPin(color: color, selected: selected);
    return Marker(
      key: key,
      point: point,
      width: size,
      height: size,
      alignment: Alignment.topCenter,
      child: onTap == null ? pin : GestureDetector(onTap: onTap, child: pin),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: selected ? 1.25 : 1,
      duration: const Duration(milliseconds: 150),
      alignment: Alignment.bottomCenter,
      child: Icon(
        Icons.location_on,
        size: size,
        color: color,
        shadows: const [Shadow(blurRadius: 6, color: Colors.black38)],
      ),
    );
  }
}
