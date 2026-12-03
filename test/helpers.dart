import 'dart:convert';
import 'dart:io';

import 'package:abhang_ras/data/library.dart';

Map<String, dynamic> _read(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

/// Loads the same files the app bundles, straight from disk.
Library loadTestLibrary() => Library.fromJsonFiles(
      [
        _read('assets/data/library.json'),
        _read('assets/data/tukaram_gatha.json'),
        _read('assets/data/saints_wikisource.json'),
        _read('assets/data/ramdas_wikisource.json'),
      ],
      meanings: _read('assets/data/meanings.json'),
    );
