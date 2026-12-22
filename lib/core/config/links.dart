/// Public pages and the contact address linked from the app.
/// Replace these with your own hosted pages and a mailbox you read before
/// release.
abstract final class Links {
  static final Uri terms = Uri.parse('https://kemchometro.in/terms');
  static final Uri privacy = Uri.parse('https://kemchometro.in/privacy');
  static final Uri rules = Uri.parse('https://kemchometro.in/rules');

  static const String contactEmail = 'support@kemchometro.in';

  static final Uri contact = _mail('Kem Cho Metro');
  static final Uri reportBug = _mail(
    'Kem Cho Metro bug report',
    body: 'What I did:\n\nWhat happened:\n\nMy phone model:\n',
  );

  /// Built by hand because Uri writes spaces as "+", which mail apps show.
  static Uri _mail(String subject, {String? body}) => Uri(
    scheme: 'mailto',
    path: contactEmail,
    query: [
      'subject=${Uri.encodeComponent(subject)}',
      if (body != null) 'body=${Uri.encodeComponent(body)}',
    ].join('&'),
  );
}
