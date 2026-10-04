class PiiSanitizer {
  PiiSanitizer._();

  static final RegExp _emailRegex = RegExp(r'[a-zA-Z0-9_.+-]+@[a-zA-Z0-9-]+\.[a-zA-Z0-9-.]+');
  static final RegExp _phoneRegex = RegExp(r'\b(?:\+?\d{1,3}[-.\s]?)?\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}\b');
  static final RegExp _bearerRegex = RegExp(r'Bearer\s+[A-Za-z0-9\-\._~\+\/]+=*');
  static final RegExp _skRegex = RegExp(r'sk-[a-zA-Z0-9_-]+');
  
  /// Sanitizes a string by redacting emails, phone numbers, and API tokens.
  static String sanitize(String input) {
    if (input.isEmpty) return input;
    
    String sanitized = input;
    
    // Redact Emails
    sanitized = sanitized.replaceAllMapped(_emailRegex, (match) => '[REDACTED_EMAIL]');
    
    // Redact Phone Numbers
    sanitized = sanitized.replaceAllMapped(_phoneRegex, (match) => '[REDACTED_PHONE]');
    
    // Redact Bearer Tokens
    sanitized = sanitized.replaceAllMapped(_bearerRegex, (match) => 'Bearer [REDACTED_TOKEN]');
    
    // Redact specific API keys like OpenAI sk-***
    sanitized = sanitized.replaceAllMapped(_skRegex, (match) => 'sk-[REDACTED_KEY]');
    
    return sanitized;
  }
}
