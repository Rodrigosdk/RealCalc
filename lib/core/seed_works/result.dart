abstract class Result<L, R> {
  T fold<T>(T Function(L error) onError, T Function(R success) onSuccess);

  // Alterado os nomes das checagens para termos genéricos
  bool get isError {
    return this is FailureResult;
  }

  bool get isSuccess {
    return this is SuccessResult;
  }

  Result<L, R2> map<R2>(R2 Function(R success) onSuccess);

  /// Encadeia uma operação que também pode falhar. Se este resultado já é uma
  /// falha, ela é repassada e [onSuccess] não é chamado.
  Result<L, R2> flatMap<R2>(Result<L, R2> Function(R success) onSuccess) {
    return fold((error) => FailureResult<L, R2>(error), onSuccess);
  }

  R? getOrNull() {
    return fold((_) => null, (success) => success);
  }

  L? getErrorOrNull() {
    return fold((error) => error, (_) => null);
  }

  R getOrElse(R Function() orElse) {
    return fold((_) => orElse(), (success) => success);
  }
}

class FailureResult<L, R> extends Result<L, R> {
  final L value;
  FailureResult(this.value);

  @override
  T fold<T>(T Function(L error) onError, T Function(R success) onSuccess) {
    return onError(value);
  }

  @override
  Result<L, R2> map<R2>(R2 Function(R success) onSuccess) {
    return FailureResult<L, R2>(value);
  }
}

class SuccessResult<L, R> extends Result<L, R> {
  final R value;
  SuccessResult(this.value);

  @override
  T fold<T>(T Function(L error) onError, T Function(R success) onSuccess) {
    return onSuccess(value);
  }

  @override
  Result<L, R2> map<R2>(R2 Function(R success) onSuccess) {
    return SuccessResult<L, R2>(onSuccess(value));
  }
}
