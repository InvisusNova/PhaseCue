#include "my_application.h"

#include <flutter_linux/flutter_linux.h>

#include <cstring>

#include "flutter/generated_plugin_registrant.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
  GtkWindow* main_window;
  FlMethodChannel* platform_channel;
  gchar* pending_deep_link;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

static gchar* extract_phasecue_deep_link(gchar* const* args) {
  if (args == nullptr) {
    return nullptr;
  }
  const gchar* prefix = "phasecue://";
  const gsize prefix_len = std::strlen(prefix);
  for (int i = 0; args[i] != nullptr; ++i) {
    if (g_ascii_strncasecmp(args[i], prefix, prefix_len) == 0) {
      return g_strdup(args[i]);
    }
  }
  return nullptr;
}

static void platform_channel_call_cb(FlMethodChannel* channel,
                                     FlMethodCall* method_call,
                                     gpointer user_data) {
  (void)channel;
  MyApplication* self = MY_APPLICATION(user_data);
  const gchar* method = fl_method_call_get_name(method_call);

  if (std::strcmp(method, "getInitialDeepLink") == 0) {
    g_autoptr(FlValue) response = self->pending_deep_link != nullptr
                                      ? fl_value_new_string(self->pending_deep_link)
                                      : fl_value_new_null();
    g_clear_pointer(&self->pending_deep_link, g_free);
    fl_method_call_respond_success(method_call, response, nullptr);
    return;
  }

  if (std::strcmp(method, "setWindowTheme") == 0) {
    FlValue* args = fl_method_call_get_args(method_call);
    GtkSettings* settings = gtk_settings_get_default();
    if (settings != nullptr && args != nullptr &&
        fl_value_get_type(args) == FL_VALUE_TYPE_STRING) {
      const gchar* mode = fl_value_get_string(args);
      if (std::strcmp(mode, "system") == 0) {
        gtk_settings_reset_property(settings,
                                    "gtk-application-prefer-dark-theme");
      } else {
        gboolean dark = std::strcmp(mode, "light") != 0;
        g_object_set(settings, "gtk-application-prefer-dark-theme", dark,
                     nullptr);
      }
    }
    fl_method_call_respond_success(method_call, nullptr, nullptr);
    return;
  }

  fl_method_call_respond_not_implemented(method_call, nullptr);
}

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

static void window_destroy_cb(GtkWidget* widget, gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  if (GTK_WINDOW(widget) == self->main_window) {
    self->main_window = nullptr;
    g_clear_object(&self->platform_channel);
  }
}

static void configure_window_icon(GtkWindow* window) {
  g_autofree gchar* exe_path = g_file_read_link("/proc/self/exe", nullptr);
  if (exe_path != nullptr) {
    g_autofree gchar* exe_dir = g_path_get_dirname(exe_path);
    g_autofree gchar* icon_path =
        g_build_filename(exe_dir, "data", "phasecue_icon.png", nullptr);
    if (g_file_test(icon_path, G_FILE_TEST_EXISTS)) {
      gtk_window_set_icon_from_file(window, icon_path, nullptr);
      return;
    }
  }
  gtk_window_set_icon_name(window, APPLICATION_ID);
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);

  if (self->main_window != nullptr) {
    gtk_window_present(self->main_window);
    return;
  }

  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));
  self->main_window = window;
  g_signal_connect(window, "destroy", G_CALLBACK(window_destroy_cb), self);

  gtk_window_set_default_size(window, 1280, 720);
  GdkGeometry geometry = {};
  geometry.min_width = 360;
  geometry.min_height = 540;
  gtk_window_set_geometry_hints(window, nullptr, &geometry, GDK_HINT_MIN_SIZE);
  gtk_window_set_title(window, "PhaseCue");
  configure_window_icon(window);

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  gdk_rgba_parse(&background_color, "#080D20");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  FlEngine* engine = fl_view_get_engine(view);
  if (engine != nullptr) {
    g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
    self->platform_channel = fl_method_channel_new(
        fl_engine_get_binary_messenger(engine),
        "com.phasecue.phasecue/platform", FL_METHOD_CODEC(codec));
    fl_method_channel_set_method_call_handler(
        self->platform_channel, platform_channel_call_cb, self, nullptr);
  }

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::command_line.
static int my_application_command_line(GApplication* application,
                                       GApplicationCommandLine* command_line) {
  MyApplication* self = MY_APPLICATION(application);
  gint argc = 0;
  gchar** argv = g_application_command_line_get_arguments(command_line, &argc);
  gchar** forwarded_args = (argc > 1 && argv != nullptr) ? argv + 1 : nullptr;
  g_autofree gchar* deep_link = extract_phasecue_deep_link(forwarded_args);

  if (self->main_window == nullptr) {
    g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
    if (forwarded_args != nullptr) {
      self->dart_entrypoint_arguments = g_strdupv(forwarded_args);
    }
    if (deep_link != nullptr) {
      g_clear_pointer(&self->pending_deep_link, g_free);
      self->pending_deep_link = g_strdup(deep_link);
    }
    g_application_activate(application);
  } else {
    gtk_window_present(self->main_window);
    if (deep_link != nullptr) {
      if (self->platform_channel != nullptr) {
        g_autoptr(FlValue) link_val = fl_value_new_string(deep_link);
        fl_method_channel_invoke_method(self->platform_channel, "onDeepLink",
                                        link_val, nullptr, nullptr, nullptr);
      } else {
        g_clear_pointer(&self->pending_deep_link, g_free);
        self->pending_deep_link = g_strdup(deep_link);
      }
    }
  }

  g_strfreev(argv);
  g_application_command_line_set_exit_status(command_line, 0);
  return 0;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  g_clear_pointer(&self->pending_deep_link, g_free);
  g_clear_object(&self->platform_channel);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->command_line = my_application_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);

  return MY_APPLICATION(g_object_new(
      my_application_get_type(), "application-id", APPLICATION_ID, "flags",
      G_APPLICATION_HANDLES_COMMAND_LINE, nullptr));
}
