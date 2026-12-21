import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import '../data/database_helper.dart';
import '../data/models/cycle_entry.dart';

class BackupException implements Exception {
  BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

class RestoreSummary {
  const RestoreSummary({
    required this.cyclesRestored,
    required this.exportedAt,
  });
  final int cyclesRestored;
  final DateTime? exportedAt;
  @override
  String toString() =>
      'RestoreSummary($cyclesRestored cycles, exported $exportedAt)';
}

class BackupService {
  BackupService({
    DatabaseHelper? database,
    DateTime Function()? clock,
    Random? random,
  }) : _database = database ?? DatabaseHelper.instance,
       _clock = clock ?? DateTime.now,
       _random = random ?? Random.secure();
  final DatabaseHelper _database;
  final DateTime Function() _clock;

  final Random _random;

  static const int formatVersion = 1;
  static const String _magic = 'elara-backup';

  static const int pbkdf2Iterations = 210000;
  static const int _keyBits = 256;
  static const int _saltBytes = 16;
  static const int _nonceBytes = 12;
  static const int _macBytes = 16; // The AES-GCM auth tag (128 bits).

  /// The ceiling on a backup's self-declared PBKDF2 cost.
  ///
  /// Key derivation runs before the passphrase can be checked — that is the
  /// whole point of a KDF — so the iteration count is the one field a
  /// crafted file can use to pin the CPU with no knowledge of anything else.
  /// The app writes 210,000 iterations; 1,000,000 leaves generous room for
  /// future raises (or a restore from a slower device's export) while making
  /// "keep the phone busy for a week" not a supported backup feature.
  static const int maxPbkdf2Iterations = 1000000;
  static const int _minSaltBytes = 16;
  static const int _maxSaltBytes = 64;

  static const int minPassphraseLength = 10;
  AesGcm get _algorithm => AesGcm.with256bits();

  Future<String> exportToString({required String passphrase}) async {
    _validatePassphrase(passphrase);
    final cycles = await _database.getAllCycles();
    if (cycles.isEmpty) {
      throw BackupException('There is nothing to back up yet.');
    }
    final payload = jsonEncode({
      'format': _magic,
      'version': formatVersion,
      'exportedAt': _clock().toUtc().toIso8601String(),
      'cycles': [
        for (final cycle in cycles)
          {
            'startDate': _dateKey(cycle.startDate),
            if (cycle.duration != null) 'duration': cycle.duration,
          },
      ],
    });
    return encryptPayload(payload, passphrase: passphrase);
  }

  @visibleForTesting
  Future<String> encryptPayload(
    String payload, {
    required String passphrase,
  }) async {
    final saltBytes = _randomBytes(_saltBytes);
    final nonce = _randomBytes(_nonceBytes);
    final key = await _deriveKey(passphrase, saltBytes);
    final box = await _algorithm.encrypt(
      utf8.encode(payload),
      secretKey: key,
      nonce: nonce,
    );
    return jsonEncode({
      'format': _magic,
      'version': formatVersion,
      'cipher': 'AES-256-GCM',
      'kdf': {
        'name': 'PBKDF2-HMAC-SHA256',
        'iterations': pbkdf2Iterations,
        'salt': base64Encode(saltBytes),
      },
      'nonce': base64Encode(box.nonce),
      'ciphertext': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    });
  }

