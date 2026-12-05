import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../reminders/models/reminder.dart';
import '../../reminders/providers/reminder_provider.dart';
import '../../reminders/screens/reminder_details_screen.dart';
import '../../users/providers/auth_provider.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_drawer.dart';

class _ReminderPin {
  final Reminder reminder;
  final LatLng point;

  const _ReminderPin({required this.reminder, required this.point});
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const LatLng _fallbackCenter = LatLng(33.5801, -85.0766);
  static const String _tileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String _packageName = 'com.example.capstone_aique';

  final MapController _mapController = MapController();
  final Map<String, LatLng> _geocodeCache = {};

  LatLng _currentCenter = _fallbackCenter;
  LatLng? _userLocation;
  List<_ReminderPin> _pins = [];
  _ReminderPin? _selectedPin;
  bool _isLocating = false;
  bool _isGeocoding = false;
  String? _statusMessage;
  String _lastRemindersSignature = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeMap();
    });
  }

  Future<void> _initializeMap() async {
    if (!mounted) return;
    final userId = context.read<AuthProvider>().user?.uid;
    if (userId == null) return;
    await context.read<ReminderProvider>().fetchReminders(userId);
    if (!mounted) return;
    await _locateUser(moveCamera: true);
    if (!mounted) return;
    final reminders = context
        .read<ReminderProvider>()
        .reminders
        .where((r) => r.userId == userId)
        .toList();
    await _syncReminderPins(reminders);
  }

  Future<void> _locateUser({required bool moveCamera}) async {
    setState(() {
      _isLocating = true;
      _statusMessage = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _statusMessage =
                'Location services are off; showing default map area.';
          });
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _statusMessage =
                'Location permission denied; showing default map area.';
          });
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final point = LatLng(position.latitude, position.longitude);

      if (!mounted) return;
      setState(() {
        _userLocation = point;
        if (moveCamera) {
          _currentCenter = point;
        }
      });

      if (moveCamera) {
        _mapController.move(point, 13.0);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Could not retrieve current location: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLocating = false);
      }
    }
  }

  Future<void> _syncReminderPins(List<Reminder> reminders) async {
    if (!mounted || _isGeocoding) return;
    final signature = reminders
        .map((r) => '${r.eventId}|${r.location}|${r.title}')
        .join(';;');
    if (signature == _lastRemindersSignature) {
      return;
    }
    _lastRemindersSignature = signature;

    setState(() => _isGeocoding = true);
    final updatedPins = <_ReminderPin>[];

    for (final reminder in reminders) {
      final address = reminder.location.trim();
      if (address.isEmpty) continue;

      final cached = _geocodeCache[address];
      if (cached != null) {
        updatedPins.add(_ReminderPin(reminder: reminder, point: cached));
        continue;
      }

      if (!mounted) return;
      final coords = await _geocodeAddress(address);
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (coords != null) {
        _geocodeCache[address] = coords;
        updatedPins.add(_ReminderPin(reminder: reminder, point: coords));
      }
    }

    if (!mounted) return;
    setState(() {
      _pins = updatedPins;
      _isGeocoding = false;
      if (_selectedPin != null &&
          !updatedPins.any(
            (p) => p.reminder.eventId == _selectedPin!.reminder.eventId,
          )) {
        _selectedPin = null;
      }
    });
  }

  Future<LatLng?> _geocodeAddress(String address) async {
    return _geocodeAddressWeb(address);
  }

  Future<LatLng?> _geocodeAddressWeb(String address) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': address,
        'format': 'json',
        'limit': '1',
      });
      final response = await http.get(
        uri,
        headers: {'Accept': 'application/json'},
      );
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body);
      if (decoded is! List || decoded.isEmpty) return null;

      final first = decoded.first as Map<String, dynamic>;
      final lat = double.tryParse(first['lat']?.toString() ?? '');
      final lon = double.tryParse(first['lon']?.toString() ?? '');
      if (lat == null || lon == null) return null;

      return LatLng(lat, lon);
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _focusPoint(LatLng point, {double zoom = 14.0}) {
    setState(() => _currentCenter = point);
    _mapController.move(point, zoom);
  }

  String _formatTime(DateTime dt) {
    dt = dt.toLocal();
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.month}/${dt.day}/${dt.year} • $hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<ReminderProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _syncReminderPins(
          provider.reminders.where((r) => r.userId == auth.user?.uid).toList(),
        );
      }
    });

    final markers = <Marker>[
      if (_userLocation != null)
        Marker(
          point: _userLocation!,
          width: 40,
          height: 40,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(Icons.my_location, color: Colors.blue, size: 24),
            ),
          ),
        ),
      ..._pins.map((pin) {
        final isSelected =
            _selectedPin?.reminder.eventId == pin.reminder.eventId;
        return Marker(
          point: pin.point,
          width: 48,
          height: 48,
          child: GestureDetector(
            onTap: () {
              setState(() => _selectedPin = pin);
              _focusPoint(pin.point, zoom: 15.0);
            },
            child: Icon(
              Icons.location_on,
              size: isSelected ? 44 : 36,
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Colors.redAccent,
            ),
          ),
        );
      }),
    ];

    return Scaffold(
      appBar: AppHeader(username: auth.username),
      drawer: AppDrawer(username: auth.username, email: auth.email),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Current Location',
        onPressed: _isLocating ? null : () => _locateUser(moveCamera: true),
        child: const Icon(Icons.my_location),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentCenter,
              initialZoom: 13.0,
              onTap: (_, _) => setState(() => _selectedPin = null),
            ),
            children: [
              TileLayer(
                urlTemplate: _tileUrl,
                userAgentPackageName: _packageName,
              ),
              MarkerLayer(markers: markers),
              const Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: EdgeInsets.all(4),
                  child: ColoredBox(
                    color: Colors.white,
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 11, color: Colors.black87),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_statusMessage != null)
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Material(
                elevation: 2,
                borderRadius: BorderRadius.circular(8),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Text(
                    _statusMessage!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
            ),
          if (_selectedPin != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 36,
              child: Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedPin!.reminder.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _selectedPin!.reminder.location,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatTime(_selectedPin!.reminder.timeInfo),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () =>
                                setState(() => _selectedPin = null),
                            child: const Text('Close'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ReminderDetailsScreen(
                                    eventId: _selectedPin!.reminder.eventId,
                                  ),
                                ),
                              );
                            },
                            child: const Text('View Details'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
