import '../services/api_client.dart';
import '../services/session_storage.dart';

const policyAddress = 'holloww-api.lxuu.dev';

String describeError(Object error) => switch (error) {
  ApiException(status: null) => "Can't reach the server. Check your connection and try again.",
  ApiException(status: 429) => 'Too many attempts. Wait a minute, then try again.',
  ApiException(code: 'INVALID_EMAIL_OR_PASSWORD') => 'The email or password is wrong.',
  ApiException(code: 'INVALID_PASSWORD') => 'The password is wrong.',
  ApiException(code: 'EMAIL_PASSWORD_SIGN_UP_DISABLED') => 'New accounts are closed right now.',
  ApiException(code: 'INVALID_OTP') =>
    'The code is wrong or has expired. Check the newest email, or send a new code.',
  ApiException(code: 'TOO_MANY_ATTEMPTS') => 'Too many wrong codes. Send a new one.',
  ApiException(code: 'ACCOUNT_BLOCKED') => 'This account is blocked. See $policyAddress/contact.',
  ApiException(code: 'storage-full') =>
    'Your account is full, so new changes stay on this device. See $policyAddress/contact.',
  ApiException(code: 'VALIDATION_ERROR') => 'Check the email address.',
  ApiException(code: 'changed') =>
    "This site has changed, so holloww can't read it right now. Try another source.",
  ApiException(code: 'unavailable') => "The site isn't responding. Try again in a moment.",
  ApiException(code: 'not-found') => 'This is no longer on the site.',
  ApiException(status: 401) => 'Your session ended. Sign in again.',
  SecureStorageException() =>
    "Can't open this device's secure storage, which keeps you signed in. On Linux, unlock or install a keyring "
        'such as KDE Wallet or GNOME Keyring.',
  _ => 'Something went wrong. Try again.',
};
