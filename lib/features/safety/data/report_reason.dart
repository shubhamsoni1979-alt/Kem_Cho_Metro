/// Why a message or rider is reported. [code] is what the database stores.
enum ReportReason {
  abuse('abuse', 'Abuse or hate'),
  spam('spam', 'Spam'),
  sexual('sexual', 'Sexual content'),
  threat('threat', 'Threat'),
  other('other', 'Other');

  const ReportReason(this.code, this.label);

  final String code;
  final String label;
}
