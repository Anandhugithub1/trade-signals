import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

// flutter_test renders every glyph as a full-em Ahem square, ~1.8x wider than
// Inter, which makes overflow tests fail for the wrong reason. This gives
// google_fonts the SDK's Roboto (close to Inter's width) from a fake
// app-support directory, so it "finds" Inter locally instead of downloading
// it (blocked in tests) and throwing.
//
// shortcut: the hashes below are Inter's file hashes in google_fonts 6.3.3
// (lib/src/google_fonts_parts/part_i.g.dart, `static TextStyle inter`). After
// upgrading google_fonts, refresh them or font loading will log errors again.
const _interHashes = {
  '100': '19eb90a3227963d8c124046ae8af15e44fecb8736a27b4ab7092e81251addb6a',
  '200': '590cd28bff41a00881b08db47d628291d96c50084f2710c9400c57c39cd2e4eb',
  '300': '2e9b3d490cbe065fcdc783c1c6220b6f2ce5f1b1c5b81b0c8a9f8b4f27519257',
  'regular': 'ecdb53099b1a68cd24c6900ea5beeafec81bd3c8cb9d0f3c51b9986583ba3982',
  '500': '492dec3bc33255f9d81bd5fb18704ad72f96f9b9318e4171bc9f9be9dd4bf44b',
  '600': 'd7ba633bab7f40576e539a7e934a1301d7618dceea59c743de477c2c493462fc',
  '700': 'b7e339223d56e8c4210c86f1ba87b3d43d6c47e03956ea56f0a7a938ae61b2a3',
  '800': '06fb8b97ad04af6b7fa9f2fb17d3763d28f6694f777f33dcf147e84c55a4e81a',
  '900': '7485a755eabadd6c1b38664e848793fd919674ab8d09c25e9347e93bea9a7177',
};

const _robotoFor = {
  '100': 'roboto-light',
  '200': 'roboto-light',
  '300': 'roboto-light',
  'regular': 'roboto-regular',
  '500': 'roboto-medium',
  '600': 'roboto-bold',
  '700': 'roboto-bold',
  '800': 'roboto-black',
  '900': 'roboto-black',
};

Future<void> loadTestFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fonts = '${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}'
      '/bin/cache/artifacts/material_fonts';
  final dir = Directory.systemTemp.createTempSync('tp_test_fonts');
  for (final e in _interHashes.entries) {
    File('${dir.path}/Inter_${e.key}_${e.value}.ttf')
        .writeAsBytesSync(File('$fonts/${_robotoFor[e.key]}.ttf').readAsBytesSync());
  }
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => dir.path,
  );
  // Load now: google_fonts otherwise loads lazily, and the first frames are
  // laid out in the wide fallback font, producing overflows that are not real.
  for (final w in FontWeight.values) {
    GoogleFonts.inter(fontWeight: w);
  }
  await GoogleFonts.pendingFonts();
}
