import 'package:flutter_test/flutter_test.dart';
import 'package:passenger/src/features/profile/presentation/profile_display.dart';

void main() {
  group('resolveProfileName', () {
    test('keeps a real profile name', () {
      expect(
        resolveProfileName(
          name: '  Jane Doe ',
          email: 'jane@example.com',
          sessionName: 'Session Name',
        ),
        'Jane Doe',
      );
    });

    test('falls back to the session name when the name is an email', () {
      expect(
        resolveProfileName(
          name: 'jane@example.com',
          email: 'jane@example.com',
          sessionName: 'Jane Doe',
        ),
        'Jane Doe',
      );
    });

    test('never returns an email-like name', () {
      expect(
        resolveProfileName(
          name: 'jane@example.com',
          email: 'jane@example.com',
          sessionName: 'jane@example.com',
        ),
        isEmpty,
      );
    });
  });

  group('profileInitials', () {
    test('uses first and last name initials', () {
      expect(profileInitials('jane maria doe'), 'JD');
      expect(profileInitials('Jane'), 'J');
    });

    test('falls back for empty or email-like names', () {
      expect(profileInitials('   '), 'P');
      expect(profileInitials('jane@example.com'), 'P');
    });

    test('keeps multi-code-unit characters whole', () {
      expect(profileInitials('Émile 😀Doe'), 'É😀');
    });
  });

  group('formatProfilePhone', () {
    test('groups Philippine mobile numbers', () {
      expect(formatProfilePhone('+639170000001'), '+63 917 000 0001');
      expect(formatProfilePhone('09170000001'), '+63 917 000 0001');
      expect(formatProfilePhone('+63 917 000 0001'), '+63 917 000 0001');
    });

    test('leaves unexpected values untouched', () {
      expect(formatProfilePhone(' 12345 '), '12345');
      expect(formatProfilePhone(''), '');
    });
  });
}
