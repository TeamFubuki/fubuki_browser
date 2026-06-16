#include "include/cef_app.h"
#if !FUBUKI_CEF_NO_SANDBOX
#include "include/cef_sandbox_mac.h"
#endif
#include "include/wrapper/cef_library_loader.h"

int main(int argc, char* argv[]) {
#if !FUBUKI_CEF_NO_SANDBOX
  CefScopedSandboxContext sandbox_context;
  if (!sandbox_context.Initialize(argc, argv)) {
    return 1;
  }
#endif

  CefScopedLibraryLoader library_loader;
  if (!library_loader.LoadInHelper()) {
    return 1;
  }

  CefMainArgs main_args(argc, argv);
  return CefExecuteProcess(main_args, nullptr, nullptr);
}
