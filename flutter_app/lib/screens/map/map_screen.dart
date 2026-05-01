import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../services/api_service.dart';
import '../../services/location_service.dart';
import '../../utils/constants.dart';
import '../../widgets/ev_widgets.dart';
import '../../models/station_model.dart';
import 'station_detail_sheet.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapCtrl;
  LatLng _userPos = const LatLng(19.0760, 72.8777);
  Set<Marker> _markers = {};
  List<StationModel> _stations = [];
  bool _loading = true;

  @override void initState() { super.initState(); _init(); }

  Future<void> _init() async {
    final pos = await LocationService.getCurrentLocation();
    if (pos != null) _userPos = LatLng(pos.latitude, pos.longitude);
    await _loadStations();
  }

  Future<void> _loadStations() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getNearbyStations(_userPos.latitude, _userPos.longitude);
      final list = (data['stations'] as List).map((s) => StationModel.fromJson(s)).toList();
      setState(() { _stations = list; _buildMarkers(); _loading = false; });
    } catch (_) { setState(() => _loading = false); }
  }

  void _buildMarkers() {
    final markers = <Marker>{
      Marker(markerId: const MarkerId('user'), position: _userPos,
        infoWindow: const InfoWindow(title: 'You are here'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure)),
    };
    for (final s in _stations) {
      final avail = s.availableSlots; final total = s.totalSlots;
      final hue = avail == 0 ? BitmapDescriptor.hueRed
          : avail < total / 2 ? BitmapDescriptor.hueYellow
          : BitmapDescriptor.hueGreen;
      markers.add(Marker(
        markerId: MarkerId('s_${s.id}'),
        position: LatLng(s.lat, s.lng),
        infoWindow: InfoWindow(title: s.name,
            snippet: '${s.availableSlots}/${s.totalSlots} slots • ₹${s.pricePerKwh}/kWh'),
        icon: BitmapDescriptor.defaultMarkerWithHue(hue),
        onTap: () => _showStationDetail(s),
      ));
    }
    setState(() => _markers = markers);
  }

  void _showStationDetail(StationModel s) => showModalBottomSheet(
    context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
    builder: (_) => StationDetailSheet(station: s));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('EV Charging Map'),
      actions: [
        IconButton(icon: const Icon(Icons.my_location), onPressed: () {
          _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(_userPos, 13));
        }),
        IconButton(icon: const Icon(Icons.refresh), onPressed: _loadStations),
      ],
    ),
    body: Stack(children: [
      GoogleMap(
        initialCameraPosition: CameraPosition(target: _userPos, zoom: 12),
        markers: _markers,
        myLocationEnabled: true, myLocationButtonEnabled: false,
        zoomControlsEnabled: false, mapToolbarEnabled: false,
        onMapCreated: (c) { _mapCtrl = c; _setMapStyle(c); },
      ),
      if (_loading) const Positioned(top: 16, left: 0, right: 0,
        child: Center(child: CircularProgressIndicator(color: kPrimary))),

      // Legend
      Positioned(bottom: 16, left: 16, child: GlowCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
          children: const [
            Text('Legend', style: TextStyle(color: kTextSecondary, fontSize: 11)),
            SizedBox(height: 4),
            _LegendItem(color: Colors.green, label: 'Available'),
            _LegendItem(color: Colors.yellow, label: 'Busy'),
            _LegendItem(color: Colors.red, label: 'Full'),
          ]),
      )),

      // Station count
      Positioned(top: 16, left: 16, child: GlowCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text('${_stations.length} stations nearby',
            style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w600, fontSize: 13)),
      )),
    ]),

    // Station list bottom
    bottomSheet: _stations.isEmpty ? null : Container(
      height: 100, color: kSurface,
      child: ListView.builder(
        scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(8),
        itemCount: _stations.length,
        itemBuilder: (_, i) {
          final s = _stations[i];
          return GestureDetector(
            onTap: () {
              _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(LatLng(s.lat, s.lng), 15));
              _showStationDetail(s);
            },
            child: Container(
              width: 180, margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: kSurface2,
                  borderRadius: BorderRadius.circular(kRadius),
                  border: Border.all(color: kBorder)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name, style: const TextStyle(color: kTextPrimary,
                    fontWeight: FontWeight.w600, fontSize: 12),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(children: [
                  Icon(Icons.circle, size: 8,
                      color: s.availableSlots > 0 ? kAccent : kDanger),
                  const SizedBox(width: 4),
                  Text('${s.availableSlots}/${s.totalSlots} slots',
                      style: kCaption.copyWith(fontSize: 11)),
                ]),
                Text('${s.distanceKm?.toStringAsFixed(1) ?? '—'} km • ₹${s.pricePerKwh}/kWh',
                    style: kCaption.copyWith(fontSize: 10)),
              ]),
            ),
          );
        },
      ),
    ),
  );

  void _setMapStyle(GoogleMapController c) {
    c.setMapStyle('''[{"elementType":"geometry","stylers":[{"color":"#0a0e1a"}]},
    {"elementType":"labels.text.fill","stylers":[{"color":"#7b8fa6"}]},
    {"elementType":"labels.text.stroke","stylers":[{"color":"#0a0e1a"}]},
    {"featureType":"road","elementType":"geometry","stylers":[{"color":"#111827"}]},
    {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0d2137"}]}]''');
  }
}

class _LegendItem extends StatelessWidget {
  final Color color; final String label;
  const _LegendItem({required this.color, required this.label});
  @override Widget build(BuildContext context) => Row(children: [
    Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(color: kTextSecondary, fontSize: 11)),
  ]);
}
