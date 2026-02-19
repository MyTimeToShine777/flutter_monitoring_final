import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import '../../services/firebase_service.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class LocationScreen extends StatefulWidget {
  final String deviceId;
  const LocationScreen({super.key, required this.deviceId});

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirebaseService _firebaseService = FirebaseService();
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  Set<Circle> _circles = {};
  LocationData? _currentLocation;
  List<LocationData> _locationHistory = [];
  List<Geofence> _geofences = [];
  List<GeofenceEvent> _geofenceEvents = [];
  bool _isLoading = true;
  StreamSubscription? _locationSub;
  StreamSubscription? _historySub;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadLocationData();
    _loadGeofences();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _locationSub?.cancel();
    _historySub?.cancel();
    super.dispose();
  }

  void _loadLocationData() {
    // Live stream for current location
    _locationSub = _firebaseService
        .getLocationStream(widget.deviceId)
        .listen((location) {
      if (mounted) {
        setState(() {
          _currentLocation = location;
          _isLoading = false;
        });
        _updateMapMarkers();
      }
    }, onError: (_) {
      if (mounted) setState(() => _isLoading = false);
    });

    // Live stream for location history
    _historySub = _firebaseService
        .getLocationHistoryStream(widget.deviceId)
        .listen((history) {
      if (mounted) {
        setState(() {
          _locationHistory = history;
          if (_currentLocation == null && history.isNotEmpty) {
            _currentLocation = history.first;
          }
          _isLoading = false;
        });
        _updateMapMarkers();
      }
    });
  }

  void _loadGeofences() {
    _firebaseService.getGeofencesStream(widget.deviceId).listen((geofences) {
      if (mounted) {
        setState(() => _geofences = geofences);
        _updateMapMarkers();
      }
    });
    _firebaseService
        .getGeofenceEventsStream(widget.deviceId)
        .listen((events) {
      if (mounted) setState(() => _geofenceEvents = events);
    });
  }

  void _updateMapMarkers() {
    if (_currentLocation == null) return;

    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('current_location'),
        position:
            LatLng(_currentLocation!.latitude, _currentLocation!.longitude),
        infoWindow: InfoWindow(
          title: 'Current Location',
          snippet: _currentLocation!.address ?? 'Unknown',
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ),
    };

    final circles = <Circle>{
      Circle(
        circleId: const CircleId('accuracy'),
        center:
            LatLng(_currentLocation!.latitude, _currentLocation!.longitude),
        radius: _currentLocation!.accuracy,
        fillColor: AppTheme.primaryColor.withOpacity(0.1),
        strokeColor: AppTheme.primaryColor,
        strokeWidth: 1,
      ),
    };

    for (final geofence in _geofences) {
      final color = geofence.type == 'safe' ? AppTheme.success : AppTheme.error;
      circles.add(Circle(
        circleId: CircleId('geofence_${geofence.id}'),
        center: LatLng(geofence.latitude, geofence.longitude),
        radius: geofence.radius,
        fillColor: color.withOpacity(0.15),
        strokeColor: color,
        strokeWidth: 2,
      ));
      markers.add(Marker(
        markerId: MarkerId('geofence_marker_${geofence.id}'),
        position: LatLng(geofence.latitude, geofence.longitude),
        infoWindow: InfoWindow(
          title: geofence.name,
          snippet:
              '${geofence.type == 'safe' ? 'Safe Zone' : 'Restricted Zone'} • ${geofence.radius.toInt()}m',
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          geofence.type == 'safe'
              ? BitmapDescriptor.hueGreen
              : BitmapDescriptor.hueRed,
        ),
      ));
    }

    setState(() {
      _markers = markers;
      _circles = circles;
    });

    _mapController?.animateCamera(
      CameraUpdate.newLatLng(
        LatLng(_currentLocation!.latitude, _currentLocation!.longitude),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const ClayLoadingState();

    return Container(
      color: AppTheme.clayBackground,
      child: Column(
        children: [
          // Clay sub-tab bar
          Container(
            margin: EdgeInsets.all(12.w),
            decoration: AppTheme.claySunken(radius: 14),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              labelColor: Colors.white,
              unselectedLabelColor: AppTheme.textSecondaryLight,
              dividerColor: Colors.transparent,
              padding: const EdgeInsets.all(4),
              tabs: const [
                Tab(text: 'Map'),
                Tab(text: 'Geofences'),
                Tab(text: 'Events'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildMapTab(),
                _buildGeofencesTab(),
                _buildEventsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapTab() {
    return Stack(
      children: [
        Column(
          children: [
            Expanded(
              flex: 2,
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: 12.w),
                decoration: AppTheme.clayRaised(radius: 16),
                clipBehavior: Clip.antiAlias,
                child: GoogleMap(
                  initialCameraPosition: const CameraPosition(
                    target: LatLng(37.7749, -122.4194),
                    zoom: 14,
                  ),
                  markers: _markers,
                  circles: _circles,
                  myLocationEnabled: false,
                  zoomControlsEnabled: true,
                  onMapCreated: (controller) {
                    _mapController = controller;
                    if (_currentLocation != null) {
                      controller.animateCamera(
                        CameraUpdate.newLatLng(
                          LatLng(_currentLocation!.latitude,
                              _currentLocation!.longitude),
                        ),
                      );
                    }
                  },
                ),
              ),
            ),
            SizedBox(height: 8.h),
            _buildLocationInfo(),
          ],
        ),
        Positioned(
          right: 24.w,
          bottom: 220.h,
          child: GestureDetector(
            onTap: _showAddGeofenceDialog,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.add_location_alt_rounded,
                  color: Colors.white, size: 24),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLocationInfo() {
    if (_currentLocation == null) {
      return const ClayEmptyState(
        icon: Icons.location_off_rounded,
        title: 'No Location Data',
      );
    }

    return Container(
      margin: EdgeInsets.all(12.w),
      padding: EdgeInsets.all(16.w),
      decoration: AppTheme.clayRaised(radius: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClayAvatar(
                color: AppTheme.success,
                child: const Icon(Icons.location_on_rounded,
                    color: Colors.white, size: 20),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current Location',
                      style: TextStyle(
                          fontSize: 12.sp,
                          color: AppTheme.textSecondaryLight),
                    ),
                    Text(
                      _currentLocation!.address ?? 'Unknown Address',
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimaryLight,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildLocationDetail(
                  'Latitude',
                  _currentLocation!.latitude.toStringAsFixed(6)),
              _buildGradientDivider(),
              _buildLocationDetail(
                  'Longitude',
                  _currentLocation!.longitude.toStringAsFixed(6)),
              _buildGradientDivider(),
              _buildLocationDetail(
                  'Accuracy',
                  '${_currentLocation!.accuracy.toStringAsFixed(0)}m'),
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            'Last updated: ${DateFormat('MMM d, h:mm a').format(_currentLocation!.timestamp)}',
            style: TextStyle(
                fontSize: 11.sp, color: AppTheme.textSecondaryLight),
          ),
        ],
      ),
    );
  }

  Widget _buildGradientDivider() {
    return Container(
      width: 1,
      height: 30.h,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.textSecondaryLight.withOpacity(0),
            AppTheme.textSecondaryLight.withOpacity(0.3),
            AppTheme.textSecondaryLight.withOpacity(0),
          ],
        ),
      ),
    );
  }

  Widget _buildGeofencesTab() {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.all(12.w),
          child: GestureDetector(
            onTap: _showAddGeofenceDialog,
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 14.h),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.3),
                    offset: const Offset(0, 4),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_location_alt_rounded,
                      color: Colors.white, size: 20),
                  SizedBox(width: 8.w),
                  Text(
                    'Add Geofence',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: _geofences.isEmpty
              ? const ClayEmptyState(
                  icon: Icons.fence_rounded,
                  title: 'No Geofences Set',
                  subtitle: 'Create safe or restricted zones',
                )
              : ListView.builder(
                  padding: EdgeInsets.only(bottom: 8.h),
                  itemCount: _geofences.length,
                  itemBuilder: (context, index) {
                    final geofence = _geofences[index];
                    final isSafe = geofence.type == 'safe';
                    final color = isSafe ? AppTheme.success : AppTheme.error;

                    return Dismissible(
                      key: Key(geofence.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        margin: EdgeInsets.symmetric(
                            horizontal: 16.w, vertical: 5.h),
                        padding: EdgeInsets.only(right: 20.w),
                        decoration: BoxDecoration(
                          color: AppTheme.error,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.delete_rounded,
                            color: Colors.white),
                      ),
                      onDismissed: (_) {
                        _firebaseService.deleteGeofence(
                            widget.deviceId, geofence.id);
                      },
                      child: ClayListTile(
                        onTap: () {
                          _tabController.animateTo(0);
                          _mapController?.animateCamera(
                            CameraUpdate.newLatLngZoom(
                              LatLng(
                                  geofence.latitude, geofence.longitude),
                              16,
                            ),
                          );
                        },
                        leading: ClayAvatar(
                          color: color,
                          child: Icon(
                            isSafe
                                ? Icons.shield_rounded
                                : Icons.warning_rounded,
                            color: color,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          geofence.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15.sp,
                            color: AppTheme.textPrimaryLight,
                          ),
                        ),
                        subtitle: Text(
                          '${isSafe ? 'Safe Zone' : 'Restricted'} • ${geofence.radius.toInt()}m radius',
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: AppTheme.textSecondaryLight,
                          ),
                        ),
                        trailing: Icon(Icons.chevron_right_rounded,
                            color: AppTheme.textSecondaryLight),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEventsTab() {
    if (_geofenceEvents.isEmpty) {
      return const ClayEmptyState(
        icon: Icons.event_rounded,
        title: 'No Geofence Events',
        subtitle: 'Events will appear when zones are crossed',
      );
    }

    return ListView.builder(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      itemCount: _geofenceEvents.length,
      itemBuilder: (context, index) {
        final event = _geofenceEvents[index];
        final isEnter = event.eventType == 'enter';
        final color = isEnter ? AppTheme.success : AppTheme.warning;

        return ClayListTile(
          leading: ClayAvatar(
            color: color,
            child: Icon(
              isEnter ? Icons.login_rounded : Icons.logout_rounded,
              color: color,
              size: 20,
            ),
          ),
          title: Text(
            '${event.eventLabel} ${event.geofenceName}',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14.sp,
              color: AppTheme.textPrimaryLight,
            ),
          ),
          subtitle: Text(
            DateFormat('MMM d, h:mm a').format(event.timestamp),
            style: TextStyle(
                fontSize: 12.sp, color: AppTheme.textSecondaryLight),
          ),
        );
      },
    );
  }

  Widget _buildLocationDetail(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
              fontSize: 11.sp, color: AppTheme.textSecondaryLight),
        ),
        SizedBox(height: 4.h),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.sp,
            color: AppTheme.textPrimaryLight,
          ),
        ),
      ],
    );
  }

  void _showAddGeofenceDialog() {
    final nameController = TextEditingController();
    double radius = 200;
    String type = 'safe';
    final defaultLat = _currentLocation?.latitude ?? 37.7749;
    final defaultLng = _currentLocation?.longitude ?? -122.4194;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: AppTheme.clayBase,
          title: const Text('Add Geofence',
              style: TextStyle(fontWeight: FontWeight.w700)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  decoration: AppTheme.claySunken(radius: 14),
                  child: TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      hintText: 'e.g. Home, School',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Container(
                  decoration: AppTheme.claySunken(radius: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: DropdownButtonFormField<String>(
                    value: type,
                    decoration: const InputDecoration(
                      labelText: 'Zone Type',
                      border: InputBorder.none,
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'safe', child: Text('🟢 Safe Zone')),
                      DropdownMenuItem(
                          value: 'restricted',
                          child: Text('🔴 Restricted Zone')),
                    ],
                    onChanged: (v) =>
                        setDialogState(() => type = v ?? 'safe'),
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'Radius: ${radius.toInt()}m',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimaryLight),
                ),
                Slider(
                  value: radius,
                  min: 50,
                  max: 2000,
                  divisions: 39,
                  activeColor: AppTheme.primaryColor,
                  label: '${radius.toInt()}m',
                  onChanged: (v) => setDialogState(() => radius = v),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Centered at device\'s current location\n(${defaultLat.toStringAsFixed(4)}, ${defaultLng.toStringAsFixed(4)})',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12.sp,
                      color: AppTheme.textSecondaryLight),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) return;
                final geofence = Geofence(
                  id: '',
                  name: nameController.text.trim(),
                  latitude: defaultLat,
                  longitude: defaultLng,
                  radius: radius,
                  type: type,
                  notifyOnEnter: true,
                  notifyOnExit: true,
                  createdAt: DateTime.now(),
                  isActive: true,
                );
                await _firebaseService.addGeofence(
                    widget.deviceId, geofence);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}
