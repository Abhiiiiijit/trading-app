import '../result/result.dart';

/// An asynchronous application operation.
abstract interface class UseCase<Out, Params> {
  Future<Result<Out>> call(Params params);
}

/// A synchronous application operation (pure logic or in-memory state).
abstract interface class SyncUseCase<Out, Params> {
  Result<Out> call(Params params);
}

/// An operation that produces a stream of values.
abstract interface class StreamUseCase<Out, Params> {
  Stream<Out> call(Params params);
}

final class NoParams {
  const NoParams();
}

const noParams = NoParams();
