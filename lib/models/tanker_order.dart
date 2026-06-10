import 'package:cloud_firestore/cloud_firestore.dart';

class TankerOrder {
  final String id;
  final String customerId;
  final String customerPhone;
  final String customerName;
  final String driverId;
  final String driverPhone;
  final String tankerSize;
  final String address;
  final double lat;
  final double lng;
  final String status;
  final Timestamp createdAt;

  TankerOrder({
    required this.id,
    required this.customerId,
    required this.customerPhone,
    required this.customerName,
    required this.driverId,
    required this.driverPhone,
    required this.tankerSize,
    required this.address,
    required this.lat,
    required this.lng,
    required this.status,
    required this.createdAt,
  });

  factory TankerOrder.fromMap(String id, Map<String, dynamic> data) {
    return TankerOrder(
      id: id,
      customerId: data['customerId'] ?? '',
      customerPhone: data['customerPhone'] ?? '',
      customerName: data['customerName'] ?? '',
      driverId: data['driverId'] ?? '',
      driverPhone: data['driverPhone'] ?? '',
      tankerSize: data['tankerSize'] ?? '',
      address: data['address'] ?? '',
      lat: (data['lat'] ?? 0).toDouble(),
      lng: (data['lng'] ?? 0).toDouble(),
      status: data['status'] ?? 'placed',
      createdAt: data['createdAt'] ?? Timestamp.now(),
    );
  }
}
