class ApiKey {
  const ApiKey._();

  static const contentType = 'Content-Type';
  static const accept = 'Accept';
  static const authorization = 'Authorization';
  static const appVersion = 'X-App-Version';
  static const platform = 'X-Platform';
  static const idempotencyKey = 'Idempotency-Key';
}

class ApiValue {
  const ApiValue._();

  static const json = 'application/json';
  static const bearer = 'Bearer ';
}
