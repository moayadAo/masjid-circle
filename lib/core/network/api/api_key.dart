class ApiKey {
  ///*************************** Header *******************************************

  static String CONTENTTYPE = 'Content-Type';
  static String ACCEPT = 'Accept';
  static String AUTHORIZATION = 'Authorization';
  static String ACCESSTOKEN = 'access_token';
  static String TOKENTYPE = 'token_type';
  static String APP_VERSION = 'X-App-Version';
  static String PLATFORM = 'X-Platform';
  static String IDEMPOTENCY_KEY = 'Idempotency-Key';
}

class ApiValue {
  static String contentTypeValue = 'application/json';
  static String acceptValue = 'application/json';
  //static String  acceptValue = 'application/json';
  static String authorizationValue = 'Bearer ';
}
