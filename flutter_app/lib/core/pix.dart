import 'config.dart';

/// Pix "Copia e Cola" no padrão BR Code do Banco Central (estático, demonstração).
/// Mesmo cálculo do site (js/pix.js): os testes comparam os dois resultados.
String _tlv(String id, String v) => '$id${v.length.toString().padLeft(2, '0')}$v';

String crc16(String s) {
  var c = 0xffff;
  for (final unit in s.codeUnits) {
    c ^= unit << 8;
    for (var j = 0; j < 8; j++) {
      c = (c & 0x8000) != 0 ? ((c << 1) ^ 0x1021) & 0xffff : (c << 1) & 0xffff;
    }
  }
  return c.toRadixString(16).toUpperCase().padLeft(4, '0');
}

String pixPayload(
  double amount,
  String txid, {
  String key = AppConfig.pixKey,
  String name = AppConfig.pixName,
  String city = AppConfig.pixCity,
}) {
  final p = [
    _tlv('00', '01'),
    _tlv('01', '12'),
    _tlv('26', _tlv('00', 'br.gov.bcb.pix') + _tlv('01', key)),
    _tlv('52', '0000'),
    _tlv('53', '986'),
    _tlv('54', amount.toStringAsFixed(2)),
    _tlv('58', 'BR'),
    _tlv('59', name.length > 25 ? name.substring(0, 25) : name),
    _tlv('60', city.length > 15 ? city.substring(0, 15) : city),
    _tlv('62', _tlv('05', txid)),
    '6304',
  ].join();
  return p + crc16(p);
}
