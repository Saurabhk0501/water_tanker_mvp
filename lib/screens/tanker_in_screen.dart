import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../models/app_user.dart';
import '../services/firestore_service.dart';

class TankerInScreen extends StatefulWidget {
  final AppUser user;

  const TankerInScreen({super.key, required this.user});

  @override
  State<TankerInScreen> createState() => _TankerInScreenState();
}

class _TankerInScreenState extends State<TankerInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tankerNumberController = TextEditingController();

  final _firestore = FirestoreService();
  final _picker = ImagePicker();

  File? _inPhoto;
  bool _isLoading = false;

  String _selectedFirmName = 'Shri Samarth - Driver Aana';
  String _selectedQuantity = '7000L';
  String _selectedLocation = 'Block-1';

  final List<String> _firmNames = [
    'Shri Samarth - Driver Aana',
    'Shri Samarth - Driver Setu',
    'Shri Samarth - Driver Akash',
    'Shri Samarth - Driver Deepak',
    'Shri Samarth - Driver 5',
    'Shri Samarth - Driver Aana 6',
    'Ubale Water Suppliers',
    'Vishal (Bapu) Satv',
    'Akash Water Suppliers',
    'Omkar Water Suppliers',
    'Papu Satav Water Suppliers',
    'Other-1',
    'Other-2',
    'Other-3',
  ];

  final List<String> _quantities = [
  '7000L',
  '9000L',
  '10000L',
  '11000L',
  '20000L',
  '30000L',
  'Other',
];

  final List<String> _locations = [
    'Block-1',
    'Block-2',
    'Block-3',
    'Other-4',
  ];

  @override
  void dispose() {
    _tankerNumberController.dispose();
    super.dispose();
  }

  Future<void> _capturePhoto() async {
    final XFile? photo = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 70,
    );

    if (photo != null) {
      setState(() {
        _inPhoto = File(photo.path);
      });
    }
  }

  Future<Position> _getLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception('Location service बंद आहे. कृपया GPS ON करा.');
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw Exception('Location permission नाही.');
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permission permanently denied आहे.');
    }

    return Geolocator.getCurrentPosition();
  }

  Future<String?> _uploadPhoto(File file, String visitId) async {
    try {
      final fileName = DateTime.now().millisecondsSinceEpoch.toString();

      final ref = FirebaseStorage.instance
          .ref()
          .child('tanker_photos')
          .child(visitId)
          .child('in_$fileName.jpg');

      await ref.putFile(file);
      return await ref.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  void _showCustomQuantityDialog() {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Custom Quantity'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Quantity टाका',
              hintText: 'Example: 15000',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (controller.text.trim().isNotEmpty) {
                  setState(() {
                    _selectedQuantity = '${controller.text.trim()}L';
                  });
                  Navigator.pop(ctx);
                }
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_inPhoto == null) {
      _showMessage('📸 Tanker चा फोटो घ्या');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final position = await _getLocation();

      final visitId = await _firestore.createTankerVisit(
        firmName: _selectedFirmName,
        tankerNumber: _tankerNumberController.text.trim(),
        quantity: _selectedQuantity,
        location: _selectedLocation,
        inLat: position.latitude,
        inLng: position.longitude,
        createdBy: widget.user.uid,
      );

      final photoUrl = await _uploadPhoto(_inPhoto!, visitId);

      if (photoUrl != null) {
        await _firestore.updateInPhoto(visitId, photoUrl);
      }

      if (!mounted) return;

      setState(() => _isLoading = false);
      _showMessage('✅ Tanker IN entry save झाली!');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);
      _showMessage('Error: $e');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Shree Samarth Enterprises',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              '🚛 Tanker IN Entry',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white70,
              ),
            ),
          ],
        ),
        backgroundColor: Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _card(
                '📋 Tanker Details',
                [
                  DropdownButtonFormField<String>(
                    value: _selectedFirmName,
                    isExpanded: true,
                    decoration: _dropdownDecoration(
                      'Firm Name',
                      Icons.business,
                    ),
                    items: _firmNames.map((name) {
                      return DropdownMenuItem<String>(
                        value: name,
                        child: Text(
                          name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedFirmName = value;
                        });
                      }
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Firm Name select करा';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _tankerNumberController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: _dropdownDecoration(
                      'Tanker Number',
                      Icons.local_shipping,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Tanker Number required';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    value: _selectedQuantity,
                    isExpanded: true,
                    decoration: _dropdownDecoration(
                      'Quantity',
                      Icons.water_drop,
                    ),
                    items: _quantities.map((quantity) {
                      return DropdownMenuItem<String>(
                        value: quantity,
                        child: Text(quantity),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;

                      if (value == 'Other') {
                        _showCustomQuantityDialog();
                      } else {
                        setState(() {
                          _selectedQuantity = value;
                        });
                      }
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Quantity select करा';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    value: _selectedLocation,
                    isExpanded: true,
                    decoration: _dropdownDecoration(
                      'Location / Block',
                      Icons.location_on,
                    ),
                    items: _locations.map((location) {
                      return DropdownMenuItem<String>(
                        value: location,
                        child: Text(location),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedLocation = value;
                        });
                      }
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Location select करा';
                      }
                      return null;
                    },
                  ),
                ],
              ),

              const SizedBox(height: 16),

              _card(
                '📸 Tanker IN Photo',
                [
                  _inPhoto != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            _inPhoto!,
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Container(
                          height: 130,
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.camera_alt,
                                  size: 40,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Photo नाही',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _capturePhoto,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Camera उघडा'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1565C0),
                        side: const BorderSide(color: Color(0xFF1565C0)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _submit,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.check_circle),
                  label: Text(
                    _isLoading ? 'Saving...' : '✅ Submit IN Time',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1565C0),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _dropdownDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF1565C0)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: Color(0xFF1565C0),
          width: 2,
        ),
      ),
    );
  }

  Widget _card(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Color(0xFF1565C0),
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}