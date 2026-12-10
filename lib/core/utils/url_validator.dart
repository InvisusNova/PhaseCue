/// Validates external resource URLs and identifies cloud/document providers.
enum ResourceProvider {
  googleDrive,
  googleDocs,
  googleSheets,
  googleForms,
  dropbox,
  oneDrive,
  govPortal,
  directPdf,
  otherHttps,
}

class UrlValidationResult {
  const UrlValidationResult({
    required this.isValid,
    required this.normalizedUrl,
    required this.provider,
    this.errorKey,
    this.isHttps = true,
  });

  final bool isValid;
  final String normalizedUrl;
  final ResourceProvider provider;
  final String? errorKey;
  final bool isHttps;
}

abstract final class UrlValidator {
  static UrlValidationResult validate(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return const UrlValidationResult(
        isValid: false,
        normalizedUrl: '',
        provider: ResourceProvider.otherHttps,
        errorKey: 'urlRequired',
        isHttps: false,
      );
    }

    // Reject dangerous schemes explicitly
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('javascript:') ||
        lower.startsWith('data:') ||
        lower.startsWith('file:') ||
        lower.startsWith('content:')) {
      return const UrlValidationResult(
        isValid: false,
        normalizedUrl: '',
        provider: ResourceProvider.otherHttps,
        errorKey: 'urlUnsafeScheme',
        isHttps: false,
      );
    }

    final withScheme = (lower.startsWith('https://') || lower.startsWith('http://'))
        ? trimmed
        : 'https://$trimmed';

    final uri = Uri.tryParse(withScheme);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty ||
        !uri.host.contains('.')) {
      return const UrlValidationResult(
        isValid: false,
        normalizedUrl: '',
        provider: ResourceProvider.otherHttps,
        errorKey: 'urlInvalid',
        isHttps: false,
      );
    }

    final host = uri.host.toLowerCase();
    final pathLower = uri.path.toLowerCase();
    final provider = detectProvider(host, pathLower);

    return UrlValidationResult(
      isValid: true,
      normalizedUrl: uri.toString(),
      provider: provider,
      isHttps: uri.scheme == 'https',
    );
  }

  static ResourceProvider detectProvider(String host, String pathLower) {
    if (host == 'drive.google.com' || host.endsWith('.drive.google.com')) {
      return ResourceProvider.googleDrive;
    }
    if (host == 'docs.google.com') {
      if (pathLower.contains('/spreadsheets/')) {
        return ResourceProvider.googleSheets;
      }
      if (pathLower.contains('/forms/')) {
        return ResourceProvider.googleForms;
      }
      return ResourceProvider.googleDocs;
    }
    if (host == 'forms.gle') {
      return ResourceProvider.googleForms;
    }
    if (host == 'dropbox.com' || host.endsWith('.dropbox.com')) {
      return ResourceProvider.dropbox;
    }
    if (host == 'onedrive.live.com' ||
        host == '1drv.ms' ||
        host.endsWith('.sharepoint.com')) {
      return ResourceProvider.oneDrive;
    }
    if (host.endsWith('.gov.in') ||
        host.endsWith('.nic.in') ||
        host.endsWith('.ac.in') ||
        host.contains('.gov.')) {
      return ResourceProvider.govPortal;
    }
    if (pathLower.endsWith('.pdf')) {
      return ResourceProvider.directPdf;
    }
    return ResourceProvider.otherHttps;
  }

  static bool isCloudLink(ResourceProvider provider) {
    return provider == ResourceProvider.googleDrive ||
        provider == ResourceProvider.googleDocs ||
        provider == ResourceProvider.googleSheets ||
        provider == ResourceProvider.googleForms ||
        provider == ResourceProvider.dropbox ||
        provider == ResourceProvider.oneDrive;
  }

  /// Extracts a Google Drive file ID if the URL follows standard share patterns.
  static String? extractGoogleDriveFileId(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    if (uri.host != 'drive.google.com') return null;

    final segments = uri.pathSegments;
    final dIndex = segments.indexOf('d');
    if (dIndex != -1 && dIndex + 1 < segments.length) {
      return segments[dIndex + 1];
    }
    final idParam = uri.queryParameters['id'];
    if (idParam != null && idParam.isNotEmpty) {
      return idParam;
    }
    return null;
  }

  /// Builds a direct-download candidate URL when the user explicitly chooses
  /// "Save File Locally" on a publicly accessible Google Drive file link.
  static String resolveDownloadCandidateUrl(String url) {
    final fileId = extractGoogleDriveFileId(url);
    if (fileId != null) {
      return 'https://drive.google.com/uc?export=download&id=$fileId';
    }
    return url;
  }
}
