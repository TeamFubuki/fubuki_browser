enum BrowserDownloadStatus {
  inProgress,
  completed,
  failed,
  canceled,
}

class BrowserDownload {
  const BrowserDownload({
    required this.id,
    required this.fileName,
    required this.status,
    this.progress,
    this.receivedBytes,
    this.totalBytes,
    this.fullPath,
    this.message,
  });

  final int id;
  final String fileName;
  final BrowserDownloadStatus status;
  final double? progress;
  final int? receivedBytes;
  final int? totalBytes;
  final String? fullPath;
  final String? message;

  bool get isActive => status == BrowserDownloadStatus.inProgress;

  BrowserDownload copyWith({
    int? id,
    String? fileName,
    BrowserDownloadStatus? status,
    Object? progress = _sentinel,
    Object? receivedBytes = _sentinel,
    Object? totalBytes = _sentinel,
    Object? fullPath = _sentinel,
    Object? message = _sentinel,
  }) {
    return BrowserDownload(
      id: id ?? this.id,
      fileName: fileName ?? this.fileName,
      status: status ?? this.status,
      progress:
          identical(progress, _sentinel) ? this.progress : progress as double?,
      receivedBytes: identical(receivedBytes, _sentinel)
          ? this.receivedBytes
          : receivedBytes as int?,
      totalBytes: identical(totalBytes, _sentinel)
          ? this.totalBytes
          : totalBytes as int?,
      fullPath:
          identical(fullPath, _sentinel) ? this.fullPath : fullPath as String?,
      message:
          identical(message, _sentinel) ? this.message : message as String?,
    );
  }
}

const Object _sentinel = Object();
