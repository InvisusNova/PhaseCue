#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>
#include <cctype>
#include <string>
#include <vector>

#include "flutter_window.h"
#include "utils.h"

namespace {

std::string ExtractPhaseCueDeepLink(const std::vector<std::string>& args) {
  constexpr const char kPrefix[] = "phasecue://";
  constexpr size_t kPrefixLen = sizeof(kPrefix) - 1;
  for (const auto& arg : args) {
    if (arg.size() < kPrefixLen) {
      continue;
    }
    bool matches = true;
    for (size_t i = 0; i < kPrefixLen; ++i) {
      if (std::tolower(static_cast<unsigned char>(arg[i])) != kPrefix[i]) {
        matches = false;
        break;
      }
    }
    if (matches) {
      return arg;
    }
  }
  return "";
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();
  std::string initial_deep_link =
      ExtractPhaseCueDeepLink(command_line_arguments);

  HANDLE single_instance_mutex = ::CreateMutexW(
      nullptr, TRUE, L"Local\\PhaseCueSingleInstanceMutex");
  if (single_instance_mutex != nullptr &&
      ::GetLastError() == ERROR_ALREADY_EXISTS) {
    HWND existing = ::FindWindowW(L"FLUTTER_RUNNER_WIN32_WINDOW", L"PhaseCue");
    if (existing != nullptr) {
      if (!initial_deep_link.empty()) {
        COPYDATASTRUCT cds{};
        cds.dwData = kPhaseCueCopyDataDeepLinkId;
        cds.cbData = static_cast<DWORD>(
            std::min<size_t>(initial_deep_link.size(), 4096));
        cds.lpData = const_cast<char*>(initial_deep_link.data());
        ::SendMessageW(existing, WM_COPYDATA, 0,
                       reinterpret_cast<LPARAM>(&cds));
      }
      if (::IsIconic(existing)) {
        ::ShowWindow(existing, SW_RESTORE);
      }
      ::SetForegroundWindow(existing);
    }
    ::CloseHandle(single_instance_mutex);
    return EXIT_SUCCESS;
  }

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");
  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project, std::move(initial_deep_link));
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"PhaseCue", origin, size)) {
    if (single_instance_mutex != nullptr) {
      ::CloseHandle(single_instance_mutex);
    }
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  if (single_instance_mutex != nullptr) {
    ::CloseHandle(single_instance_mutex);
  }
  return EXIT_SUCCESS;
}
