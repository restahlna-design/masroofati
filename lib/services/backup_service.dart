import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/app_settings.dart';
import '../models/category_item.dart';
import '../models/commitment_payment.dart';
import '../models/expense.dart';

class BackupManifest {
  final String format;
  final int version;
  final DateTime createdAt;
  final int expenseCount;
  final int pinnedCount;
  final int categoryCount;
  final bool encrypted;
  final String checksum;
  final String? ivBase64;
  final String? saltBase64;

  const BackupManifest({
    required this.format,
    required this.version,
    required this.createdAt,
    required this.expenseCount,
    required this.pinnedCount,
    required this.categoryCount,
    required this.encrypted,
    required this.checksum,
    this.ivBase64,
    this.saltBase64,
  });

  Map<String, dynamic> toJson() => {
        'format': format,
        'version': version,
        'createdAt': createdAt.toIso8601String(),
        'expenseCount': expenseCount,
        'pinnedCount': pinnedCount,
        'categoryCount': categoryCount,
        'encrypted': encrypted,
        'checksum': checksum,
        if (ivBase64 != null) 'iv': ivBase64,
        if (saltBase64 != null) 'salt': saltBase64,
      };

  factory BackupManifest.fromJson(Map<String, dynamic> json) {
    return BackupManifest(
      format: json['format'] as String? ?? '',
      version: json['version'] as int? ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String),
      expenseCount: json['expenseCount'] as int? ?? 0,
      pinnedCount: json['pinnedCount'] as int? ?? 0,
      categoryCount: json['categoryCount'] as int? ?? 0,
      encrypted: json['encrypted'] as bool? ?? false,
      checksum: json['checksum'] as String? ?? '',
      ivBase64: json['iv'] as String?,
      saltBase64: json['salt'] as String?,
    );
  }
}

class BackupPreview {
  final BackupManifest manifest;
  final List<Expense> expenses;
  final List<CategoryItem> categories;
  final List<CommitmentPayment> commitmentPayments;
  final AppSettings settings;

  const BackupPreview({
    required this.manifest,
    required this.expenses,
    required this.categories,
    this.commitmentPayments = const [],
    required this.settings,
  });
}

class BackupException implements Exception {
  final String message;
  final bool needsPassword;
  const BackupException(this.message, {this.needsPassword = false});
  @override
  String toString() => message;
}

class BackupService {
  static const String formatId = 'masroofati_mexp';
  static const int currentVersion = 1;

  /// Creates an archive `.mexp` file containing expenses, pinned items,
  /// categories, and settings, with SHA-256 integrity verification and
  /// optional AES-256 password encryption.
  Future<Uint8List> buildBackupBytes({
    required List<Expense> expenses,
    required List<CategoryItem> categories,
    List<CommitmentPayment> commitmentPayments = const [],
    required AppSettings settings,
    String? password,
  }) async {
    final payloadMap = {
      'expenses': expenses.map((e) => e.toJson()).toList(),
      'categories': categories.map((c) => c.toJson()).toList(),
      'commitmentPayments': commitmentPayments.map((p) => p.toJson()).toList(),
      'settings': settings.toJson(),
    };

    final payloadJson = jsonEncode(payloadMap);
    final payloadBytes = Uint8List.fromList(utf8.encode(payloadJson));
    final checksum = sha256.convert(payloadBytes).toString();

    Uint8List dataBytes = payloadBytes;
    String? ivBase64;
    String? saltBase64;
    final useEncryption = password != null && password.isNotEmpty;

    if (useEncryption) {
      final salt = _randomBytes(16);
      final ivBytes = _randomBytes(16);
      final key = _deriveKey(password, salt);
      final encrypter = enc.Encrypter(
        enc.AES(enc.Key(key), mode: enc.AESMode.cbc),
      );
      final encrypted = encrypter.encryptBytes(
        payloadBytes,
        iv: enc.IV(ivBytes),
      );
      dataBytes = encrypted.bytes;
      ivBase64 = base64Encode(ivBytes);
      saltBase64 = base64Encode(salt);
    }

    final manifest = BackupManifest(
      format: formatId,
      version: currentVersion,
      createdAt: DateTime.now(),
      expenseCount: expenses.length,
      pinnedCount: expenses.where((e) => e.isPinned).length,
      categoryCount: categories.length,
      encrypted: useEncryption,
      checksum: checksum,
      ivBase64: ivBase64,
      saltBase64: saltBase64,
    );

    final manifestBytes = utf8.encode(jsonEncode(manifest.toJson()));
    final archive = Archive()
      ..addFile(ArchiveFile('manifest.json', manifestBytes.length, manifestBytes))
      ..addFile(ArchiveFile('data.bin', dataBytes.length, dataBytes));

    final zipBytes = ZipEncoder().encode(archive);
    return Uint8List.fromList(zipBytes);
  }

