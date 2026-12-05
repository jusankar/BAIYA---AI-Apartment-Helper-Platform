import 'dart:io';
import 'dart:typed_data';

/// Pure-Dart Android Multi-APK & Custom Launcher Icon Configurator for:
/// 1. **Baiya** APK  (App Name: "Baiya", Emerald Teal #047857 icon)
/// 2. **Owner** APK  (App Name: "Owner", Royal Indigo Blue #1D4ED8 icon)
/// 3. **Admin** APK  (App Name: "Admin", Deep Royal Purple #5B21B6 icon)
///
/// Run from the `flutter_app` directory:
///   dart run tool/configure_module_apks.dart
void main() async {
  stdout.writeln('===========================================================');
  stdout.writeln(' Configuring Separate APKs & Unified-Theme Icons:');
  stdout.writeln('   1. Baiya (Emerald Teal #047857)');
  stdout.writeln('   2. Owner (Royal Indigo Blue #1D4ED8)');
  stdout.writeln('   3. Admin (Deep Royal Purple #5B21B6)');
  stdout.writeln('===========================================================');

  final androidAppDir = Directory('android/app');
  if (!androidAppDir.existsSync()) {
    stdout.writeln(
      'NOTE: android/app directory not found in current working directory. '
      'Please run this command inside your flutter_app folder:\n'
      '  cd flutter_app && dart run tool/configure_module_apks.dart',
    );
    return;
  }

  // 1. Generate Unified-Theme Custom PNG Launcher Icons for main, baiya, owner, admin
  final densities = <String, int>{
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
  };

  final modules = <String, _ModuleThemeSpec>{
    'main': const _ModuleThemeSpec(
      r1: 0x04,
      g1: 0x78,
      b1: 0x57,
      r2: 0x10,
      g2: 0xB9,
      b2: 0x81,
      letter: 'B',
    ),
    'baiya': const _ModuleThemeSpec(
      r1: 0x04,
      g1: 0x78,
      b1: 0x57,
      r2: 0x10,
      g2: 0xB9,
      b2: 0x81,
      letter: 'B',
    ),
    'owner': const _ModuleThemeSpec(
      r1: 0x1D,
      g1: 0x4E,
      b1: 0xD8,
      r2: 0x3B,
      g2: 0x82,
      b2: 0xF6,
      letter: 'O',
    ),
    'admin': const _ModuleThemeSpec(
      r1: 0x5B,
      g1: 0x21,
      b1: 0xB6,
      r2: 0x7C,
      g2: 0x3A,
      b2: 0xED,
      letter: 'A',
    ),
  };

  for (final entry in modules.entries) {
    final flavorName = entry.key;
    final spec = entry.value;
    for (final d in densities.entries) {
      final folder = Directory('android/app/src/$flavorName/res/${d.key}');
      if (!folder.existsSync()) {
        folder.createSync(recursive: true);
      }
      final pngBytes = _generateUnifiedThemeIconPng(
        size: d.value,
        spec: spec,
      );
      File('${folder.path}/ic_launcher.png').writeAsBytesSync(pngBytes);
      File('${folder.path}/ic_launcher_round.png').writeAsBytesSync(pngBytes);
    }

    // Remove any adaptive icon XML in mipmap-anydpi-v26 that might still point to default Flutter icon
    final anyDpiDir =
        Directory('android/app/src/$flavorName/res/mipmap-anydpi-v26');
    if (anyDpiDir.existsSync()) {
      anyDpiDir.deleteSync(recursive: true);
    }
    stdout.writeln(' [OK] Generated custom unified-theme icons for "$flavorName"');
  }

  // 2. Update AndroidManifest.xml to use @string/app_name for android:label
  final manifestFile = File('android/app/src/main/AndroidManifest.xml');
  if (manifestFile.existsSync()) {
    var manifest = manifestFile.readAsStringSync();
    final labelRegex = RegExp(r'android:label="[^"]*"');
    if (labelRegex.hasMatch(manifest)) {
      manifest = manifest.replaceFirst(labelRegex, 'android:label="@string/app_name"');
      manifestFile.writeAsStringSync(manifest);
      stdout.writeln(' [OK] Updated AndroidManifest.xml label to @string/app_name');
    }
  }

  // Ensure default strings.xml exists in main/res/values/strings.xml so non-flavor builds also work
  final valuesDir = Directory('android/app/src/main/res/values');
  if (!valuesDir.existsSync()) {
    valuesDir.createSync(recursive: true);
  }
  final stringsFile = File('${valuesDir.path}/strings.xml');
  if (!stringsFile.existsSync()) {
    stringsFile.writeAsStringSync(
      '<?xml version="1.0" encoding="utf-8"?>\n'
      '<resources>\n'
      '    <string name="app_name">Baiya</string>\n'
      '</resources>\n',
    );
  }

  // 3. Configure productFlavors (baiya, owner, admin) in android/app/build.gradle or build.gradle.kts
  final gradleGroovy = File('android/app/build.gradle');
  final gradleKts = File('android/app/build.gradle.kts');

  if (gradleGroovy.existsSync()) {
    var content = gradleGroovy.readAsStringSync();
    if (!content.contains('productFlavors')) {
      const flavorBlock = '''
    flavorDimensions "module"
    productFlavors {
        baiya {
            dimension "module"
            applicationIdSuffix ".baiya"
            resValue "string", "app_name", "Baiya"
        }
        owner {
            dimension "module"
            applicationIdSuffix ".owner"
            resValue "string", "app_name", "Owner"
        }
        admin {
            dimension "module"
            applicationIdSuffix ".admin"
            resValue "string", "app_name", "Admin"
        }
    }
''';
      final idx = content.lastIndexOf('buildTypes');
      if (idx != -1) {
        content = content.substring(0, idx) + flavorBlock + '    ' + content.substring(idx);
        gradleGroovy.writeAsStringSync(content);
        stdout.writeln(' [OK] Added baiya, owner, and admin productFlavors to android/app/build.gradle');
      }
    }
  } else if (gradleKts.existsSync()) {
    var content = gradleKts.readAsStringSync();
    if (!content.contains('productFlavors')) {
      const flavorBlockKts = '''
    flavorDimensions += "module"
    productFlavors {
        create("baiya") {
            dimension = "module"
            applicationIdSuffix = ".baiya"
            resValue("string", "app_name", "Baiya")
        }
        create("owner") {
            dimension = "module"
            applicationIdSuffix = ".owner"
            resValue("string", "app_name", "Owner")
        }
        create("admin") {
            dimension = "module"
            applicationIdSuffix = ".admin"
            resValue("string", "app_name", "Admin")
        }
    }
''';
      final idx = content.lastIndexOf('buildTypes');
      if (idx != -1) {
        content = content.substring(0, idx) + flavorBlockKts + '    ' + content.substring(idx);
        gradleKts.writeAsStringSync(content);
        stdout.writeln(' [OK] Added baiya, owner, and admin productFlavors to android/app/build.gradle.kts');
      }
    }
  }

  stdout.writeln('\n===========================================================');
  stdout.writeln(' ALL 3 MODULE APKS CONFIGURED SUCCESSFULLY!');
  stdout.writeln(' Build Separate APKs:');
  stdout.writeln('   1. Baiya APK: flutter build apk --flavor baiya -t lib/main_baiya.dart');
  stdout.writeln('   2. Owner APK: flutter build apk --flavor owner -t lib/main_owner.dart');
  stdout.writeln('   3. Admin APK: flutter build apk --flavor admin -t lib/main_admin.dart');
  stdout.writeln('===========================================================');
}

