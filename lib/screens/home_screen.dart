import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _address;
  double? _lat;
  double? _lng;
  bool _loadingLocation = true;

  @override
  void initState() {
    super.initState();
    _fetchLocation();
  }

  Future<void> _fetchLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _address = "Location services disabled";
          _loadingLocation = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _address = "Location permission denied";
            _loadingLocation = false;
          });
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _address = "Location permission permanently denied";
          _loadingLocation = false;
        });
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      _lat = position.latitude;
      _lng = position.longitude;

      List<Placemark> placemarks = await placemarkFromCoordinates(_lat!, _lng!);
      Placemark place = placemarks[0];

      setState(() {
        _address =
            "${place.street}, ${place.locality}, ${place.administrativeArea}, ${place.country}";
        _loadingLocation = false;
      });
    } catch (e) {
      setState(() {
        _address = "Error fetching location: $e";
        _loadingLocation = false;
      });
    }
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<void> _sendSOS(String type) async {
    final token = await _getToken();
    if (token == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Not logged in")));
      return;
    }

    try {
      final response = await Dio().post(
        "http://10.0.2.2:3000/api/sos",
        data: {
          "type": type,
          "location": _address ?? "Unknown",
          "lat": _lat,
          "lng": _lng,
        },
        options: Options(headers: {"Authorization": "Bearer $token"}),
      );

      if (response.statusCode == 201) {
        print("✅ SOS sent: ${response.data}");
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("SOS sent successfully!")));
      }
    } catch (e) {
      print("❌ SOS error: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Failed to send SOS")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("SOS App"), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Location display
            Text(
              _loadingLocation
                  ? "Fetching location..."
                  : (_address ?? "Location unavailable"),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),

            // Emergency question
            const Text(
              "Та яаралтай тусламжийн үед байна уу?",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),

            // Big SOS button
            GestureDetector(
              onLongPress: () {
                _sendSOS("General"); // default type
              },
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withOpacity(0.5),
                      blurRadius: 10,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    "SOS",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text("товчийг 3 секундын турш дарна уу"),

            const SizedBox(height: 40),

            // Emergency categories
            const Text(
              "Яаралтай байдал чинь юу вэ?",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            Wrap(
              spacing: 20,
              runSpacing: 20,
              alignment: WrapAlignment.center,
              children: [
                _buildEmergencyOption(Icons.local_hospital, "Эмнэлгийн", () {
                  _sendSOS("Medical");
                }),
                _buildEmergencyOption(Icons.local_fire_department, "Гал", () {
                  _sendSOS("Fire");
                }),
                _buildEmergencyOption(Icons.local_police, "Цагдаа", () {
                  _sendSOS("Police");
                }),
                _buildEmergencyOption(Icons.warning, "Осол", () {
                  _sendSOS("Accident");
                }),
                _buildEmergencyOption(
                  Icons.sentiment_dissatisfied,
                  "Аврах",
                  () {
                    _sendSOS("Rescue");
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyOption(
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.blue.shade100,
            child: Icon(icon, size: 30, color: Colors.blue),
          ),
          const SizedBox(height: 8),
          Text(label),
        ],
      ),
    );
  }
}
