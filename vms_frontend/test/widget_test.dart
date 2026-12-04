import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/main.dart';
import 'package:vms_frontend/models/dashboard_summary.dart';
import 'package:vms_frontend/models/driver.dart';
import 'package:vms_frontend/models/enums.dart';
import 'package:vms_frontend/models/maintenance_record.dart';
import 'package:vms_frontend/models/page_response.dart';
import 'package:vms_frontend/models/vehicle.dart';
import 'package:vms_frontend/models/vehicle_document.dart';
import 'package:vms_frontend/widgets/pagination_bar.dart';

void main() {
  testWidgets('StarkVmsApp loads login screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const StarkVmsApp(
      initialToken: null,
      initialDarkMode: false,
    ));
    await tester.pumpAndSettle();

    expect(find.text('STARK VMS'), findsOneWidget);
    expect(find.text('Sign In'), findsWidgets);
  });

  test('All new domain models serialize and deserialize accurately', () {
    final pageJson = {
      'content': [
        {
          'id': 1,
          'vehicleNumber': 'STK-2024-01',
          'make': 'Tesla',
          'model': 'Model 3',
          'vehicleYear': 2024,
          'status': 'MAINTENANCE',
          'driver': {
            'id': 10,
            'name': 'Marcus Vance',
            'licenseNumber': 'DL-NY-884210',
            'phone': '+1-555-0142',
            'status': 'ACTIVE',
          },
          'documentCount': 2,
          'expiredDocumentCount': 1,
          'expiringSoonDocumentCount': 1,
          'maintenanceCount': 3,
          'totalMaintenanceCost': 650.5,
        }
      ],
      'page': 0,
      'size': 10,
      'totalElements': 1,
      'totalPages': 1,
      'first': true,
      'last': true,
    };

    final page = PageResponse.fromJson(pageJson, Vehicle.fromJson);
    expect(page.content.length, 1);
    final vehicle = page.content.first;
    expect(vehicle.status, VehicleStatus.MAINTENANCE);
    expect(vehicle.driver?.name, 'Marcus Vance');
    expect(vehicle.expiredDocumentCount, 1);
    expect(vehicle.totalMaintenanceCost, 650.5);

    final doc = VehicleDocument.fromJson({
      'id': 5,
      'vehicleId': 1,
      'vehicleNumber': 'STK-2024-01',
      'vehicleMake': 'Tesla',
      'vehicleModel': 'Model 3',
      'documentType': 'INSURANCE',
      'expiryDate': '2026-12-20',
      'hasFile': true,
      'expiryStatus': 'EXPIRING_SOON',
      'daysUntilExpiry': 16,
    });
    expect(doc.documentType, DocumentType.INSURANCE);
    expect(doc.expiryStatus, ExpiryStatus.EXPIRING_SOON);
    expect(doc.daysUntilExpiry, 16);

    final maint = MaintenanceRecord.fromJson({
      'id': 8,
      'vehicleId': 1,
      'vehicleNumber': 'STK-2024-01',
      'maintenanceDate': '2026-11-30',
      'maintenanceType': 'BRAKE_SERVICE',
      'cost': 320.0,
      'workshopVendor': 'Metro Hub',
      'odometerReading': 12500,
    });
    expect(maint.maintenanceType, MaintenanceType.BRAKE_SERVICE);
    expect(maint.toJson()['workshopVendor'], 'Metro Hub');

    final driver = Driver.fromJson({
      'id': 10,
      'name': 'Marcus Vance',
      'licenseNumber': 'DL-NY-884210',
      'phone': '+1-555-0142',
      'status': 'ON_LEAVE',
      'licenseExpired': false,
      'licenseExpiringSoon': true,
      'assignedVehicles': [
        {
          'id': 1,
          'vehicleNumber': 'STK-2024-01',
          'make': 'Tesla',
          'model': 'Model 3',
          'vehicleYear': 2024,
          'status': 'ACTIVE',
        }
      ],
    });
    expect(driver.status, DriverStatus.ON_LEAVE);
    expect(driver.assignedVehicles.length, 1);

    final summary = DashboardSummary.fromJson({
      'totalVehicles': 10,
      'activeVehicles': 7,
      'maintenanceVehicles': 2,
      'expiredDocuments': 2,
      'expiringSoonDocuments': 3,
      'totalMaintenanceCost': 4500.25,
    });
    expect(summary.totalVehicles, 10);
    expect(summary.maintenanceVehicles, 2);
    expect(summary.expiredDocuments, 2);
  });

  testWidgets('PaginationBar invokes page change callbacks', (WidgetTester tester) async {
    int? requestedPage;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PaginationBar(
          page: 1,
          size: 10,
          totalElements: 30,
          totalPages: 3,
          first: false,
          last: false,
          onPageChanged: (p) => requestedPage = p,
        ),
      ),
    ));

    expect(find.text('Total: 30 records • Page 2 of 3'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    expect(requestedPage, 2);
  });
}
