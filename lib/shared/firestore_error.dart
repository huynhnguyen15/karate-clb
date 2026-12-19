import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Thông báo dễ hiểu khi stream/ghi Firestore bị từ chối hoặc phiên hết hạn.
String friendlyFirestoreError(Object error) {
  final code = _errorCode(error);
  if (code == 'permission-denied') {
    return 'Bạn không có quyền xem hoặc sửa dữ liệu này. Hãy đăng nhập lại.';
  }
  if (code == 'unauthenticated' || code == 'user-token-expired') {
    return 'Phiên đăng nhập đã hết. Hãy đăng nhập lại.';
  }
  if (code == 'unavailable' || code == 'network-request-failed') {
    return 'Mất kết nối mạng. Vui lòng thử lại.';
  }
  final text = error.toString().toLowerCase();
  if (text.contains('permission-denied') || text.contains('permission_denied')) {
    return 'Bạn không có quyền xem hoặc sửa dữ liệu này. Hãy đăng nhập lại.';
  }
  if (text.contains('unauthenticated')) {
    return 'Phiên đăng nhập đã hết. Hãy đăng nhập lại.';
  }
  return 'Không tải được dữ liệu. Vui lòng thử lại.';
}

bool isPermissionDenied(Object error) {
  final code = _errorCode(error);
  if (code == 'permission-denied') return true;
  return error.toString().toLowerCase().contains('permission-denied');
}

String _errorCode(Object error) {
  if (error is FirebaseException) return error.code;
  if (error is FirebaseAuthException) return error.code;
  return '';
}