class _ModuleThemeSpec {
  final int r1, g1, b1;
  final int r2, g2, b2;
  final String letter;
  const _ModuleThemeSpec({
    required this.r1,
    required this.g1,
    required this.b1,
    required this.r2,
    required this.g2,
    required this.b2,
    required this.letter,
  });
}

/// Renders a crisp, unified-theme apartment-tower + role-badge launcher icon as a valid PNG.
Uint8List _generateUnifiedThemeIconPng({
  required int size,
  required _ModuleThemeSpec spec,
}) {
  final rgba = Uint8List(size * size * 4);
  final radius = size * 0.22;

  for (int y = 0; y < size; y++) {
    for (int x = 0; x < size; x++) {
      final idx = (y * size + x) * 4;

      // Rounded rect mask
      if (!_insideRoundedRect(x.toDouble(), y.toDouble(), size.toDouble(), size.toDouble(), radius)) {
        rgba[idx] = 0;
        rgba[idx + 1] = 0;
        rgba[idx + 2] = 0;
        rgba[idx + 3] = 0;
        continue;
      }

      // Diagonal gradient in module's signature color
      final t = ((x + y) / (2.0 * size)).clamp(0.0, 1.0);
      var r = (spec.r1 + (spec.r2 - spec.r1) * t).round();
      var g = (spec.g1 + (spec.g2 - spec.g1) * t).round();
      var b = (spec.b1 + (spec.b2 - spec.b1) * t).round();

      final nx = x / size;
      final ny = y / size;

      // Subtle inner border ring (unified theme across all 3 icons)
      final onFrame = (nx >= 0.08 && nx <= 0.92 && ny >= 0.08 && ny <= 0.92) &&
          !(nx >= 0.11 && nx <= 0.89 && ny >= 0.11 && ny <= 0.89);
      if (onFrame) {
        r = ((r * 0.65) + 255 * 0.35).round();
        g = ((g * 0.65) + 255 * 0.35).round();
        b = ((b * 0.65) + 255 * 0.35).round();
      }

      // Central Apartment Building Silhouette (white tower + windows)
      final inMainTower = nx >= 0.22 && nx <= 0.60 && ny >= 0.20 && ny <= 0.78;
      final inSideWing = nx > 0.60 && nx <= 0.76 && ny >= 0.36 && ny <= 0.78;
      if (inMainTower || inSideWing) {
        // Cut out apartment windows grid
        final isWindowCol = (nx >= 0.28 && nx <= 0.36) ||
            (nx >= 0.44 && nx <= 0.52) ||
            (inSideWing && nx >= 0.64 && nx <= 0.71);
        final isWindowRow = (ny >= 0.27 && ny <= 0.34) ||
            (ny >= 0.41 && ny <= 0.48) ||
            (ny >= 0.55 && ny <= 0.62);
        final isDoor = nx >= 0.36 && nx <= 0.46 && ny >= 0.66 && ny <= 0.78;

        if (!(isWindowCol && isWindowRow) && !isDoor) {
          r = 255;
          g = 255;
          b = 255;
        }
      }

      // Bottom-right circular white badge with module letter ('B', 'O', 'A')
      final cx = 0.73;
      final cy = 0.73;
      final dist = ((nx - cx) * (nx - cx)) + ((ny - cy) * (ny - cy));
      if (dist <= 0.036) {
        r = 255;
        g = 255;
        b = 255;
        if (_inBadgeGlyph(spec.letter, (nx - (cx - 0.11)) / 0.22, (ny - (cy - 0.11)) / 0.22)) {
          r = spec.r1;
          g = spec.g1;
          b = spec.b1;
        }
      }

      rgba[idx] = r.clamp(0, 255);
      rgba[idx + 1] = g.clamp(0, 255);
      rgba[idx + 2] = b.clamp(0, 255);
      rgba[idx + 3] = 255;
    }
  }

  return _encodeRgbaToPng(size, size, rgba);
}

