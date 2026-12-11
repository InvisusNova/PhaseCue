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

    // Reject non-HTTP(S) schemes before normalising hostless strings.
    final lower = trimmed.toLowerCase();
    final hasHttpScheme =
        lower.startsWith('https://') || lower.startsWith('http://');
    if (!hasHttpScheme) {
      final explicitScheme = RegExp(r'^([a-z][a-z0-9+.-]*):').firstMatch(lower);
      if (explicitScheme != null || lower.startsWith('file:')) {
        return const UrlValidationResult(
          isValid: false,
          normalizedUrl: '',
          provider: ResourceProvider.otherHttps,
          errorKey: 'urlUnsafeScheme',
          isHttps: false,
        );
      }
    }

    final withScheme = hasHttpScheme ? trimmed : 'https://$trimmed';

    final uri = Uri.tryParse(withScheme);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.userInfo.isNotEmpty ||
        !_isValidPublicHost(uri.host)) {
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
    if (host == 'gov.in' ||
        host.endsWith('.gov.in') ||
        host == 'nic.in' ||
        host.endsWith('.nic.in') ||
        host == 'ac.in' ||
        host.endsWith('.ac.in') ||
        RegExp(r'\.gov\.[a-z]{2,}$').hasMatch(host)) {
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

  static bool _isValidPublicHost(String rawHost) {
    final host = rawHost.toLowerCase();
    if (host.isEmpty ||
        host == 'localhost' ||
        host.endsWith('.local') ||
        host.contains(':')) {
      return false;
    }
    final labels = host.split('.');
    if (labels.length < 2) return false;
    final labelRe = RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$');
    if (labels.any((l) => !labelRe.hasMatch(l))) return false;
    // Block loopback, link-local, unspecified, and RFC1918 IPv4 hosts.
    final octets = labels.map(int.tryParse).toList();
    if (octets.length == 4 && octets.every((o) => o != null)) {
      final a = octets[0]!;
      final b = octets[1]!;
      if (a == 0 ||
          a == 10 ||
          a == 127 ||
          (a == 169 && b == 254) ||
          (a == 172 && b >= 16 && b <= 31) ||
          (a == 192 && b == 168)) {
        return false;
      }
      return octets.every((o) => o! >= 0 && o <= 255);
    }
    return RegExp(r'^[a-z]{2,}$').hasMatch(labels.last);
  }

  /// Extracts a Google Drive file ID if the URL follows standard share patterns.
  static String? extractGoogleDriveFileId(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (host != 'drive.google.com' && !host.endsWith('.drive.google.com')) {
      return null;
    }

    final segments = uri.pathSegments;
    final dIndex = segments.indexOf('d');
    if (dIndex != -1 && dIndex + 1 < segments.length) {
      final id = segments[dIndex + 1].trim();
      if (id.isNotEmpty) return id;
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
