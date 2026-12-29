import 'package:flutter_test/flutter_test.dart';
import 'package:ooc_infinity/core/input_validation.dart';
import 'package:ooc_infinity/models/character.dart';

void main() {
  group('InputValidation', () {
    test('01 trims surrounding whitespace', () {
      expect(InputValidation.normalizeText('  hello  '), 'hello');
    });
    test('02 preserves internal whitespace', () {
      expect(InputValidation.normalizeText('a  b'), 'a  b');
    });
    test('03 detects non-empty text', () {
      expect(InputValidation.isNonEmpty('hello'), isTrue);
    });
    test('04 rejects empty text', () {
      expect(InputValidation.isNonEmpty(''), isFalse);
    });
    test('05 rejects whitespace-only text', () {
      expect(InputValidation.isNonEmpty('  '), isFalse);
    });
    test('06 accepts HTTPS URL', () {
      expect(InputValidation.isValidHttpUrl('https://example.com'), isTrue);
    });
    test('07 accepts HTTP URL', () {
      expect(InputValidation.isValidHttpUrl('http://localhost:8080'), isTrue);
    });
    test('08 rejects FTP URL', () {
      expect(InputValidation.isValidHttpUrl('ftp://example.com'), isFalse);
    });
    test('09 rejects URL without host', () {
      expect(InputValidation.isValidHttpUrl('https:///path'), isFalse);
    });
    test('10 rejects malformed URL', () {
      expect(InputValidation.isValidHttpUrl('not a url'), isFalse);
    });
    test('11 accepts ordinary file name', () {
      expect(InputValidation.isSafeFileName('backup.zip'), isTrue);
    });
    test('12 rejects empty file name', () {
      expect(InputValidation.isSafeFileName(' '), isFalse);
    });
    test('13 rejects parent traversal name', () {
      expect(InputValidation.isSafeFileName('..'), isFalse);
    });
    test('14 rejects nested path', () {
      expect(InputValidation.isSafeFileName('../backup.zip'), isFalse);
    });
    test('15 rejects slash in file name', () {
      expect(InputValidation.isSafeFileName('a/b.zip'), isFalse);
    });
    test('16 rejects backslash in file name', () {
      expect(InputValidation.isSafeFileName(r'a\b.zip'), isFalse);
    });
    test('17 accepts minimum temperature', () {
      expect(InputValidation.isValidTemperature(0), isTrue);
    });
    test('18 accepts normal temperature', () {
      expect(InputValidation.isValidTemperature(0.7), isTrue);
    });
    test('19 accepts maximum temperature', () {
      expect(InputValidation.isValidTemperature(2), isTrue);
    });
    test('20 rejects negative temperature', () {
      expect(InputValidation.isValidTemperature(-0.1), isFalse);
    });
    test('21 rejects infinite temperature', () {
      expect(InputValidation.isValidTemperature(double.infinity), isFalse);
    });
    test('22 accepts positive token limit', () {
      expect(InputValidation.isValidTokenLimit(1000), isTrue);
    });
    test('23 rejects zero token limit', () {
      expect(InputValidation.isValidTokenLimit(0), isFalse);
    });
    test('24 rejects excessive token limit', () {
      expect(InputValidation.isValidTokenLimit(200001), isFalse);
    });
    test('25 accepts plausible API key', () {
      expect(InputValidation.isValidApiKey('key-12345678'), isTrue);
    });
    test('26 rejects short API key', () {
      expect(InputValidation.isValidApiKey('short'), isFalse);
    });
    test('27 rejects API key containing newline', () {
      expect(InputValidation.isValidApiKey('key-123456\nother'), isFalse);
    });
  });

  group('Character model', () {
    test('serializes and restores a character', () {
      const original = Character(
        id: 'c1',
        name: 'Aki',
        description: 'A student',
        personality: 'Curious',
        avatarPath: 'avatars/aki.png',
      );
      expect(Character.fromJson(original.toJson()).toJson(), original.toJson());
    });
  });
}
