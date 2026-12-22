import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the fonts' licences to the Licences page (the code libraries add
/// their own).
void addFontLicenses() => LicenseRegistry.addLicense(() async* {
      for (final font in const ['Nunito', 'Rubik']) {
        yield LicenseEntryWithLineBreaks(['$font (font)'], await rootBundle.loadString('assets/fonts/$font-OFL.txt'));
      }
    });