bool _inBadgeGlyph(String letter, double u, double v) {
  if (u < 0.2 || u > 0.8 || v < 0.15 || v > 0.85) return false;
  if (letter == 'B') {
    final leftBar = u >= 0.22 && u <= 0.38;
    final topBar = v >= 0.15 && v <= 0.29 && u <= 0.72;
    final midBar = v >= 0.44 && v <= 0.56 && u <= 0.72;
    final botBar = v >= 0.71 && v <= 0.85 && u <= 0.72;
    final rightEdge = u >= 0.60 && u <= 0.76 && ((v >= 0.22 && v <= 0.48) || (v >= 0.52 && v <= 0.78));
    return leftBar || topBar || midBar || botBar || rightEdge;
  } else if (letter == 'O') {
    final dx = u - 0.5;
    final dy = (v - 0.5) * 0.85;
    final d2 = dx * dx + dy * dy;
    return d2 >= 0.025 && d2 <= 0.085;
  } else {
    // 'A'
    final topApex = v >= 0.15 && v <= 0.30 && u >= 0.40 && u <= 0.60;
    final leftLeg = u >= 0.24 && u <= 0.40 && v >= 0.25;
    final rightLeg = u >= 0.60 && u <= 0.76 && v >= 0.25;
    final crossBar = v >= 0.52 && v <= 0.65 && u >= 0.32 && u <= 0.68;
    return topApex || leftLeg || rightLeg || crossBar;
  }
}

