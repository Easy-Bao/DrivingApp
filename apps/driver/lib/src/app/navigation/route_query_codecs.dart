String encodeQueryFlag(bool value) => value ? '1' : '0';

bool decodeQueryFlag(String value) => value == '1' || value == 'true';

bool compareQueryFlag(bool a, bool b) => a != b;
