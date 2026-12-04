import 'dart:typed_data';
import 'file_download_stub.dart'
    if (dart.library.js_interop) 'file_download_web.dart' as impl;

Future<bool> saveOrDownloadFile({
  required Uint8List bytes,
  required String fileName,
  required String contentType,
}) {
  return impl.saveOrDownloadFile(
    bytes: bytes,
    fileName: fileName,
    contentType: contentType,
  );
}
