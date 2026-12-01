// Carwash — lib/pix.dart
// Gera o código Pix Copia e Cola (padrão BR Code do Banco Central, com CRC16). O QR Code é desenhado pelo qr_flutter.
// ignore_for_file: prefer_interpolation_to_compose_strings
import 'config.dart';
import 'utilidades.dart';

String tlv(String id, String v) => '$id${pad(v.length)}$v';

String crc16(String s) {
  var c = 0xffff;
  for (final ch in s.codeUnits) {
    c ^= ch << 8;
    for (var j = 0; j < 8; j++) {
      c = (c & 0x8000) != 0 ? ((c << 1) ^ 0x1021) & 0xffff : (c << 1) & 0xffff;
    }
  }
  return c.toRadixString(16).toUpperCase().padLeft(4, '0');
}

String pixPayload(double amount, String txid, {String key = pixKey, String name = pixName, String city = pixCity}) {
  final p =
      tlv('00', '01') +
      tlv('01', '12') +
      tlv('26', tlv('00', 'br.gov.bcb.pix') + tlv('01', key)) +
      tlv('52', '0000') +
      tlv('53', '986') +
      tlv('54', amount.toStringAsFixed(2)) +
      tlv('58', 'BR') +
      tlv('59', name.length > 25 ? name.substring(0, 25) : name) +
      tlv('60', city.length > 15 ? city.substring(0, 15) : city) +
      tlv('62', tlv('05', txid)) +
      '6304';
  return '$p${crc16(p)}';
}
