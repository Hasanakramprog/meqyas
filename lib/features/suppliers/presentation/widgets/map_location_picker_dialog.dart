import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../../app/theme/app_colors.dart';

class PickedLocation {
  final double latitude;
  final double longitude;

  const PickedLocation({
    required this.latitude,
    required this.longitude,
  });
}

/// Interactive OpenStreetMap + GPS dialog for pinning a supplier's location.
class MapLocationPickerDialog extends StatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;

  const MapLocationPickerDialog({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
  });

  static Future<PickedLocation?> show(
    BuildContext context, {
    double? initialLatitude,
    double? initialLongitude,
  }) {
    return showDialog<PickedLocation>(
      context: context,
      builder: (_) => MapLocationPickerDialog(
        initialLatitude: initialLatitude,
        initialLongitude: initialLongitude,
      ),
    );
  }

  @override
  State<MapLocationPickerDialog> createState() =>
      _MapLocationPickerDialogState();
}

class _MapLocationPickerDialogState extends State<MapLocationPickerDialog> {
  // Default center: Riyadh, Saudi Arabia (fallback when GPS not yet fetched)
  static const LatLng _defaultCenter = LatLng(24.7136, 46.6753);

  late final MapController _mapController;
  late LatLng _selectedPoint;
  bool _locating = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _selectedPoint =
        (widget.initialLatitude != null && widget.initialLongitude != null)
            ? LatLng(widget.initialLatitude!, widget.initialLongitude!)
            : _defaultCenter;
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _locateMe() async {
    setState(() {
      _locating = true;
      _statusMessage = null;
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locating = false;
          _statusMessage =
              'خدمة تحديد الموقع (GPS) غير مفعلة على الجهاز. يمكنك النقر مباشرة على الخريطة.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _locating = false;
          _statusMessage =
              'لم يتم منح صلاحية الموقع. يمكنك النقر مباشرة على الخريطة لتحديد الموقع يدوياً.';
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );

      final point = LatLng(pos.latitude, pos.longitude);
      if (mounted) {
        setState(() {
          _selectedPoint = point;
          _locating = false;
          _statusMessage = 'تم تحديد موقعك الحالي بنجاح';
        });
        _mapController.move(point, 15.0);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _locating = false;
          _statusMessage =
              'تعذر جلب موقع GPS تلقائياً. يمكنك النقر على الخريطة لتحديد الموقع.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.location_on_rounded, color: AppColors.amberPrimary),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('تحديد موقع المورد على الخريطة (GPS)'),
            ),
          ],
        ),
        content: SizedBox(
          width: 560,
          height: 440,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'انقر على الخريطة لوضع الدبوس أو استخدم زر GPS:',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _locating ? null : _locateMe,
                    icon: _locating
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.my_location_rounded, size: 16),
                    label: const Text('موقعي الحالي'),
                  ),
                ],
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: 6),
                Text(
                  _statusMessage!,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: _statusMessage!.contains('بنجاح')
                        ? AppColors.success
                        : AppColors.amberPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _selectedPoint,
                      initialZoom: widget.initialLatitude != null ? 15.0 : 6.0,
                      onTap: (_, latLng) {
                        setState(() => _selectedPoint = latLng);
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.meqyas.meqyas',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _selectedPoint,
                            width: 44,
                            height: 44,
                            child: const Icon(
                              Icons.location_pin,
                              color: AppColors.error,
                              size: 42,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.amberPrimary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'الإحداثيات المختارة: ${_selectedPoint.latitude.toStringAsFixed(5)}, ${_selectedPoint.longitude.toStringAsFixed(5)}',
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('تأكيد الموقع'),
            onPressed: () => Navigator.of(context).pop(
              PickedLocation(
                latitude: _selectedPoint.latitude,
                longitude: _selectedPoint.longitude,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