  /// Creates the `.mexp` backup file and opens the native OS Save/Share UI
  /// (Google Drive, iCloud Drive, OneDrive, Files, etc.) with no login required.
  Future<bool> createAndSaveBackup({
    required List<Expense> expenses,
    required List<CategoryItem> categories,
    List<CommitmentPayment> commitmentPayments = const [],
    required AppSettings settings,
    String? password,
  }) async {
    final bytes = await buildBackupBytes(
      expenses: expenses,
      categories: categories,
      commitmentPayments: commitmentPayments,
      settings: settings,
      password: password,
    );

    final now = DateTime.now();
    final dateTag =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final fileName = 'MyExpenses_Backup_$dateTag.mexp';

    // Try native Save As dialog first (lets user pick Google Drive / iCloud / Files directly)
    try {
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'حفظ النسخة الاحتياطية',
        fileName: fileName,
        bytes: bytes,
      );
      if (savedUri != null) {
        return true;
      }
      // On some platforms saveFile returns null if user cancels, or isn't supported.
      // Fallback to share sheet only if needed.
      return false;
    } catch (_) {
      // Fallback to native Share Sheet (works everywhere on Android & iOS)
      final dir = await getTemporaryDirectory();
      final tempFile = File(p.join(dir.path, fileName));
      await tempFile.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(tempFile.path)],
          subject: 'نسخة احتياطية — مصروفاتي',
        ),
      );
      return true;
    }
  }

  /// Opens the native OS File Picker to select a `.mexp` backup file.
  Future<Uint8List?> pickBackupFileBytes() async {
    final files = await FilePicker.pickFiles(
      type: FileType.any,
    );
    if (files.isEmpty) return null;

    final picked = files.first;
    if (!picked.name.toLowerCase().endsWith('.mexp')) {
      throw const BackupException('يرجى اختيار ملف نسخة احتياطية بامتداد .mexp');
    }

    try {
      return await picked.xFile.readAsBytes();
    } catch (_) {
      final path = picked.path;
      if (path != null && path.isNotEmpty) {
        return File(path).readAsBytes();
      }
      throw const BackupException('تعذر قراءة الملف المختار');
    }
  }

  /// Parses and validates a `.mexp` archive. Throws [BackupException] with
  /// `needsPassword = true` if encrypted and no/wrong password was provided.
  BackupPreview parseBackupBytes(Uint8List rawBytes, {String? password}) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(rawBytes);
    } catch (_) {
      throw const BackupException('الملف تالف أو ليس نسخة احتياطية صالحة');
    }

    final manifestFile = archive.findFile('manifest.json');
    final dataFile = archive.findFile('data.bin');
    if (manifestFile == null || dataFile == null) {
      throw const BackupException('بنية ملف النسخة الاحتياطية غير مكتملة');
    }

    final BackupManifest manifest;
    try {
      final manifestJson = jsonDecode(utf8.decode(manifestFile.content as List<int>));
      manifest = BackupManifest.fromJson(manifestJson as Map<String, dynamic>);
    } catch (_) {
      throw const BackupException('تعذر قراءة بيانات النسخة الاحتياطية');
    }

    if (manifest.format != formatId || manifest.version > currentVersion) {
      throw const BackupException('إصدار النسخة الاحتياطية غير مدعوم');
    }

    var dataBytes = Uint8List.fromList(dataFile.content as List<int>);

    if (manifest.encrypted) {
      if (password == null || password.isEmpty) {
        throw const BackupException(
          'هذه النسخة الاحتياطية مشفرة بكلمة مرور',
          needsPassword: true,
        );
      }
      try {
        final salt = base64Decode(manifest.saltBase64!);
        final ivBytes = base64Decode(manifest.ivBase64!);
        final key = _deriveKey(password, salt);
        final encrypter = enc.Encrypter(
          enc.AES(enc.Key(key), mode: enc.AESMode.cbc),
        );
        final decrypted = encrypter.decryptBytes(
          enc.Encrypted(dataBytes),
          iv: enc.IV(ivBytes),
        );
        dataBytes = Uint8List.fromList(decrypted);
      } catch (_) {
        throw const BackupException(
          'كلمة المرور غير صحيحة',
          needsPassword: true,
        );
      }
    }

    final actualChecksum = sha256.convert(dataBytes).toString();
    if (actualChecksum != manifest.checksum) {
      throw BackupException(
        manifest.encrypted
            ? 'كلمة المرور غير صحيحة أو الملف تالف'
            : 'فشل التحقق من سلامة الملف (Checksum)',
        needsPassword: manifest.encrypted,
      );
    }

    final payload = jsonDecode(utf8.decode(dataBytes)) as Map<String, dynamic>;
    final expenses = (payload['expenses'] as List<dynamic>)
        .map((e) => Expense.fromJson(e as Map<String, dynamic>))
        .toList();
    final categories = (payload['categories'] as List<dynamic>)
        .map((c) => CategoryItem.fromJson(c as Map<String, dynamic>))
        .toList();
    final commitmentPayments = (payload['commitmentPayments'] as List<dynamic>?)
            ?.map((p) => CommitmentPayment.fromJson(p as Map<String, dynamic>))
            .toList() ??
        [];
    final settings = payload['settings'] != null
        ? AppSettings.fromJson(payload['settings'] as Map<String, dynamic>)
        : const AppSettings();

    return BackupPreview(
      manifest: manifest,
      expenses: expenses,
      categories: categories,
      commitmentPayments: commitmentPayments,
      settings: settings,
    );
  }

  Uint8List _deriveKey(String password, List<int> salt) {
    final input = <int>[...utf8.encode(password), ...salt];
    return Uint8List.fromList(sha256.convert(input).bytes);
  }

  Uint8List _randomBytes(int length) {
    final rng = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => rng.nextInt(256)),
    );
  }
}
