#include "secret_store.h"

#include <libsecret/secret.h>

#include <cstring>

static const char* kChannelName = "holloww/secret_store";
static const char* kUnavailable = "unavailable";
static const char* kLabel = "holloww session";

static const SecretSchema* get_schema() {
  static const SecretSchema schema = {
      APPLICATION_ID, SECRET_SCHEMA_NONE, {{nullptr, SECRET_SCHEMA_ATTRIBUTE_STRING}}};
  return &schema;
}

static void respond(FlMethodCall* call, FlValue* value, const GError* error) {
  g_autoptr(GError) send_error = nullptr;
  if (error != nullptr) {
    fl_method_call_respond_error(call, kUnavailable, error->message, nullptr, &send_error);
  } else {
    fl_method_call_respond_success(call, value, &send_error);
  }

  if (send_error != nullptr) g_warning("could not answer: %s", send_error->message);
}

static void on_read(GObject* source, GAsyncResult* result, gpointer data) {
  g_autoptr(FlMethodCall) call = FL_METHOD_CALL(data);
  g_autoptr(GError) error = nullptr;
  gchar* secret = secret_password_lookup_finish(result, &error);
  g_autoptr(FlValue) value = secret == nullptr ? fl_value_new_null() : fl_value_new_string(secret);

  respond(call, value, error);
  secret_password_free(secret);
}

static void on_written(GObject* source, GAsyncResult* result, gpointer data) {
  g_autoptr(FlMethodCall) call = FL_METHOD_CALL(data);
  g_autoptr(GError) error = nullptr;
  secret_password_store_finish(result, &error);

  respond(call, nullptr, error);
}

static void on_cleared(GObject* source, GAsyncResult* result, gpointer data) {
  g_autoptr(FlMethodCall) call = FL_METHOD_CALL(data);
  g_autoptr(GError) error = nullptr;
  secret_password_clear_finish(result, &error);

  respond(call, nullptr, error);
}

static void on_method_call(FlMethodChannel* channel, FlMethodCall* call, gpointer data) {
  const gchar* method = fl_method_call_get_name(call);
  FlValue* args = fl_method_call_get_args(call);

  if (strcmp(method, "read") == 0) {
    secret_password_lookup(get_schema(), nullptr, on_read, g_object_ref(call), nullptr);
  } else if (strcmp(method, "write") == 0 && fl_value_get_type(args) == FL_VALUE_TYPE_STRING) {
    secret_password_store(get_schema(), SECRET_COLLECTION_DEFAULT, kLabel, fl_value_get_string(args), nullptr,
                          on_written, g_object_ref(call), nullptr);
  } else if (strcmp(method, "clear") == 0) {
    secret_password_clear(get_schema(), nullptr, on_cleared, g_object_ref(call), nullptr);
  } else {
    fl_method_call_respond_not_implemented(call, nullptr);
  }
}

void secret_store_register(FlView* view) {
  FlBinaryMessenger* messenger = fl_engine_get_binary_messenger(fl_view_get_engine(view));
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  FlMethodChannel* channel = fl_method_channel_new(messenger, kChannelName, FL_METHOD_CODEC(codec));

  fl_method_channel_set_method_call_handler(channel, on_method_call, nullptr, nullptr);
  g_object_set_data_full(G_OBJECT(view), kChannelName, channel, g_object_unref);
}
