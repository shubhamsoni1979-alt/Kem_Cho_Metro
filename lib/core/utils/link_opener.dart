import 'package:url_launcher/url_launcher.dart';

/// Opens a web page in the browser. Returns false if it could not open.
Future<bool> openLink(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}
