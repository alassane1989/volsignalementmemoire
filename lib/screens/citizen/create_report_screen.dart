import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:hive/hive.dart';

// 🌍 OpenStreetMap
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../models/Moto.dart';
import '../../models/Report.dart';
import '../../services/report_service.dart';
import '../../services/MotoService.dart';

class CreateReportScreen extends StatefulWidget {
  const CreateReportScreen({super.key});

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _nomController = TextEditingController();
  final _emailController = TextEditingController();

  DateTime _dateHeureVol = DateTime.now();
  Moto? _selectedMoto;
  String? _selectedType;
  bool _loading = false;

  final _reportService = ReportService();
  final _motoService = MotoService();

  List<Moto> _motos = [];
  List<String> _photos = [];
  final ImagePicker _picker = ImagePicker();

  GeoPoint? _currentLocation;

  @override
  void initState() {
    super.initState();
    _loadMotos();
    _getLocation();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _nomController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadMotos() async {
    final user = fb.FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final motos = await _motoService.getMotosByUser(user.uid);
    if (mounted) {
      setState(() => _motos = motos);
    }
  }

  Future<void> _pickPhoto() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    final storageRef = FirebaseStorage.instance
        .ref()
        .child("reports/${DateTime.now().millisecondsSinceEpoch}.jpg");

    await storageRef.putFile(File(image.path));
    final url = await storageRef.getDownloadURL();

    if (mounted) {
      setState(() => _photos.add(url));
    }
  }

  void _removePhoto(String url) {
    setState(() => _photos.remove(url));
  }

  Future<GeoPoint> _getLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception("Service localisation désactivé");

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        throw Exception("Permission localisation refusée");
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final geo = GeoPoint(pos.latitude, pos.longitude);
      if (mounted) setState(() => _currentLocation = geo);
      return geo;
    } catch (e) {
      debugPrint("Erreur localisation: $e");
      return const GeoPoint(0, 0);
    }
  }

  Future<void> _selectDateHeure() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dateHeureVol,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateHeureVol),
    );
    if (time == null) return;

    setState(() {
      _dateHeureVol = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<String> _getCityFromLocation(GeoPoint location) async {
    try {
      final placemarks = await placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );

      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        return p.locality ??
            p.subAdministrativeArea ??
            p.administrativeArea ??
            "zone inconnue";
      }
      return "zone inconnue";
    } catch (e) {
      debugPrint("Erreur ville: $e");
      return "zone inconnue";
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final user = fb.FirebaseAuth.instance.currentUser;
    final role = user != null ? "citizen" : "guest";
    final location = _currentLocation ?? await _getLocation();

    if (role == "guest" &&
        (_photos.isEmpty ||
            (_nomController.text.isEmpty &&
                _emailController.text.isEmpty))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Nom/email et une photo sont obligatoires"),
        ),
      );
      return;
    }

    final report = Report(
      id: "",
      userId: user?.uid ?? "",
      role: role,
      nom: role == "guest" ? _nomController.text : null,
      email: role == "guest" ? _emailController.text : null,
      type: _selectedType ?? "",
      description: _descriptionController.text,
      photo: _photos.isNotEmpty ? _photos.first : "",
      photos: _photos,
      motoId: _selectedMoto?.id,
      plaque: _selectedMoto?.immatriculation,
      dateHeureVol: _dateHeureVol,
      localisation: location,
      statut: 'a_verifier',
      createdAt: DateTime.now(),
    );

    setState(() => _loading = true);

    try {
      await _reportService.createReportAuto(report);

      final city = await _getCityFromLocation(location);
      await FirebaseFirestore.instance.collection('notifications').add({
        'title': 'Vol signalé à $city',
        'body': 'Une moto a été volée dans votre zone',
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Signalement créé avec succès")),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("Erreur enregistrement: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Erreur lors de l’enregistrement")),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = fb.FirebaseAuth.instance.currentUser;
    final role = user != null ? "citizen" : "guest";

    return Scaffold(
      appBar: AppBar(title: const Text("Déclarer un vol ou une perte")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              DropdownButtonFormField<String>(
                decoration:
                    const InputDecoration(labelText: "Type de signalement"),
                items: const ["vehicule", "document", "objet", "cambriolage"]
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedType = v),
                validator: (v) => v == null ? "Sélectionnez un type" : null,
              ),

              const SizedBox(height: 16),

              if (_selectedType == "vehicule")
                DropdownButtonFormField<Moto>(
                  decoration:
                      const InputDecoration(labelText: "Moto concernée"),
                  items: _motos
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(
                              "${m.immatriculation} - ${m.marque} ${m.modele}"),
                        ),
                      )
                      .toList(),
                  onChanged: (m) => setState(() => _selectedMoto = m),
                  validator: (v) =>
                      _selectedType == "vehicule" && v == null
                          ? "Sélectionnez une moto"
                          : null,
                ),

              const SizedBox(height: 16),

              if (role == "guest") ...[
                TextFormField(
                  controller: _nomController,
                  decoration: const InputDecoration(labelText: "Nom"),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: "Email"),
                ),
                const SizedBox(height: 16),
              ],

              ListTile(
                title: const Text("Date et heure du vol/perte"),
                subtitle: Text(
                  "${_dateHeureVol.day}/${_dateHeureVol.month}/${_dateHeureVol.year} "
                  "à ${_dateHeureVol.hour}:${_dateHeureVol.minute}",
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: _selectDateHeure,
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: "Description",
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? "Description requise" : null,
              ),

              const SizedBox(height: 24),

              Text("Photos", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),

              Wrap(
                spacing: 8,
                children: [
                  ..._photos.map((url) => Stack(
                        children: [
                          Image.network(url,
                              width: 80, height: 80, fit: BoxFit.cover),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: GestureDetector(
                              onTap: () => _removePhoto(url),
                              child: const Icon(Icons.close,
                                  color: Colors.red, size: 18),
                            ),
                          ),
                        ],
                      )),
                  GestureDetector(
                    onTap: _pickPhoto,
                    child: Container(
                      width: 80,
                      height: 80,
                      color: Colors.grey[300],
                      child: const Icon(Icons.add_a_photo),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              if (_currentLocation != null) ...[
                const Text("Localisation détectée",
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 200,
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: LatLng(
                        _currentLocation!.latitude,
                        _currentLocation!.longitude,
                      ),
                      initialZoom: 15,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                             userAgentPackageName: 'com.example.vol_signalement',
                       // subdomains: const ['a', 'b', 'c'],
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            width: 80,
                            height: 80,
                            point: LatLng(
                              _currentLocation!.latitude,
                              _currentLocation!.longitude,
                            ),
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Envoyer le signalement"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