bool _insideRoundedRect(double x, double y, double w, double h, double r) {
  if (x >= r && x <= w - r) return true;
  if (y >= r && y <= h - r) return true;
  final cx = x < r ? r : w - r;
  final cy = y < r ? r : h - r;
  final dx = x - cx;
  final dy = y - cy;
  return (dx * dx + dy * dy) <= (r * r);
}

Uint8List _encodeRgbaToPng(int width, int height, Uint8List rgba) {
  final rawScanlines = BytesBuilder();
  final rowBytes = width * 4;
  for (int y = 0; y < height; y++) {
    rawScanlines.addByte(0); // filter type 0 (None)
    rawScanlines.add(rgba.sublist(y * rowBytes, (y + 1) * rowBytes));
  }
  final compressed = ZLibCodec(level: 6).encode(rawScanlines.toBytes());

  final out = BytesBuilder();
  // PNG signature
  out.add(const [137, 80, 78, 71, 13, 10, 26, 10]);

  // IHDR chunk
  final ihdr = ByteData(13);
  ihdr.setUint32(0, width, Endian.big);
  ihdr.setUint32(4, height, Endian.big);
  ihdr.setUint8(8, 8); // bit depth 8
  ihdr.setUint8(9, 6); // color type 6 (RGBA)
  ihdr.setUint8(10, 0);
  ihdr.setUint8(11, 0);
  ihdr.setUint8(12, 0);
  _writeChunk(out, 'IHDR', ihdr.buffer.asUint8List());

  // IDAT chunk
  _writeChunk(out, 'IDAT', Uint8List.fromList(compressed));

  // IEND chunk
  _writeChunk(out, 'IEND', Uint8List(0));

  return out.toBytes();
}

void _writeChunk(BytesBuilder out, String type, Uint8List data) {
  final len = ByteData(4)..setUint32(0, data.length, Endian.big);
  out.add(len.buffer.asUint8List());
  final typeBytes = Uint8List.fromList(type.codeUnits);
  out.add(typeBytes);
  out.add(data);

  final crcInput = BytesBuilder()
    ..add(typeBytes)
    ..add(data);
  final crc = _crc32(crcInput.toBytes());
  final crcData = ByteData(4)..setUint32(0, crc, Endian.big);
  out.add(crcData.buffer.asUint8List());
}

int _crc32(Uint8List bytes) {
  int c = 0xFFFFFFFF;
  for (final b in bytes) {
    c ^= b;
    for (int k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
    }
  }
  return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}
