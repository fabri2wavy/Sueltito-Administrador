import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:ndef/ndef.dart' as ndef;

import '../../../../core/security/encryption_service.dart';

class NfcReadResult {
  final NFCTag tag;
  final List<ndef.NDEFRecord> records;
  NfcReadResult({required this.tag, required this.records});
}

class NfcService {
  Future<NfcReadResult> pollAndRead({
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final tag = await FlutterNfcKit.poll(timeout: timeout);

    if (tag.ndefAvailable != true) {
      try { await FlutterNfcKit.finish(); } catch (_) {}
      throw Exception('NDEF no disponible');
    }

    final records = await FlutterNfcKit.readNDEFRecords(cached: false);
    return NfcReadResult(tag: tag, records: records);
  }

  Future<void> pollAndWriteEncryptedJson({
    required Map<String, dynamic> data,
    Duration timeout = const Duration(seconds: 20),

    /// ✅ recomendado: primero false en pruebas
    bool enableLock = false,

    /// password 4 bytes hex (8 chars). Ej: "31323334" = "1234"
    String pwdHex = "31323334",

    /// pack 2 bytes hex (4 chars). Ej: "A1B2"
    String packHex = "A1B2",
  }) async {
    try {
      final tag = await FlutterNfcKit.poll(timeout: timeout);

      if (tag.ndefAvailable != true) throw Exception('NDEF no disponible');
      if (tag.ndefWritable != true) throw Exception('Etiqueta no escribible');

      final encryptedBase64 = EncryptionService.encryptJson(data);
      final payloadBytes = Uint8List.fromList(utf8.encode(encryptedBase64));

      final cap = tag.ndefCapacity ?? 0;
      if (cap > 0 && payloadBytes.length > cap) {
        throw Exception('Datos muy grandes (payload ${payloadBytes.length} > cap $cap).');
      }

      final record = ndef.MimeRecord(
        decodedType: 'application/vnd.sueltito',
        payload: payloadBytes,
      );

      await FlutterNfcKit.writeNDEFRecords([record]);

      if (enableLock) {
        await _ntag215ProtectWriteOnly(pwdHex: pwdHex, packHex: packHex);
      }
    } finally {
      try { await FlutterNfcKit.finish(); } catch (_) {}
    }
  }

  // =========================================================
  // NTAG215: Write-protect (lectura libre) - con password
  // =========================================================
  //
  // ⚠️ Riesgo: esto escribe páginas de configuración.
  // Recomendación: probar en tags de prueba, con enableLock=false primero.
  //
  Future<void> _ntag215ProtectWriteOnly({
    required String pwdHex,  // 8 hex chars
    required String packHex, // 4 hex chars
  }) async {
    // Sanidad
    if (pwdHex.length != 8) throw Exception('pwdHex debe tener 8 chars hex');
    if (packHex.length != 4) throw Exception('packHex debe tener 4 chars hex');

    // AUTH0: desde qué página exige auth para WRITE.
    // 0x04 = desde user memory (page 4). Lectura libre si PROT=0.
    const int auth0Page = 0x83; // contiene AUTH0 en byte 3 (según NTAG21x)
    const int accessPage = 0x84; // ACCESS + AUTHLIM
    const int pwdPage = 0x85;    // PWD (4 bytes)
    const int packPage = 0x86;   // PACK (2 bytes) + RFU (2 bytes)

    // 1) Set PWD
    await _writePage(pwdPage, _hexTo4Bytes(pwdHex));

    // 2) Set PACK (2 bytes) + RFU (00 00)
    final pack4 = Uint8List(4);
    final pack2 = _hexToBytes(packHex);
    pack4[0] = pack2[0];
    pack4[1] = pack2[1];
    pack4[2] = 0x00;
    pack4[3] = 0x00;
    await _writePage(packPage, pack4);

    // 3) Set AUTH0 (byte 3 del page 0x83)
    // Leemos bloque (4 páginas) desde 0x80 para editar sin romper otros bytes
    final block80 = await _read16Bytes(0x80);
    final page83 = block80.sublist(12, 16); // 0x83 dentro del bloque 0x80
    page83[3] = 0x04; // proteger desde page 4 (write)

    await _writePage(auth0Page, Uint8List.fromList(page83));

    // 4) Set ACCESS (PROT=0 para lectura libre, solo escritura protegida)
    // También AUTHLIM lo dejamos por defecto (0) = intentos ilimitados (depende config)
    final block84 = await _read16Bytes(0x84);
    final page84 = block84.sublist(0, 4);

    // page84[0] = ACCESS
    // PROT bit (bit 7) = 0 => read no protegido; write sí protegido
    // dejaremos ACCESS=0x00 para “write-protect only” sin complicar
    page84[0] = 0x00;

    await _writePage(accessPage, Uint8List.fromList(page84));

    debugPrint('NTAG215: write-protect habilitado (lectura libre).');
  }

  // ----------------- Low level helpers -----------------

  Future<Uint8List> _read16Bytes(int startPage) async {
    // READ command: 0x30 page -> 16 bytes (4 páginas)
    final cmd = '30${startPage.toRadixString(16).padLeft(2, '0')}';
    final respHex = await FlutterNfcKit.transceive(cmd);
    return _hexToBytes(respHex);
  }

  Future<void> _writePage(int page, Uint8List fourBytes) async {
    if (fourBytes.length != 4) throw Exception('writePage requiere 4 bytes');
    // WRITE command: 0xA2 page + 4 bytes
    final cmd = 'A2${page.toRadixString(16).padLeft(2, '0')}${_bytesToHex(fourBytes)}';
    await FlutterNfcKit.transceive(cmd);
  }

  Uint8List _hexTo4Bytes(String hex8) {
    final b = _hexToBytes(hex8);
    if (b.length != 4) throw Exception('Se esperaban 4 bytes');
    return b;
  }

  Uint8List _hexToBytes(String hex) {
    final clean = hex.replaceAll(' ', '').replaceAll(':', '');
    if (clean.length % 2 != 0) throw Exception('Hex inválido');
    final out = Uint8List(clean.length ~/ 2);
    for (int i = 0; i < clean.length; i += 2) {
      out[i ~/ 2] = int.parse(clean.substring(i, i + 2), radix: 16);
    }
    return out;
  }

  String _bytesToHex(Uint8List bytes) {
    final sb = StringBuffer();
    for (final b in bytes) {
      sb.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString().toUpperCase();
  }
}
