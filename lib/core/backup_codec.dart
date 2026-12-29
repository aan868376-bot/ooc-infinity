import 'dart:convert';

import '../models/app_data.dart';

class BackupCodec {
  const BackupCodec._();

  static String encode(AppData data, {DateTime? exportedAt}) {
    return const JsonEncoder.withIndent('  ').convert({
      'format': 'ooc-infinity-backup',
      'schemaVersion': 1,
      'exportedAt': (exportedAt ?? DateTime.now()).toIso8601String(),
      // API credentials are deliberately stored separately and never enter this payload.
      'data': data.toJson(),
    });
  }

  static AppData decode(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw const FormatException('Tệp sao lưu không phải là một đối tượng JSON.');
    }
    if (decoded['format'] != 'ooc-infinity-backup' ||
        decoded['schemaVersion'] != 1) {
      throw const FormatException('Định dạng hoặc phiên bản bản sao lưu không được hỗ trợ.');
    }
    final rawData = decoded['data'];
    if (rawData is! Map) {
      throw const FormatException('Bản sao lưu không có dữ liệu ứng dụng hợp lệ.');
    }
    final data = AppData.fromJson(
      rawData.map((key, value) => MapEntry(key.toString(), value)),
    );
    if (data.characters.isEmpty) {
      throw const FormatException('Bản sao lưu phải có ít nhất một nhân vật.');
    }
    return data;
  }
}
