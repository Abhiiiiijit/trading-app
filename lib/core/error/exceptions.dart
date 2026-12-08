/// Thrown by data sources when persisting or reading storage fails.
final class StorageException implements Exception {
  const StorageException(this.message, [this.cause]);
  final String message;
  final Object? cause;

  @override
  String toString() =>
      'StorageException: $message${cause == null ? '' : ' ($cause)'}';
}

/// Thrown by data sources when stored data cannot be decoded.
final class CorruptDataException implements Exception {
  const CorruptDataException(this.message, [this.cause]);
  final String message;
  final Object? cause;

  @override
  String toString() =>
      'CorruptDataException: $message${cause == null ? '' : ' ($cause)'}';
}
