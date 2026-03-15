#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // temporary console to the screen output goes somewhere visible.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS)) {
    ::AllocConsole();
  }
  CreateAndShow();
  ::FreeConsole();
  return EXIT_SUCCESS;
}
