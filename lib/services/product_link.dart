int? productIdFromLink(Uri uri) {
  final parts = uri.pathSegments;
  if (uri.scheme != 'narxoz' ||
      uri.host != 'store' ||
      uri.hasPort ||
      uri.userInfo.isNotEmpty ||
      parts.length != 2 ||
      parts.first != 'product') {
    return null;
  }
  final id = int.tryParse(parts.last, radix: 10);
  return id != null && id > 0 ? id : null;
}
