import 'dart:async';
// ignore: avoid_web_libraries_in_flutter
import 'dart:js' as js;
import 'package:flutter/foundation.dart';

class KoluTtsService {
  static final KoluTtsService _instance = KoluTtsService._internal();
  factory KoluTtsService() => _instance;
  KoluTtsService._internal();

  bool _isPlaying = false;

  bool get isPlaying => _isPlaying;

  Future<void> speak({required String text, required String langCode}) async {
    await stop();

    if (kIsWeb) {
      // ── Web Speech API via JS interop ──────────────────────────────────
      try {
        js.context.callMethod('eval', [
          '''
          if (window.speechSynthesis) {
            window.speechSynthesis.cancel();
            var u = new SpeechSynthesisUtterance("${text.replaceAll('"', "'").replaceAll('\n', ' ')}");
            u.lang = "${langCode == 'ta' ? 'ta-IN' : 'en-IN'}";
            u.rate = ${langCode == 'ta' ? '0.8' : '0.9'};
            u.pitch = 1.0;
            window._kolaCurrentUtterance = u;
            window.speechSynthesis.speak(u);
          }
          '''
        ]);
        _isPlaying = true;
        // Estimate duration from text length then reset
        final ms = (text.length * 70).clamp(2000, 30000);
        Future.delayed(Duration(milliseconds: ms), () {
          _isPlaying = false;
        });
      } catch (_) {
        _isPlaying = false;
      }
    } else {
      // ── Windows / Desktop: silent no-op (graceful fallback) ─────────
      _isPlaying = true;
      final ms = (text.length * 60).clamp(2000, 20000);
      await Future.delayed(Duration(milliseconds: ms));
      _isPlaying = false;
    }
  }

  Future<void> stop() async {
    if (kIsWeb) {
      try {
        js.context.callMethod('eval', ['window.speechSynthesis && window.speechSynthesis.cancel()']);
      } catch (_) {}
    }
    _isPlaying = false;
  }
}
