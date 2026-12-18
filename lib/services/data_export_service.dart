import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class DataExportResult {
  final String filePath;
  final int totalRecords;

  const DataExportResult({
    required this.filePath,
    required this.totalRecords,
  });
}

class DataExportService {
  static const List<String> _collections = [
    'budgets',
    'transactions',
    'notes',
    'activities',
    'tasks',
    'checkins',
    'water_logs',
    'metadata',
    'profile',
  ];

  static dynamic _serializeValue(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toIso8601String();
    }
    if (value is GeoPoint) {
      return {'latitude': value.latitude, 'longitude': value.longitude};
    }
    if (value is DocumentReference) {
      return value.path;
    }
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), _serializeValue(v)));
    }
    if (value is List) {
      return value.map(_serializeValue).toList();
    }
    return value;
  }

  static Future<DataExportResult> exportAllData() async {
    final firestore = FirebaseFirestore.instance;
    final Map<String, dynamic> exportData = {
      'exportedAt': DateTime.now().toIso8601String(),
      'collections': <String, dynamic>{},
    };

    int totalRecords = 0;
    final collectionsMap = exportData['collections'] as Map<String, dynamic>;

    final results = await Future.wait(
      _collections.map((name) async {
        QuerySnapshot<Map<String, dynamic>> snapshot;
        try {
          snapshot = await firestore
              .collection(name)
              .get()
              .timeout(const Duration(seconds: 5));
        } catch (_) {
          snapshot = await firestore
              .collection(name)
              .get(const GetOptions(source: Source.cache));
        }
        final docs = snapshot.docs.map((doc) {
          return {
            'id': doc.id,
            ...(_serializeValue(doc.data()) as Map<String, dynamic>),
          };
        }).toList();
        return MapEntry(name, docs);
      }),
    );

    for (final entry in results) {
      collectionsMap[entry.key] = entry.value;
      totalRecords += entry.value.length;
    }

    final jsonString = const JsonEncoder.withIndent('  ').convert(exportData);
    final timestamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final fileName = 'log_firebase_backup_$timestamp.json';

    final file = await _writeBackupFile(fileName, jsonString);

    return DataExportResult(
      filePath: file.path,
      totalRecords: totalRecords,
    );
  }

  static Future<File> _writeBackupFile(String fileName, String jsonString) async {
    if (Platform.isAndroid) {
      var hasPermission = await Permission.storage.isGranted ||
          await Permission.manageExternalStorage.isGranted;

      if (!hasPermission) {
        final storageStatus = await Permission.storage.request();
        hasPermission = storageStatus.isGranted;
        if (!hasPermission) {
          final manageStatus = await Permission.manageExternalStorage.request();
          hasPermission = manageStatus.isGranted;
        }
      }

      if (hasPermission) {
        try {
          final downloadDir = Directory('/storage/emulated/0/Download');
          if (await downloadDir.exists()) {
            final logDir = Directory('${downloadDir.path}/log');
            if (!await logDir.exists()) {
              await logDir.create(recursive: true);
            }
            final file = File('${logDir.path}/$fileName');
            await file.writeAsString(jsonString);
            return file;
          }
        } catch (_) {
          // Fall through to app-scoped storage
        }
      }

      final extDir = await getExternalStorageDirectory();
      if (extDir != null) {
        final logDir = Directory('${extDir.path}/log');
        if (!await logDir.exists()) {
          await logDir.create(recursive: true);
        }
        final file = File('${logDir.path}/$fileName');
        await file.writeAsString(jsonString);
        return file;
      }
    }

    final appDir = await getApplicationDocumentsDirectory();
    final file = File('${appDir.path}/$fileName');
    await file.writeAsString(jsonString);
    return file;
  }
}
