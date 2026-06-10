import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:intl/intl.dart';
import '../services/firestore_service.dart';

class VisitDetailScreen extends StatefulWidget {
  final String visitId;
  final Map<String, dynamic> visitData;
  const VisitDetailScreen({
    super.key,
    required this.visitId,
    required this.visitData,
  });

  @override
  State<VisitDetailScreen> createState() => _VisitDetailScreenState();
}

class _VisitDetailScreenState extends State<VisitDetailScreen> {
  File? _outPhoto;
  bool _isLoading = false;
  final _picker = ImagePicker();
  final _firestore = FirestoreService();

  Future<void> _capturePhoto() async {
    final XFile? photo = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 70,
    );
    if (photo != null) setState(() => _outPhoto = File(photo.path));
  }

  Future<String?> _uploadPhoto(File file) async {
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('tanker_photos/${widget.visitId}/out_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref.putFile(file);
      return await ref.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  Future<void> _submitOut() async {
    if (_outPhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('📸 OUT फोटो घ्या'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission नाही');
      }
      final position = await Geolocator.getCurrentPosition();
      final String? photoUrl = await _uploadPhoto(_outPhoto!);
      await _firestore.completeTankerVisit(
        visitId: widget.visitId,
        outLat: position.latitude,
        outLng: position.longitude,
        outPhotoUrl: photoUrl ?? '',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Tanker OUT complete!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _fmt(dynamic ts) {
    if (ts == null) return 'N/A';
    return DateFormat('dd MMM yyyy, hh:mm a').format((ts as Timestamp).toDate());
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.visitData;
    final done = d['status'] == 'completed';

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        title: Text(
          done ? '✅ Visit Complete' : '🔄 Pending OUT',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor:
            done ? const Color(0xFF2E7D32) : const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // IN Details
            _infoCard('🟢 Tanker IN Details', const Color(0xFF1565C0), [
              _row('Firm Name', d['firmName'] ?? ''),
              _row('Tanker No.', d['tankerNumber'] ?? ''),
              _row('Quantity', d['quantity'] ?? ''),
              _row('Location', d['location'] ?? ''),
              _row('IN Time', _fmt(d['inTime'])),
              _row('IN GPS',
                  '${d['inLat']?.toStringAsFixed(4)}, ${d['inLng']?.toStringAsFixed(4)}'),
            ]),

            if (d['inPhotoUrl'] != null &&
                d['inPhotoUrl'].toString().isNotEmpty) ...[
              const SizedBox(height: 16),
              _photoCard('📸 IN Photo', d['inPhotoUrl']),
            ],

            const SizedBox(height: 16),

            if (!done) ...[
              _infoCard('🔴 Tanker OUT Entry', Colors.red, [
                _outPhoto != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(_outPhoto!,
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover))
                    : Container(
                        height: 120,
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.camera_alt,
                                  size: 40, color: Colors.grey),
                              Text('OUT Photo नाही'),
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
                    label: const Text('OUT Photo घ्या'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _submitOut,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.logout),
                  label: Text(
                    _isLoading ? 'Saving...' : '🔴 Submit OUT Time',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ] else ...[
              _infoCard('🔴 Tanker OUT Details', Colors.red, [
                _row('OUT Time', _fmt(d['outTime'])),
                _row('OUT GPS',
                    '${d['outLat']?.toStringAsFixed(4)}, ${d['outLng']?.toStringAsFixed(4)}'),
              ]),
              if (d['outPhotoUrl'] != null &&
                  d['outPhotoUrl'].toString().isNotEmpty) ...[
                const SizedBox(height: 16),
                _photoCard('📸 OUT Photo', d['outPhotoUrl']),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoCard(String title, Color color, List<Widget> children) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15, color: color)),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      );

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 100,
              child: Text(label,
                  style: const TextStyle(
                      color: Colors.grey, fontWeight: FontWeight.w500)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );

  Widget _photoCard(String title, String url) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF1565C0))),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                url,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const Center(child: Text('Photo load नाही झाला')),
              ),
            ),
          ],
        ),
      );
}