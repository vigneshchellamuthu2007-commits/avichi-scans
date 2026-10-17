class KoluConfig {
  /// Toggle Demo Mode for offline college events
  static bool isDemoMode = true;

  /// Default preferred language: 'ta' (Tamil) or 'en' (English)
  static String defaultLanguage = 'ta';

  /// Gemini Vision & Chat API Key (optional — falls back to Demo Mode if empty or offline)
  static String geminiApiKey = '';

  static void setDemoMode(bool enable) {
    isDemoMode = enable;
  }
}
