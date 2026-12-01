import 'dart:convert';
import 'dart:typed_data';

// ROLEINFO with these fields at their offsets, the rest zero
Uint8List roleInfoBytes({
  required int userId,
  required String name,
  int level = 25,
  int stamina = 120,
  int gems = 1234,
  int serverTime = 1795900000,
  int? power = 98765432,
  int vipPoints = 600000,
  int firstTimer = 1500000000,
  int? kingdom = 1104,
  int length = 400,
}) {
  final bytes = Uint8List(length);
  final data = ByteData.sublistView(bytes);
  data.setInt64(4, userId, Endian.little);
  bytes.setRange(12, 12 + utf8.encode(name).length, utf8.encode(name));
  data.setUint8(27, level);
  data.setUint16(32, stamina, Endian.little);
  data.setInt64(42, serverTime, Endian.little);
  data.setUint32(62, gems, Endian.little);
  if (power != null && length >= 218) {
    data.setUint64(190, power, Endian.little);
    data.setUint32(206, vipPoints, Endian.little);
    data.setInt64(210, firstTimer, Endian.little);
  }
  if (kingdom != null && length >= 366) {
    data.setUint16(362, kingdom, Endian.little);
    data.setUint16(364, kingdom, Endian.little);
  }
  return bytes;
}

String toHex(Uint8List bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
