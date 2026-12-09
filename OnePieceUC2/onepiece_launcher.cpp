#include <windows.h>

#include <string>
#include <vector>

namespace {

bool PathExists(const std::wstring& path) {
  return GetFileAttributesW(path.c_str()) != INVALID_FILE_ATTRIBUTES;
}

std::wstring GetExeDirectory() {
  std::vector<wchar_t> buffer(MAX_PATH);
  for (;;) {
    DWORD len = GetModuleFileNameW(nullptr, buffer.data(), static_cast<DWORD>(buffer.size()));
    if (len == 0) {
      return L".";
    }
    if (len < buffer.size() - 1) {
      std::wstring full(buffer.data(), len);
      size_t pos = full.find_last_of(L"\\/");
      return (pos == std::wstring::npos) ? L"." : full.substr(0, pos);
    }
    buffer.resize(buffer.size() * 2);
  }
}

std::wstring GetEnvVar(const wchar_t* name, bool& found) {
  DWORD needed = GetEnvironmentVariableW(name, nullptr, 0);
  if (needed == 0) {
    found = (GetLastError() != ERROR_ENVVAR_NOT_FOUND);
    return L"";
  }
  found = true;
  std::wstring value(needed, L'\0');
  DWORD written = GetEnvironmentVariableW(name, value.data(), needed);
  if (written > 0 && written < needed) {
    value.resize(written);
  } else {
    value.clear();
  }
  return value;
}

void PrependToPath(const std::wstring& prefix) {
  bool found = false;
  std::wstring current = GetEnvVar(L"PATH", found);
  std::wstring updated = prefix;
  if (!current.empty()) {
    if (updated.back() != L';') {
      updated += L';';
    }
    updated += current;
  }
  SetEnvironmentVariableW(L"PATH", updated.c_str());
}

std::wstring ResolvePath(const std::wstring& local_candidate, const std::wstring& fallback_candidate) {
  if (PathExists(local_candidate)) {
    return local_candidate;
  }
  return fallback_candidate;
}

void ShowMissingError(const wchar_t* label, const std::wstring& path) {
  std::wstring msg = L"Fichier ou dossier introuvable (";
  msg += label;
  msg += L") :\n\n";
  msg += path;
  msg += L"\n\nVerifiez le build ou lancez build_onepiece_exe.ps1.";
  MessageBoxW(nullptr, msg.c_str(), L"One Piece: Unlimited Cruise 2", MB_ICONERROR | MB_OK);
}

bool ContainsFpsFlag(const std::wstring& args) {
  size_t pos = args.find(L"--fps");
  while (pos != std::wstring::npos) {
    bool left_ok = (pos == 0) || (args[pos - 1] == L' ' || args[pos - 1] == L'\t');
    size_t after = pos + 5;
    bool right_ok = (after == args.size()) || (args[after] == L' ' || args[after] == L'\t' || args[after] == L'=');
    if (left_ok && right_ok) {
      return true;
    }
    pos = args.find(L"--fps", pos + 1);
  }
  return false;
}

}  // namespace

int WINAPI wWinMain(HINSTANCE, HINSTANCE, PWSTR lpCmdLine, int) {
  const std::wstring exe_dir = GetExeDirectory();

  PrependToPath(exe_dir + L";C:\\msys64\\ucrt64\\bin;");

  bool affinity_set = false;
  GetEnvVar(L"MODERNGEKKO_CACHE_AFFINITY", affinity_set);
  if (!affinity_set) {
    SetEnvironmentVariableW(L"MODERNGEKKO_CACHE_AFFINITY", L"1");
  }

  const std::wstring runner = ResolvePath(
      exe_dir + L"\\moderngekko-run.exe",
      L"C:\\Users\\ansem\\Documents\\recompProjects\\ModernGekko-Template\\lib\\ModernGekko\\build\\moderngekko-run.exe");
  const std::wstring module = ResolvePath(
      exe_dir + L"\\gRIUPAF_recomp.dll",
      L"C:\\mg4\\RIUPAF\\gRIUPAF_recomp.dll");
  const std::wstring game = ResolvePath(
      exe_dir + L"\\OnePieceCruise2",
      L"C:\\Users\\ansem\\Documents\\recompProjects\\OnePieceCruise2");

  if (!PathExists(runner)) {
    ShowMissingError(L"moderngekko-run.exe", runner);
    return 1;
  }
  if (!PathExists(module)) {
    ShowMissingError(L"gRIUPAF_recomp.dll", module);
    return 1;
  }
  if (!PathExists(game)) {
    ShowMissingError(L"OnePieceCruise2", game);
    return 1;
  }

  const std::wstring extra_args = lpCmdLine ? lpCmdLine : L"";

  std::wstring cmd = L"\"" + runner + L"\"";
  cmd += L" --game \"" + game + L"\"";
  cmd += L" --module \"" + module + L"\"";
  cmd += L" --graphics Vulkan --audio Cubeb --title \"One Piece: Unlimited Cruise 2\"";
  if (!ContainsFpsFlag(extra_args)) {
    cmd += L" --fps 60";
  }
  if (!extra_args.empty()) {
    cmd += L" ";
    cmd += extra_args;
  }

  std::vector<wchar_t> cmd_buf(cmd.begin(), cmd.end());
  cmd_buf.push_back(L'\0');

  STARTUPINFOW si{};
  si.cb = sizeof(si);
  PROCESS_INFORMATION pi{};

  if (!CreateProcessW(runner.c_str(), cmd_buf.data(), nullptr, nullptr, FALSE,
                      CREATE_NO_WINDOW, nullptr, nullptr, &si, &pi)) {
    DWORD err = GetLastError();
    std::wstring msg = L"Impossible de lancer moderngekko-run.exe (code erreur Windows : ";
    msg += std::to_wstring(err);
    msg += L").\n\nChemin : " + runner;
    MessageBoxW(nullptr, msg.c_str(), L"One Piece: Unlimited Cruise 2", MB_ICONERROR | MB_OK);
    return 1;
  }

  WaitForSingleObject(pi.hProcess, INFINITE);

  DWORD exit_code = 0;
  if (!GetExitCodeProcess(pi.hProcess, &exit_code)) {
    exit_code = 1;
  }

  CloseHandle(pi.hThread);
  CloseHandle(pi.hProcess);
  return static_cast<int>(exit_code);
}