  Future<RestorePreview> preview({
    required String contents,
    required String passphrase,
  }) async {
    final decoded = _decodeEnvelope(contents);
    final key = await _deriveKey(passphrase, decoded.salt, decoded.iterations);
    List<int> plain;
    try {
      plain = await _algorithm.decrypt(
        SecretBox(
          decoded.cipherText,
          nonce: decoded.nonce,
          mac: Mac(decoded.mac),
        ),
        secretKey: key,
      );
    } on SecretBoxAuthenticationError {
      throw BackupException(
        'That passphrase does not open this backup. Check it and try again.',
      );
    } catch (_) {
      throw BackupException(
        'This backup could not be opened. The file may be damaged.',
      );
    }
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(plain));
    } catch (_) {
      throw BackupException('The decrypted backup is not readable.');
    }
    if (json is! Map<String, Object?>) {
      throw BackupException('The decrypted backup is not readable.');
    }
    final cycles = _readCycles(json);
    final exportedAt = DateTime.tryParse('${json['exportedAt'] ?? ''}');
    return RestorePreview(
      cycles: cycles,
      exportedAt: exportedAt,
      existingCount: await _database.countCycles(),
    );
  }

  Future<RestoreSummary> apply(RestorePreview preview) async {
    await _database.replaceAllCycles(preview.cycles);
    return RestoreSummary(
      cyclesRestored: preview.cycles.length,
      exportedAt: preview.exportedAt,
    );
  }

  static void _validatePassphrase(String passphrase) {
    if (passphrase.trim().length < minPassphraseLength) {
      throw BackupException(
        'Use a passphrase of at least $minPassphraseLength characters. '
        'It is the only thing protecting the file.',
      );
    }
  }

  Future<SecretKey> _deriveKey(
    String passphrase,
    List<int> salt, [
    int? iterations,
  ]) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations ?? pbkdf2Iterations,
      bits: _keyBits,
    );
    return pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(passphrase)),
      nonce: salt,
    );
  }

  List<int> _randomBytes(int length) =>
      List<int>.generate(length, (_) => _random.nextInt(256));
  _Envelope _decodeEnvelope(String raw) {
    final Object? json;
    try {
      json = jsonDecode(raw.trim());
    } catch (_) {
      throw BackupException(
        'That does not look like an Elara backup. Paste the whole file.',
      );
    }
    if (json is! Map<String, Object?>) {
      throw BackupException(
        'That does not look like an Elara backup. Paste the whole file.',
      );
    }
    if (json['format'] != _magic) {
      throw BackupException('That file is not an Elara backup.');
    }
    final version = json['version'];
    if (version is! int) {
      throw BackupException('This backup has no readable version.');
    }
    if (version > formatVersion) {
      throw BackupException(
        'This backup was written by a newer version of Elara.',
      );
    }
    final kdf = json['kdf'];
    if (kdf is! Map<String, Object?>) {
      throw BackupException('This backup has no key derivation settings.');
    }
    final iterations = kdf['iterations'];
    // Bounded at both ends. The lower bound rejects nonsense; the upper
    // bound is the security fix: PBKDF2 runs *before* the passphrase can be
    // checked, so without it a crafted file could demand an unbounded
    // derivation workload and pin the CPU during restore, passphrase or no.
    if (iterations is! int ||
        iterations < 10000 ||
        iterations > maxPbkdf2Iterations) {
      throw BackupException('This backup has implausible key settings.');
    }
    try {
      final salt = base64Decode(kdf['salt']! as String);
      final nonce = base64Decode(json['nonce']! as String);
      final cipherText = base64Decode(json['ciphertext']! as String);
      final mac = base64Decode(json['mac']! as String);
      // Field shapes are checked here rather than left to fail deep inside
      // AES-GCM with a confusing error: a wrong nonce or MAC length is a
      // damaged or crafted file, not a passphrase problem.
      if (salt.length < _minSaltBytes ||
          salt.length > _maxSaltBytes ||
          nonce.length != _nonceBytes ||
          mac.length != _macBytes) {
        throw const FormatException('unexpected field length');
      }
      return _Envelope(
        salt: salt,
        iterations: iterations,
        nonce: nonce,
        cipherText: cipherText,
        mac: mac,
      );
    } catch (_) {
      throw BackupException('This backup is damaged and cannot be read.');
    }
  }

  List<CycleEntry> _readCycles(Map<String, Object?> json) {
    final raw = json['cycles'];
    if (raw is! List) {
      throw BackupException('This backup contains no cycle history.');
    }
    final cycles = <CycleEntry>[];
    final today = DateTime.now();
    final seen = <String>{};
    for (final item in raw) {
      if (item is! Map) {
        throw BackupException('This backup has a malformed cycle entry.');
      }
      final startRaw = item['startDate'];
      if (startRaw is! String) {
        throw BackupException('This backup has a cycle entry without a date.');
      }
      final start = DateTime.tryParse(startRaw);
      if (start == null) {
        throw BackupException('This backup has an unreadable date: $startRaw');
      }
      final day = DateTime(start.year, start.month, start.day);
      if (day.isAfter(today)) {
        throw BackupException(
          'This backup contains a period start in the future '
          '(${_dateKey(day)}).',
        );
      }
      if (!seen.add(_dateKey(day))) {
        throw BackupException('This backup lists ${_dateKey(day)} twice.');
      }
      final durationRaw = item['duration'];
      int? duration;
      if (durationRaw != null) {
        if (durationRaw is! int || durationRaw < 1 || durationRaw > 30) {
          throw BackupException(
            'This backup has an implausible period length '
            '($durationRaw days).',
          );
        }
        duration = durationRaw;
      }
      cycles.add(CycleEntry(startDate: day, duration: duration));
    }
    cycles.sort((a, b) => a.startDate.compareTo(b.startDate));
    return cycles;
  }

  static String _dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}

class RestorePreview {
  const RestorePreview({
    required this.cycles,
    required this.exportedAt,
    required this.existingCount,
  });
  final List<CycleEntry> cycles;
  final DateTime? exportedAt;

  final int existingCount;
  DateTime? get firstStart => cycles.isEmpty ? null : cycles.first.startDate;
  DateTime? get lastStart => cycles.isEmpty ? null : cycles.last.startDate;
}

class _Envelope {
  const _Envelope({
    required this.salt,
    required this.iterations,
    required this.nonce,
    required this.cipherText,
    required this.mac,
  });
  final List<int> salt;
  final int iterations;
  final List<int> nonce;
  final List<int> cipherText;
  final List<int> mac;
}
