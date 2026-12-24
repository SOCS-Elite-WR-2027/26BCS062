import 'package:permission_handler/permission_handler.dart';

/// Simplified microphone permission state for UI and session controllers.
enum MicPermissionState {
  granted,
  denied,
  permanentlyDenied,
  restricted,
  unknown,
}

/// Handles Android runtime microphone permission checks, requests, and
/// settings redirection cleanly.
class PermissionService {
  const PermissionService();

  Future<MicPermissionState> checkMicrophone() async {
    try {
      final status = await Permission.microphone.status;
      return _mapStatus(status);
    } catch (_) {
      return MicPermissionState.unknown;
    }
  }

  Future<MicPermissionState> requestMicrophone() async {
    try {
      final status = await Permission.microphone.request();
      return _mapStatus(status);
    } catch (_) {
      return MicPermissionState.unknown;
    }
  }

  Future<bool> openSystemSettings() async {
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }

  MicPermissionState _mapStatus(PermissionStatus status) {
    if (status.isGranted || status.isLimited) {
      return MicPermissionState.granted;
    }
    if (status.isPermanentlyDenied) {
      return MicPermissionState.permanentlyDenied;
    }
    if (status.isRestricted) {
      return MicPermissionState.restricted;
    }
    if (status.isDenied) {
      return MicPermissionState.denied;
    }
    return MicPermissionState.unknown;
  }
}
