export 'google_auth_stub.dart'
    if (dart.library.js_interop) 'google_auth_web.dart'
    if (dart.library.io) 'google_auth_mobile.dart';
