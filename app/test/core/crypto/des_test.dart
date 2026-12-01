import 'package:app/core/crypto/des.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FIPS 46 worked example', () {
    final des = Des(hexToBytes('133457799bbcdff1'));

    expect(
      des.encrypt(hexToBytes('0123456789abcdef')),
      hexToBytes('85e813540f0ab405'),
    );
  });

  test('decrypt undoes encrypt, block by block', () {
    final des = Des(hexToBytes('0e329232ea6d0d73'));
    final plain = hexToBytes(
      '8787878787878787 0000000000000000 ffffffffffffffff',
    );

    final sealed = des.encrypt(plain);

    expect(sealed.sublist(0, 8), hexToBytes('0000000000000000'));
    expect(des.decrypt(sealed), plain);
  });

  test('only whole blocks', () {
    final des = Des(hexToBytes('133457799bbcdff1'));

    expect(() => des.encrypt(hexToBytes('00112233')), throwsArgumentError);
  });
}
