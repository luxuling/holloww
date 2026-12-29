#ifndef RUNNER_SECRET_STORE_H_
#define RUNNER_SECRET_STORE_H_

#include <flutter_linux/flutter_linux.h>

// Lets Dart keep one secret in the desktop's keyring. The channel lives as long as the view.
void secret_store_register(FlView* view);

#endif  // RUNNER_SECRET_STORE_H_
