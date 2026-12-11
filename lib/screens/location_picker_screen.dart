import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../widgets/tamam_map.dart';
import '../widgets/tamam_widgets.dart' show FieldLabel, PrimaryButton;

/// A place picked on the map: a name and its coordinates.
class PickedLocation {
  const PickedLocation({this.name, required this.point});

  final String? name;
  final LatLng point;
}

/// Full-screen map for choosing where a task happens.
///
/// Tap the map to drop the pin (or drag the map and tap again), give the
/// place a name, then Save. Pops with a [PickedLocation], or null if the
/// user backs out.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key, this.initial});

  /// The task's current place, if it has one.
  final PickedLocation? initial;

  /// Opens the picker and returns the chosen place (null if cancelled).
  static Future<PickedLocation?> open(BuildContext context,
      {PickedLocation? initial}) {
    return Navigator.of(context).push<PickedLocation>(MaterialPageRoute(
        builder: (_) => LocationPickerScreen(initial: initial)));
  }

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  static const int maxNameLength = 40;

  /// Handy places on and around campus, one tap to jump there.
  static const Map<String, LatLng> quickPlaces = {
    'Campus': TamamMap.campus,
    'Library': LatLng(26.3911, 50.1929),
    'Computer Science': LatLng(26.3935, 50.1897),
  };

  final _mapController = MapController();
  final _nameController = TextEditingController();
  LatLng? _point;
  bool _askForPin = false; // Save was pressed before a pin was dropped

  @override
  void initState() {
    super.initState();
    _point = widget.initial?.point;
    _nameController.text = widget.initial?.name ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _drop(LatLng point) => setState(() {
        _point = point;
        _askForPin = false;
      });

  void _jumpTo(String name, LatLng point) {
    setState(() {
      _point = point;
      _askForPin = false;
      if (_nameController.text.trim().isEmpty ||
          quickPlaces.containsKey(_nameController.text.trim())) {
        _nameController.text = name;
      }
    });
    _mapController.move(point, 17);
  }

  void _save() {
    final point = _point;
    if (point == null) {
      setState(() => _askForPin = true);
      return;
    }
    final name = _nameController.text.trim();
    Navigator.of(context)
        .pop(PickedLocation(name: name.isEmpty ? null : name, point: point));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final point = _point;

    return Scaffold(
      appBar: AppBar(title: const Text('Pick location')),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                TamamMap(
                  controller: _mapController,
                  center: point ?? TamamMap.campus,
                  zoom: point == null ? 15 : 17,
                  onTap: _drop,
                  children: [
                    if (point != null)
                      MarkerLayer(markers: [
                        TamamPin.marker(
                          key: const ValueKey('picked-pin'),
                          point: point,
                          color: cs.primary,
                          selected: true,
                        ),
                      ]),
                  ],
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  top: 12,
                  child: Material(
                    color: cs.surface.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Icon(Icons.touch_app_outlined,
                              color: _askForPin ? cs.error : cs.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              point != null
                                  ? 'Pin dropped. Tap again to move it.'
                                  : _askForPin
                                      ? 'Tap the map to drop a pin first.'
                                      : 'Tap the map to drop a pin.',
                              style: textTheme.bodyMedium?.copyWith(
                                  color: _askForPin ? cs.error : null),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final place in quickPlaces.entries)
                        ActionChip(
                          avatar: const Icon(Icons.place_outlined, size: 18),
                          label: Text(place.key),
                          onPressed: () => _jumpTo(place.key, place.value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const FieldLabel('Place name'),
                  TextField(
                    controller: _nameController,
                    maxLength: maxNameLength,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                        hintText: 'e.g. Library, Lab 3', counterText: ''),
                  ),
                  if (point != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${point.latitude.toStringAsFixed(5)}, '
                      '${point.longitude.toStringAsFixed(5)}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 12),
                  PrimaryButton(label: 'Save location', onPressed: _save),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
