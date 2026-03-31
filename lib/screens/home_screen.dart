import 'package:flutter/material.dart';
import '/services/location_service.dart';
import '/services/checkin_service.dart';
import 'history_screen.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.title});

  final String title;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MapController _mapController = MapController();

  String locationText = 'No location.';
  String statusText = 'Checking...';

  double? currentLat;
  double? currentLng;

  int totalPoints = 0;

  final List<Map<String, dynamic>> fairs = [
    {
      "name": "Education Fair",
      "location": "Southern University College",
      "lat": 1.533333,
      "lng": 103.681667,
      "radius": 200.0,
      "points": 10,
    },
    {
      "name": "Career Expo",
      "location": "UTM Johor Bahru",
      "lat": 1.558433,
      "lng": 103.638367,
      "radius": 200.0,
      "points": 15,
    },
    {
      "name": "Job Fair",
      "location": "Sutera Mall",
      "lat": 1.517651,
      "lng": 103.671549,
      "radius": 200.0,
      "points": 20,
    },
  ];

  Map<String, dynamic>? nearestFair;

  @override
  void initState() {
    super.initState();
    _getLocation();
    _loadTotalPoints();
  }

  Future<void> _loadTotalPoints() async {
    final points = await CheckInService.getTotalPoints();
    setState(() {
      totalPoints = points;
    });
  }

  Map<String, dynamic> _findNearestFair(double userLat, double userLng) {
    final locationService = LocationService();

    Map<String, dynamic> nearest = fairs.first;
    double minDistance = locationService.calculateDistance(
      userLat,
      userLng,
      nearest["lat"],
      nearest["lng"],
    );

    for (var fair in fairs) {
      double distance = locationService.calculateDistance(
        userLat,
        userLng,
        fair["lat"],
        fair["lng"],
      );

      if (distance < minDistance) {
        minDistance = distance;
        nearest = fair;
      }
    }

    return nearest;
  }

  Future<void> _getLocation() async {
    setState(() {
      locationText = "Getting location...";
      statusText = "Checking...";
    });

    try {
      final locationService = LocationService();

      final position = await locationService.getCurrentLocation();
      final address = await locationService.getAddressFromCoordinates(position);

      final fair = _findNearestFair(position.latitude, position.longitude);

      final isAtFair = locationService.isWithinRadius(
        position.latitude,
        position.longitude,
        fair["lat"],
        fair["lng"],
        fair["radius"],
      );

      _mapController.move(
        LatLng(position.latitude, position.longitude),
        16,
      );

      setState(() {
        currentLat = position.latitude;
        currentLng = position.longitude;
        locationText = address;
        nearestFair = fair;
        statusText = isAtFair ? "At Fair" : "Not At Fair";
      });
    } catch (e) {
      setState(() {
        locationText = "Error getting location";
        statusText = "Unable to validate";
      });
    }
  }

  Future<void> joinFair() async {
    if (currentLat == null || currentLng == null || nearestFair == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Location not ready")),
      );
      return;
    }

    final locationService = LocationService();

    final isAtFair = locationService.isWithinRadius(
      currentLat!,
      currentLng!,
      nearestFair!["lat"],
      nearestFair!["lng"],
      nearestFair!["radius"],
    );

    if (!isAtFair) {
      setState(() {
        statusText = "Not At Fair";
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Center(
            child: Text("Join Fair Unsuccessful: Outside Fair Area"),
          ),
        ),
      );
      return;
    }

    bool alreadyJoined = await CheckInService.hasCheckedInToday(
      nearestFair!["name"],
    );

    if (alreadyJoined) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Center(
            child: Text("You have already joined this fair today"),
          ),
        ),
      );
      return;
    }

    await CheckInService.addCheckIn(
      nearestFair!["name"],
      nearestFair!["location"],
      nearestFair!["points"],
    );

    final updatedPoints = await CheckInService.getTotalPoints();

    setState(() {
      statusText = "At Fair";
      totalPoints = updatedPoints;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Center(child: Text("Join Fair Successful"))),
    );
  }

  Widget _infoRow(IconData icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.indigo, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final fairLat = nearestFair?["lat"] ?? 1.533333;
    final fairLng = nearestFair?["lng"] ?? 103.681667;
    final fairRadius = nearestFair?["radius"] ?? 200.0;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        foregroundColor: Colors.white,
        title: const Text(
          "Fair Participation App",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.indigo, Colors.blue],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      backgroundColor: const Color(0xFFF5F7FB),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.indigo, Colors.blue.shade400],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Student Fair Check-In",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    "Check your location and join the nearest fair",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: statusText == "At Fair"
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: statusText == "At Fair"
                            ? Colors.green
                            : Colors.red,
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          statusText == "At Fair"
                              ? Icons.check_circle
                              : Icons.cancel,
                          color: statusText == "At Fair"
                              ? Colors.green
                              : Colors.red,
                          size: 28,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          "Current Status",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          statusText,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: statusText == "At Fair"
                                ? Colors.green
                                : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.orange.shade300,
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.workspace_premium,
                          color: Colors.orange,
                          size: 28,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          "Total Points",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "$totalPoints pts",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            const Text(
              "Live Map",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            Stack(
              children: [
                Container(
                  height: 240,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.hardEdge,
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: LatLng(
                        currentLat ?? fairLat,
                        currentLng ?? fairLng,
                      ),
                      initialZoom: 15,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                        userAgentPackageName:
                            'com.example.fair_participation_app',
                      ),
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: LatLng(fairLat, fairLng),
                            radius: fairRadius,
                            useRadiusInMeter: true,
                            color: Colors.blue.withOpacity(0.2),
                            borderColor: Colors.blue,
                            borderStrokeWidth: 2,
                          ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          ...fairs.map(
                            (fair) => Marker(
                              point: LatLng(fair["lat"], fair["lng"]),
                              width: 30,
                              height: 30,
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.green,
                                size: 30,
                              ),
                            ),
                          ),
                          Marker(
                            point: LatLng(
                              currentLat ?? fairLat,
                              currentLng ?? fairLng,
                            ),
                            width: 32,
                            height: 32,
                            child: const Icon(
                              Icons.person_pin_circle,
                              color: Colors.red,
                              size: 32,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(30),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: () {
                        if (currentLat != null && currentLng != null) {
                          _mapController.move(
                            LatLng(currentLat!, currentLng!),
                            16,
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: const Icon(
                          Icons.my_location,
                          color: Colors.indigo,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.white, Colors.blue.shade50],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.event, color: Colors.indigo),
                      SizedBox(width: 8),
                      Text(
                        "Nearest Fair",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _infoRow(
                    Icons.location_on,
                    "Location",
                    nearestFair?["location"] ?? "-",
                  ),
                  const SizedBox(height: 10),
                  _infoRow(
                    Icons.event_note,
                    "Fair Name",
                    nearestFair?["name"] ?? "-",
                  ),
                  const SizedBox(height: 10),
                  _infoRow(
                    Icons.stars,
                    "Points",
                    "${nearestFair?["points"] ?? "-"} pts",
                  ),
                  const SizedBox(height: 10),
                  _infoRow(
                  Icons.place,
                  "Nearest Fair Location",
                  nearestFair?["location"] ?? "-",
                ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await joinFair();
                },
                icon: const Icon(Icons.check_circle_outline),
                label: const Text("Join Fair Now"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _getLocation,
                      icon: const Icon(Icons.refresh),
                      label: const Text("Refresh"),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const HistoryScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.history),
                      label: const Text("History"),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}