import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ExportScreen extends StatefulWidget {
  final String userId;
  const ExportScreen({super.key, required this.userId});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  bool _isLoading = false;
  String _status = '';

  Future<void> _exportToExcel() async {
    setState(() {
      _isLoading = true;
      _status = 'Data fetch करत आहे...';
    });

    try {
      // ✅ orderBy काढला — index नाही लागत
      final snapshot = await FirebaseFirestore.instance
          .collection('tanker_visits')
          .where('createdBy', isEqualTo: widget.userId)
          .get();

      final excel = Excel.createExcel();
      final sheet = excel['Tanker Records'];

      sheet.appendRow([
        TextCellValue('Sr.No'),
        TextCellValue('Firm Name'),
        TextCellValue('Tanker Number'),
        TextCellValue('Quantity'),
        TextCellValue('Location'),
        TextCellValue('IN Time'),
        TextCellValue('OUT Time'),
        TextCellValue('Status'),
        TextCellValue('IN GPS'),
        TextCellValue('OUT GPS'),
      ]);

      // Sort by inTime locally
      final docs = snapshot.docs.toList();
      docs.sort((a, b) {
        final aTime = (a.data()['inTime'] as Timestamp?)?.toDate();
        final bTime = (b.data()['inTime'] as Timestamp?)?.toDate();
        if (aTime == null || bTime == null) return 0;
        return bTime.compareTo(aTime);
      });

      int sr = 1;
      for (final doc in docs) {
        final d = doc.data();
        final inTime = d['inTime'] != null
            ? DateFormat('dd/MM/yyyy HH:mm')
                .format((d['inTime'] as Timestamp).toDate())
            : '';
        final outTime = d['outTime'] != null
            ? DateFormat('dd/MM/yyyy HH:mm')
                .format((d['outTime'] as Timestamp).toDate())
            : 'Pending';

        sheet.appendRow([
          IntCellValue(sr++),
          TextCellValue(d['firmName'] ?? ''),
          TextCellValue(d['tankerNumber'] ?? ''),
          TextCellValue(d['quantity'] ?? ''),
          TextCellValue(d['location'] ?? ''),
          TextCellValue(inTime),
          TextCellValue(outTime),
          TextCellValue(
              d['status'] == 'completed' ? 'Completed' : 'Pending'),
          TextCellValue(
              '${d['inLat']?.toStringAsFixed(4)}, ${d['inLng']?.toStringAsFixed(4)}'),
          TextCellValue(d['outLat'] != null
              ? '${d['outLat']?.toStringAsFixed(4)}, ${d['outLng']?.toStringAsFixed(4)}'
              : ''),
        ]);
      }

      setState(() => _status = 'File save करत आहे...');

      final dir = await getTemporaryDirectory();
      final fileName =
          'tanker_records_${DateFormat('ddMMMyyyy').format(DateTime.now())}.xlsx';
      final filePath = '${dir.path}/$fileName';
      final fileBytes = excel.save();

      if (fileBytes != null) {
        final file = File(filePath);
        await file.writeAsBytes(fileBytes);
        setState(() =>
            _status = '${docs.length} records export झाले!');

        await Share.shareXFiles(
          [XFile(filePath)],
          text: 'Tanker Records - Shree Samarth Enterprises',
        );
      }
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        title: const Text('📊 Export Records',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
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
                children: [
                  const Icon(Icons.table_chart,
                      size: 64, color: Color(0xFF1565C0)),
                  const SizedBox(height: 16),
                  const Text(
                    'Tanker Records Export',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1565C0)),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'सगळे IN/OUT records Excel मध्ये download होतील',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  if (_status.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1565C0)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _status,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFF1565C0)),
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _exportToExcel,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.download),
                      label: Text(
                        _isLoading
                            ? 'Exporting...'
                            : '📥 Excel Download करा',
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}