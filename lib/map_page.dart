import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();
  final TextEditingController searchController = TextEditingController();

  String? selectedPlace;
  String _searchText = "";

  LatLng? userLocation;
  List<LatLng> routePoints = [];

  // ===================== MAP STYLES =====================
  final List<Map<String, dynamic>> mapStyles = [
    {
      "name": "Light",
      "url": 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png',
      "subdomains": ['a', 'b', 'c', 'd'],
    },
    {
      "name": "Dark",
      "url": 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
      "subdomains": ['a', 'b', 'c', 'd'],
    },
    {
      "name": "OSM",
      "url": 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      "subdomains": [],
    },
  ];

  Map<String, dynamic> selectedMapStyle = {};

  // ===================== PLACES =====================
  final List<Map<String, dynamic>> places = [
    // MONASTIR
    {
      "name": "Ribat of Monastir",
      "point": LatLng(35.7780, 10.8262),
      "icon": Icons.fort,
      "color": Colors.brown,
      "description": "Historic fortress overlooking the Mediterranean Sea."
    },
    {
      "name": "Bourguiba Mausoleum",
      "point": LatLng(35.7771, 10.8250),
      "icon": Icons.account_balance,
      "color": Colors.green,
      "description": "Resting place of Tunisia’s first president."
    },
    {
      "name": "Monastir Marina",
      "point": LatLng(35.7773, 10.8387),
      "icon": Icons.sailing,
      "color": Colors.blueAccent,
      "description": "Luxury marina with cafés and sea views."
    },
    {
      "name": "Falaise Beach",
      "point": LatLng(35.7796, 10.8348),
      "icon": Icons.beach_access,
      "color": Colors.orange,
      "description": "Popular sandy beach in Monastir."
    },
    // SOUSSE
    {
      "name": "Medina of Sousse",
      "point": LatLng(35.8256, 10.6369),
      "icon": Icons.account_balance,
      "color": Colors.deepPurple,
      "description": "UNESCO World Heritage old city of Sousse."
    },
    {
      "name": "Port El Kantaoui",
      "point": LatLng(35.8925, 10.5943),
      "icon": Icons.sailing,
      "color": Colors.blue,
      "description": "Famous tourist marina with resorts."
    },
    // MAHDIA
    {
      "name": "Mahdia Great Mosque",
      "point": LatLng(35.5047, 11.0622),
      "icon": Icons.mosque,
      "color": Colors.green,
      "description": "Historic Fatimid-era mosque."
    },
    {
      "name": "Mahdia Beach",
      "point": LatLng(35.5032, 11.0679),
      "icon": Icons.beach_access,
      "color": Colors.lightBlue,
      "description": "White sand beach with crystal-clear water."
    },
  ];

  // ===================== INIT =====================
  @override
  void initState() {
    super.initState();
    selectedMapStyle = mapStyles[0]; // Default map style
    _getUserLocation();
  }

  // ===================== LOCATION =====================
  Future<void> _getUserLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        userLocation = LatLng(position.latitude, position.longitude);
      });
    } catch (_) {
      // Location disabled or denied → app still works
    }
  }

  // ===================== SEARCH =====================
  List<Map<String, dynamic>> get filteredPlaces {
    if (_searchText.isEmpty) return [];
    return places
        .where((p) =>
            p["name"].toLowerCase().contains(_searchText.toLowerCase()))
        .toList();
  }

  // ===================== ROUTING (OSRM) =====================
  Future<void> fetchRoute(LatLng start, LatLng end) async {
    final url =
        'https://router.project-osrm.org/route/v1/driving/'
        '${start.longitude},${start.latitude};'
        '${end.longitude},${end.latitude}'
        '?overview=full&geometries=geojson';

    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final coords = data['routes'][0]['geometry']['coordinates'] as List;

      setState(() {
        routePoints = coords.map((c) => LatLng(c[1], c[0])).toList();
      });
    }
  }

  // ===================== MAP ACTION =====================
  void goToPlace(Map<String, dynamic> place) {
    _mapController.move(place["point"], 16);

    setState(() {
      selectedPlace = place["name"];
      routePoints.clear();
    });

    if (userLocation != null) {
      fetchRoute(userLocation!, place["point"]);
    }
  }

  double calculateDistance(LatLng a, LatLng b) {
    return const Distance().as(LengthUnit.Kilometer, a, b);
  }

  // ===================== UI =====================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Explore Tunisia"),
        centerTitle: true,
        actions: [
          // MAP STYLE SWITCHER BUTTON
          PopupMenuButton<Map<String, dynamic>>(
            icon: const Icon(Icons.map),
            onSelected: (style) {
              setState(() {
                selectedMapStyle = style;
              });
            },
            itemBuilder: (context) {
              return mapStyles
                  .map(
                    (style) => PopupMenuItem(
                      value: style,
                      child: Text(style['name']),
                    ),
                  )
                  .toList();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: LatLng(35.7648, 10.8407),
              initialZoom: 13,
              maxZoom: 18,
              minZoom: 5,
            ),
            children: [
              // ✅ DYNAMIC TILE LAYER
              TileLayer(
                urlTemplate: selectedMapStyle['url'],
                subdomains: List<String>.from(selectedMapStyle['subdomains'] ?? []),
                userAgentPackageName: 'com.yourcompany.tunisiatourism',
              ),

              // ROUTE (GOOGLE MAPS STYLE)
              if (routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routePoints,
                      strokeWidth: 6,
                      color: Colors.blue,
                    ),
                  ],
                ),

              // MARKERS
              MarkerLayer(
                markers: [
                  ...places.map(
                    (place) => Marker(
                      width: 45,
                      height: 45,
                      point: place["point"],
                      child: GestureDetector(
                        onTap: () => goToPlace(place),
                        child: Icon(
                          place["icon"],
                          size: 38,
                          color: place["color"],
                        ),
                      ),
                    ),
                  ),
                  if (userLocation != null)
                    Marker(
                      width: 40,
                      height: 40,
                      point: userLocation!,
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.blue,
                        size: 30,
                      ),
                    ),
                ],
              ),
            ],
          ),

          // SEARCH BAR
          Positioned(
            top: 15,
            left: 15,
            right: 15,
            child: Column(
              children: [
                Material(
                  elevation: 6,
                  borderRadius: BorderRadius.circular(30),
                  child: TextField(
                    controller: searchController,
                    decoration: const InputDecoration(
                      hintText: "Search places...",
                      prefixIcon: Icon(Icons.search),
                      border: InputBorder.none,
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    onChanged: (v) => setState(() => _searchText = v),
                  ),
                ),
                if (filteredPlaces.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: ListView(
                      shrinkWrap: true,
                      children: filteredPlaces.map((place) {
                        return ListTile(
                          title: Text(place["name"]),
                          onTap: () {
                            goToPlace(place);
                            searchController.clear();
                            setState(() => _searchText = "");
                          },
                        );
                      }).toList(),
                    ),
                  ),
              ],
            ),
          ),

          // INFO CARD
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            left: 0,
            right: 0,
            bottom: selectedPlace != null ? 0 : -260,
            child: _buildInfoCard(),
          ),
        ],
      ),
    );
  }

  // ===================== INFO CARD =====================
  Widget _buildInfoCard() {
    if (selectedPlace == null) return const SizedBox();

    final place = places.firstWhere((p) => p["name"] == selectedPlace);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            place["name"],
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(place["description"]),
          if (userLocation != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                "Distance: ${calculateDistance(userLocation!, place["point"]).toStringAsFixed(2)} km",
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
        ],
      ),
    );
  }
}
