#import "CefFlutterPlugin.h"

#import <Cocoa/Cocoa.h>
#import <objc/runtime.h>

#include <algorithm>
#include <cctype>
#include <climits>
#include <optional>
#include <map>
#include <memory>
#include <string>
#include <vector>

#include "include/cef_application_mac.h"
#include "include/base/cef_logging.h"
#include "include/cef_app.h"
#include "include/cef_browser.h"
#include "include/cef_browser_process_handler.h"
#include "include/cef_client.h"
#include "include/cef_frame.h"
#include "include/cef_load_handler.h"
#include "include/cef_permission_handler.h"
#include "include/cef_request_context.h"
#include "include/cef_request_handler.h"
#include "include/cef_resource_request_handler.h"
#include "include/wrapper/cef_library_loader.h"

@class CefBrowserManager;
class CefFlutterPluginImpl;

namespace {

const int64_t kMaxMessagePumpDelayMs = 1000 / 30;
const int64_t kMessagePumpDelayPlaceholder = INT_MAX;

BOOL g_is_handling_send_event = NO;

std::string ToStdString(NSString* value) {
  if (value == nil) {
    return std::string();
  }
  const char* utf8 = value.UTF8String;
  return utf8 == nullptr ? std::string() : std::string(utf8);
}

NSString* ToNSString(const CefString& value) {
  return [NSString stringWithUTF8String:value.ToString().c_str()] ?: @"";
}

NSString* TabIdString(const std::string& value) {
  return [NSString stringWithUTF8String:value.c_str()] ?: @"";
}

std::string Lowercase(std::string value) {
  std::transform(value.begin(), value.end(), value.begin(), [](unsigned char character) {
    return static_cast<char>(std::tolower(character));
  });
  return value;
}

struct AdblockFilterRule {
  enum class Kind {
    kHostAnchored,
    kHostContains,
    kUrlWildcard,
  };

  Kind kind;
  std::string pattern;
};

std::string ExtractHost(const std::string& raw_url) {
  const std::string lower = Lowercase(raw_url);
  const std::size_t scheme_end = lower.find("://");
  const std::size_t host_start = scheme_end == std::string::npos ? 0 : scheme_end + 3;
  if (host_start >= lower.size()) {
    return std::string();
  }
  const std::size_t host_end = lower.find_first_of("/?:#", host_start);
  if (host_end == std::string::npos) {
    return lower.substr(host_start);
  }
  return lower.substr(host_start, host_end - host_start);
}

bool MatchWildcard(const std::string& value, const std::string& pattern) {
  std::size_t cursor = 0;
  std::size_t start = 0;
  while (start <= pattern.size()) {
    const std::size_t end = pattern.find('*', start);
    const std::string segment =
        pattern.substr(start, end == std::string::npos ? std::string::npos : end - start);
    if (!segment.empty()) {
      const std::size_t index = value.find(segment, cursor);
      if (index == std::string::npos) {
        return false;
      }
      cursor = index + segment.size();
    }
    if (end == std::string::npos) {
      break;
    }
    start = end + 1;
  }
  return true;
}

bool MatchesAdblockRule(const std::string& raw_url, const AdblockFilterRule& rule) {
  const std::string lower_url = Lowercase(raw_url);
  const std::string host = ExtractHost(lower_url);
  switch (rule.kind) {
    case AdblockFilterRule::Kind::kHostAnchored:
      return host == rule.pattern ||
             (host.size() > rule.pattern.size() &&
              host.rfind("." + rule.pattern) == host.size() - rule.pattern.size() - 1);
    case AdblockFilterRule::Kind::kHostContains:
      return !host.empty() && host.find(rule.pattern) != std::string::npos;
    case AdblockFilterRule::Kind::kUrlWildcard:
      return MatchWildcard(lower_url, rule.pattern);
  }
}

std::vector<AdblockFilterRule> ParseAdblockFilters(NSArray<NSString*>* raw_filters) {
  std::vector<AdblockFilterRule> rules;
  if (![raw_filters isKindOfClass:[NSArray class]]) {
    return rules;
  }

  for (id entry in raw_filters) {
    if (![entry isKindOfClass:[NSString class]]) {
      continue;
    }
    const std::string raw = Lowercase(ToStdString((NSString*)entry));
    if (raw.empty()) {
      continue;
    }
    if (raw.rfind("||", 0) == 0 && raw.size() > 3 && raw.back() == '^') {
      rules.push_back({AdblockFilterRule::Kind::kHostAnchored,
                       raw.substr(2, raw.size() - 3)});
      continue;
    }
    if (raw.find('*') != std::string::npos) {
      rules.push_back({AdblockFilterRule::Kind::kUrlWildcard, raw});
      continue;
    }
    rules.push_back({AdblockFilterRule::Kind::kHostContains, raw});
  }
  return rules;
}

bool LooksLikeBlockedExtensionUrl(const std::string& raw_url) {
  const std::string url = Lowercase(raw_url);
  const bool is_crx = url.size() >= 4 && url.compare(url.size() - 4, 4, ".crx") == 0;
  return url.rfind("chrome-extension://", 0) == 0 ||
         url.rfind("chrome://extensions", 0) == 0 ||
         url.find("chrome.google.com/webstore") != std::string::npos ||
         url.find("chromewebstore.google.com") != std::string::npos ||
         is_crx;
}

std::string BlockedExtensionPageUrl() {
  return "data:text/html,"
         "<html><body style='margin:0;font-family:-apple-system,BlinkMacSystemFont,sans-serif;"
         "background:#0f172a;color:#e2e8f0;display:flex;align-items:center;justify-content:center;'>"
         "<div style='max-width:560px;padding:32px;text-align:left;'>"
         "<div style='display:inline-block;padding:6px 12px;border-radius:999px;background:#1e293b;"
         "color:#93c5fd;font-weight:700;font-size:12px;'>SECURITY POLICY</div>"
         "<h1 style='font-size:28px;line-height:1.2;margin:16px 0 12px;'>Chrome extensions are disabled</h1>"
         "<p style='font-size:15px;line-height:1.6;color:#cbd5e1;'>"
         "This desktop build blocks Chrome Web Store, chrome-extension URLs, and CRX installs."
         "</p></div></body></html>";
}

std::string BlockedByAdblockPageUrl() {
  return "data:text/html,"
         "<html><body style='margin:0;font-family:-apple-system,BlinkMacSystemFont,sans-serif;"
         "background:#111827;color:#e5e7eb;display:flex;align-items:center;justify-content:center;'>"
         "<div style='max-width:560px;padding:32px;text-align:left;'>"
         "<div style='display:inline-block;padding:6px 12px;border-radius:999px;background:#1f2937;"
         "color:#fbbf24;font-weight:700;font-size:12px;'>SIMPLE ADBLOCK</div>"
         "<h1 style='font-size:28px;line-height:1.2;margin:16px 0 12px;'>Request blocked</h1>"
         "<p style='font-size:15px;line-height:1.6;color:#d1d5db;'>"
         "This page navigation matched an enabled adblock filter."
         "</p></div></body></html>";
}

bool IsPointerLockTestUrl(const std::string& raw_url) {
  return Lowercase(raw_url) == "fubuki://pointer-lock-test";
}

std::string PercentEncodeForDataUrl(NSString* value) {
  if (value == nil) {
    return std::string();
  }

  NSMutableCharacterSet* allowed_characters =
      [[NSCharacterSet alphanumericCharacterSet] mutableCopy];
  [allowed_characters addCharactersInString:@"-._~!$'()*+,;:@/"];
  NSString* encoded = [value stringByAddingPercentEncodingWithAllowedCharacters:allowed_characters];
  return ToStdString(encoded ?: value);
}

std::string PointerLockTestPageUrl() {
  NSString* html =
      @"<!doctype html>"
       "<html>"
       "<head>"
       "<meta charset='utf-8'>"
       "<meta name='viewport' content='width=device-width, initial-scale=1'>"
       "<title>Fubuki Pointer Lock Test</title>"
       "<style>"
       ":root{color-scheme:dark;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',sans-serif;}"
       "body{margin:0;min-height:100vh;background:radial-gradient(circle at top,#1e293b,#020617 72%);"
       "color:#e2e8f0;display:flex;align-items:center;justify-content:center;}"
       ".panel{width:min(920px,calc(100vw - 32px));padding:24px;border-radius:24px;background:rgba(15,23,42,.92);"
       "box-shadow:0 24px 80px rgba(15,23,42,.45);border:1px solid rgba(148,163,184,.18);}"
       "h1{margin:0 0 8px;font-size:32px;}p{margin:0 0 12px;color:#cbd5e1;line-height:1.5;}"
       ".row{display:flex;gap:12px;flex-wrap:wrap;margin:16px 0 18px;}"
       "button{appearance:none;border:0;border-radius:999px;padding:12px 18px;font:600 14px inherit;"
       "cursor:pointer;background:#38bdf8;color:#082f49;}"
       "button.secondary{background:#1e293b;color:#e2e8f0;border:1px solid rgba(148,163,184,.25);}"
       "#game{width:min(100%,860px);height:420px;border-radius:18px;border:1px solid rgba(56,189,248,.4);"
       "background:linear-gradient(135deg,#0f172a,#0b1120);display:block;cursor:crosshair;}"
       "#status,#log{font:13px/1.5 ui-monospace,SFMono-Regular,Menlo,monospace;}"
       "#status{margin:0 0 12px;color:#7dd3fc;}#log{max-height:180px;overflow:auto;white-space:pre-wrap;"
       "background:rgba(15,23,42,.7);border-radius:16px;padding:16px;border:1px solid rgba(148,163,184,.14);}"
       "</style>"
       "</head>"
       "<body>"
       "<div class='panel'>"
       "<h1>Pointer Lock Test</h1>"
       "<p>Click the canvas or buttons below. The page requests pointer lock directly from the user gesture, "
       "logs success and failure, and keeps fullscreen after pointer lock when requested.</p>"
       "<div class='row'>"
       "<button id='lockButton'>Lock Pointer</button>"
       "<button id='lockFullscreenButton' class='secondary'>Lock Pointer Then Fullscreen</button>"
       "<button id='rawButton' class='secondary'>Try Raw Mouse Input</button>"
       "<button id='exitButton' class='secondary'>Exit Pointer Lock</button>"
       "</div>"
       "<div id='status'>status: idle</div>"
       "<canvas id='game' width='860' height='420'></canvas>"
       "<pre id='log'></pre>"
       "</div>"
       "<script>"
       "const canvas=document.getElementById('game');"
       "const logNode=document.getElementById('log');"
       "const statusNode=document.getElementById('status');"
       "const ctx=canvas.getContext('2d');"
       "let position={x:canvas.width/2,y:canvas.height/2};"
       "function log(...args){const line=args.map((value)=>String(value)).join(' ');"
       "console.log('[pointer-lock-test]',line);logNode.textContent+=line+'\\n';logNode.scrollTop=logNode.scrollHeight;}"
       "function setStatus(value){statusNode.textContent='status: '+value;log(value);}"
       "function draw(){ctx.clearRect(0,0,canvas.width,canvas.height);ctx.fillStyle='#38bdf8';ctx.fillRect(0,0,canvas.width,canvas.height);"
       "ctx.fillStyle='#0f172a';ctx.fillRect(3,3,canvas.width-6,canvas.height-6);ctx.strokeStyle='#7dd3fc';ctx.lineWidth=2;"
       "ctx.beginPath();ctx.moveTo(position.x-18,position.y);ctx.lineTo(position.x+18,position.y);ctx.moveTo(position.x,position.y-18);"
       "ctx.lineTo(position.x,position.y+18);ctx.stroke();ctx.fillStyle='#e2e8f0';ctx.fillText('Click to request pointer lock',18,28);}"
       "async function requestLockWithFallback(){try{await canvas.requestPointerLock({unadjustedMovement:true});"
       "setStatus('raw pointer lock requested');}catch(error){log('raw pointer lock failed',error);await canvas.requestPointerLock();"
       "setStatus('fallback pointer lock requested');}}"
       "async function requestLockOnly(){await canvas.requestPointerLock();setStatus('requestPointerLock called');}"
       "async function requestLockThenFullscreen(){await canvas.requestPointerLock();setStatus('pointer lock requested before fullscreen');"
       "if(!document.fullscreenElement){await document.documentElement.requestFullscreen();log('requestFullscreen called after pointer lock');}}"
       "document.addEventListener('pointerlockchange',()=>{const locked=document.pointerLockElement===canvas;"
       "setStatus(locked?'pointerlockchange locked':'pointerlockchange unlocked');"
       "log('pointerlockchange',document.pointerLockElement&&document.pointerLockElement.id);});"
       "document.addEventListener('pointerlockerror',()=>{setStatus('pointerlockerror');console.error('[pointer-lock-test] pointerlockerror');});"
       "document.addEventListener('fullscreenchange',()=>{log('fullscreenchange',Boolean(document.fullscreenElement));});"
       "document.addEventListener('mousemove',(event)=>{if(document.pointerLockElement===canvas){"
       "position.x=Math.max(0,Math.min(canvas.width,position.x+event.movementX));"
       "position.y=Math.max(0,Math.min(canvas.height,position.y+event.movementY));draw();"
       "log('locked movement',event.movementX,event.movementY);}});"
       "canvas.addEventListener('click',async()=>{try{await requestLockOnly();}catch(error){console.error('[pointer-lock-test] click exception',error);"
       "setStatus('requestPointerLock exception');}});"
       "document.getElementById('lockButton').addEventListener('click',async()=>{try{await requestLockOnly();}catch(error){"
       "console.error('[pointer-lock-test] lock button exception',error);setStatus('requestPointerLock exception');}});"
       "document.getElementById('lockFullscreenButton').addEventListener('click',async()=>{try{await requestLockThenFullscreen();}"
       "catch(error){console.error('[pointer-lock-test] fullscreen flow exception',error);setStatus('pointer lock + fullscreen exception');}});"
       "document.getElementById('rawButton').addEventListener('click',async()=>{try{await requestLockWithFallback();}catch(error){"
       "console.error('[pointer-lock-test] raw fallback exception',error);setStatus('raw pointer lock exception');}});"
       "document.getElementById('exitButton').addEventListener('click',()=>{document.exitPointerLock();if(document.fullscreenElement){document.exitFullscreen();}"
       "setStatus('exit requested');});"
       "window.addEventListener('keydown',(event)=>{if(event.key==='Escape'){log('escape pressed');}});"
       "draw();log('ready');"
       "</script>"
       "</body>"
       "</html>";
  return "data:text/html;charset=utf-8," + PercentEncodeForDataUrl(html);
}

std::string ResolvePageUrl(const std::string& raw_url) {
  if (LooksLikeBlockedExtensionUrl(raw_url)) {
    return BlockedExtensionPageUrl();
  }
  if (IsPointerLockTestUrl(raw_url)) {
    return PointerLockTestPageUrl();
  }
  return raw_url;
}

bool IsPointerLockPermissionRequest(uint32_t requested_permissions) {
  return (requested_permissions & CEF_PERMISSION_TYPE_POINTER_LOCK) != 0;
}

bool IsPointerLockOnlyPermissionRequest(uint32_t requested_permissions) {
  return requested_permissions == CEF_PERMISSION_TYPE_POINTER_LOCK;
}

std::string DescribePermissionRequestTypes(uint32_t requested_permissions) {
  if (requested_permissions == CEF_PERMISSION_TYPE_NONE) {
    return "none";
  }

  struct PermissionFlagEntry {
    uint32_t flag;
    const char* name;
  };

  static const PermissionFlagEntry kPermissionFlags[] = {
      {CEF_PERMISSION_TYPE_AR_SESSION, "AR_SESSION"},
      {CEF_PERMISSION_TYPE_CAMERA_PAN_TILT_ZOOM, "CAMERA_PAN_TILT_ZOOM"},
      {CEF_PERMISSION_TYPE_CAMERA_STREAM, "CAMERA_STREAM"},
      {CEF_PERMISSION_TYPE_CAPTURED_SURFACE_CONTROL, "CAPTURED_SURFACE_CONTROL"},
      {CEF_PERMISSION_TYPE_CLIPBOARD, "CLIPBOARD"},
      {CEF_PERMISSION_TYPE_TOP_LEVEL_STORAGE_ACCESS, "TOP_LEVEL_STORAGE_ACCESS"},
      {CEF_PERMISSION_TYPE_DISK_QUOTA, "DISK_QUOTA"},
      {CEF_PERMISSION_TYPE_LOCAL_FONTS, "LOCAL_FONTS"},
      {CEF_PERMISSION_TYPE_GEOLOCATION, "GEOLOCATION"},
      {CEF_PERMISSION_TYPE_HAND_TRACKING, "HAND_TRACKING"},
      {CEF_PERMISSION_TYPE_IDENTITY_PROVIDER, "IDENTITY_PROVIDER"},
      {CEF_PERMISSION_TYPE_IDLE_DETECTION, "IDLE_DETECTION"},
      {CEF_PERMISSION_TYPE_MIC_STREAM, "MIC_STREAM"},
      {CEF_PERMISSION_TYPE_MIDI_SYSEX, "MIDI_SYSEX"},
      {CEF_PERMISSION_TYPE_MULTIPLE_DOWNLOADS, "MULTIPLE_DOWNLOADS"},
      {CEF_PERMISSION_TYPE_NOTIFICATIONS, "NOTIFICATIONS"},
      {CEF_PERMISSION_TYPE_KEYBOARD_LOCK, "KEYBOARD_LOCK"},
      {CEF_PERMISSION_TYPE_POINTER_LOCK, "POINTER_LOCK"},
      {CEF_PERMISSION_TYPE_PROTECTED_MEDIA_IDENTIFIER, "PROTECTED_MEDIA_IDENTIFIER"},
      {CEF_PERMISSION_TYPE_REGISTER_PROTOCOL_HANDLER, "REGISTER_PROTOCOL_HANDLER"},
      {CEF_PERMISSION_TYPE_STORAGE_ACCESS, "STORAGE_ACCESS"},
      {CEF_PERMISSION_TYPE_VR_SESSION, "VR_SESSION"},
      {CEF_PERMISSION_TYPE_WEB_APP_INSTALLATION, "WEB_APP_INSTALLATION"},
      {CEF_PERMISSION_TYPE_WINDOW_MANAGEMENT, "WINDOW_MANAGEMENT"},
      {CEF_PERMISSION_TYPE_FILE_SYSTEM_ACCESS, "FILE_SYSTEM_ACCESS"},
#if CEF_API_ADDED(13600)
      {CEF_PERMISSION_TYPE_LOCAL_NETWORK_ACCESS, "LOCAL_NETWORK_ACCESS"},
#endif
#if CEF_API_ADDED(14500)
      {CEF_PERMISSION_TYPE_LOCAL_NETWORK, "LOCAL_NETWORK"},
      {CEF_PERMISSION_TYPE_LOOPBACK_NETWORK, "LOOPBACK_NETWORK"},
#endif
#if CEF_API_ADDED(14700)
      {CEF_PERMISSION_TYPE_SENSORS, "SENSORS"},
#endif
  };

  std::string description;
  uint32_t remaining_permissions = requested_permissions;
  for (const auto& entry : kPermissionFlags) {
    if ((requested_permissions & entry.flag) == 0) {
      continue;
    }
    if (!description.empty()) {
      description += "|";
    }
    description += entry.name;
    remaining_permissions &= ~entry.flag;
  }

  if (remaining_permissions != 0) {
    if (!description.empty()) {
      description += "|";
    }
    description += "UNKNOWN(" + std::to_string(remaining_permissions) + ")";
  }

  return description;
}

bool IsDevelopmentBuild() {
#if DEBUG
  return true;
#else
  return false;
#endif
}

std::string NormalizeOrigin(const std::string& raw_origin) {
  NSString* origin = [NSString stringWithUTF8String:raw_origin.c_str()] ?: @"";
  NSURLComponents* components = [NSURLComponents componentsWithString:origin];
  if (components == nil || components.scheme.length == 0 || components.host.length == 0) {
    return Lowercase(raw_origin);
  }

  NSString* host = components.host.lowercaseString;
  if ([host containsString:@":"] && ![host hasPrefix:@"["]) {
    host = [NSString stringWithFormat:@"[%@]", host];
  }
  NSMutableString* normalized =
      [NSMutableString stringWithFormat:@"%@://%@", components.scheme.lowercaseString, host];
  if (components.port != nil) {
    [normalized appendFormat:@":%@", components.port];
  }
  return ToStdString(normalized);
}

bool IsLoopbackOrigin(const std::string& normalized_origin) {
  NSString* origin = [NSString stringWithUTF8String:normalized_origin.c_str()];
  NSURLComponents* components = [NSURLComponents componentsWithString:origin];
  if (components == nil || components.host.length == 0) {
    return false;
  }

  NSString* host = components.host.lowercaseString;
  return [host isEqualToString:@"localhost"] || [host isEqualToString:@"127.0.0.1"] ||
         [host isEqualToString:@"::1"];
}

void AssignPath(cef_string_t* target, NSString* value) {
  if (target == nullptr) {
    return;
  }

  target->str = nullptr;
  target->length = 0;
  target->dtor = nullptr;

  CefString path;
  if (value != nil && value.length > 0) {
    path.FromString(ToStdString(value));
  }

  if (auto* source = path.GetWritableStruct()) {
    target->str = source->str;
    target->length = source->length;
    target->dtor = source->dtor;
    source->str = nullptr;
    source->length = 0;
    source->dtor = nullptr;
    path.Detach();
  }
}

class TabClientHandler final : public CefClient,
                               public CefDisplayHandler,
                               public CefLifeSpanHandler,
                               public CefLoadHandler,
                               public CefPermissionHandler,
                               public CefRequestHandler,
                               public CefResourceRequestHandler {
 public:
  TabClientHandler(CefBrowserManager* plugin, std::string tab_id)
      : plugin_(plugin), tab_id_(std::move(tab_id)) {}

  CefRefPtr<CefDisplayHandler> GetDisplayHandler() override { return this; }
  CefRefPtr<CefLifeSpanHandler> GetLifeSpanHandler() override { return this; }
  CefRefPtr<CefLoadHandler> GetLoadHandler() override { return this; }
  CefRefPtr<CefPermissionHandler> GetPermissionHandler() override { return this; }
  CefRefPtr<CefRequestHandler> GetRequestHandler() override { return this; }

  void OnAddressChange(CefRefPtr<CefBrowser> browser,
                       CefRefPtr<CefFrame> frame,
                       const CefString& url) override;
  void OnTitleChange(CefRefPtr<CefBrowser> browser,
                     const CefString& title) override;
  void OnFaviconURLChange(CefRefPtr<CefBrowser> browser,
                          const std::vector<CefString>& icon_urls) override;
  bool OnConsoleMessage(CefRefPtr<CefBrowser> browser,
                        cef_log_severity_t level,
                        const CefString& message,
                        const CefString& source,
                        int line) override;
  void OnLoadingStateChange(CefRefPtr<CefBrowser> browser,
                            bool is_loading,
                            bool can_go_back,
                            bool can_go_forward) override;
  void OnLoadError(CefRefPtr<CefBrowser> browser,
                   CefRefPtr<CefFrame> frame,
                   ErrorCode error_code,
                   const CefString& error_text,
                   const CefString& failed_url) override;
  bool OnShowPermissionPrompt(CefRefPtr<CefBrowser> browser,
                              uint64_t prompt_id,
                              const CefString& requesting_origin,
                              uint32_t requested_permissions,
                              CefRefPtr<CefPermissionPromptCallback> callback) override;
  void OnDismissPermissionPrompt(CefRefPtr<CefBrowser> browser,
                                 uint64_t prompt_id,
                                 cef_permission_request_result_t result) override;
  bool OnBeforeBrowse(CefRefPtr<CefBrowser> browser,
                      CefRefPtr<CefFrame> frame,
                      CefRefPtr<CefRequest> request,
                      bool user_gesture,
                      bool is_redirect) override;
  bool OnBeforePopup(CefRefPtr<CefBrowser> browser,
                     CefRefPtr<CefFrame> frame,
                     int popup_id,
                     const CefString& target_url,
                     const CefString& target_frame_name,
                     WindowOpenDisposition target_disposition,
                     bool user_gesture,
                     const CefPopupFeatures& popup_features,
                     CefWindowInfo& window_info,
                     CefRefPtr<CefClient>& client,
                     CefBrowserSettings& settings,
                     CefRefPtr<CefDictionaryValue>& extra_info,
                     bool* no_javascript_access) override;
  CefRefPtr<CefResourceRequestHandler> GetResourceRequestHandler(
      CefRefPtr<CefBrowser> browser,
      CefRefPtr<CefFrame> frame,
      CefRefPtr<CefRequest> request,
      bool is_navigation,
      bool is_download,
      const CefString& request_initiator,
      bool& disable_default_handling) override;
  cef_return_value_t OnBeforeResourceLoad(CefRefPtr<CefBrowser> browser,
                                          CefRefPtr<CefFrame> frame,
                                          CefRefPtr<CefRequest> request,
                                          CefRefPtr<CefCallback> callback) override;
  void OnAfterCreated(CefRefPtr<CefBrowser> browser) override;
  void OnBeforeClose(CefRefPtr<CefBrowser> browser) override;

 private:
  CefBrowserManager* plugin_;
  const std::string tab_id_;

  IMPLEMENT_REFCOUNTING(TabClientHandler);
};

class FlutterCefApp final : public CefApp, public CefBrowserProcessHandler {
 public:
  explicit FlutterCefApp(CefFlutterPluginImpl* plugin) : plugin_(plugin) {}

  CefRefPtr<CefBrowserProcessHandler> GetBrowserProcessHandler() override {
    return this;
  }

  void OnBeforeCommandLineProcessing(const CefString& process_type,
                                     CefRefPtr<CefCommandLine> command_line) override {
    // Avoid the recurring macOS keychain prompt for Chromium Safe Storage.
    command_line->AppendSwitch("use-mock-keychain");
  }

  void OnScheduleMessagePumpWork(int64_t delay_ms) override;

 private:
  CefFlutterPluginImpl* plugin_;

  IMPLEMENT_REFCOUNTING(FlutterCefApp);
};

struct TabEntry {
  std::string tab_id;
  NSView* container_view = nil;
  CefRefPtr<CefBrowser> browser;
  CefRefPtr<TabClientHandler> handler;
  std::string pending_url = "about:blank";
  bool closing = false;
  bool focused = false;
};

struct PendingPermissionPrompt {
  std::string tab_id;
  std::string origin;
  std::string permission;
  CefRefPtr<CefPermissionPromptCallback> callback;
};

}  // namespace

@interface NSApplication (FubukiCefApplication) <CefAppProtocol>
- (void)fubuki_cefSendEvent:(NSEvent*)event;
@end

@implementation NSApplication (FubukiCefApplication)

+ (void)load {
  Method original = class_getInstanceMethod(self, @selector(sendEvent:));
  Method replacement = class_getInstanceMethod(self, @selector(fubuki_cefSendEvent:));
  method_exchangeImplementations(original, replacement);
}

- (BOOL)isHandlingSendEvent {
  return g_is_handling_send_event;
}

- (void)setHandlingSendEvent:(BOOL)handlingSendEvent {
  g_is_handling_send_event = handlingSendEvent;
}

- (void)fubuki_cefSendEvent:(NSEvent*)event {
  CefScopedSendingEvent sending_event;
  [self fubuki_cefSendEvent:event];
}

@end

@interface CefBrowserManager : NSObject
@property(nonatomic, copy) FlutterEventSink eventSink;
- (BOOL)initializeIfNeeded:(FlutterError* __autoreleasing*)error;
- (void)shutdown;
- (void)createTab:(NSString*)tabId;
- (void)closeTab:(NSString*)tabId;
- (void)attachTab:(NSString*)tabId toContainer:(NSView*)containerView;
- (void)detachTab:(NSString*)tabId fromContainer:(NSView*)containerView;
- (void)resizeTab:(NSString*)tabId;
- (void)loadUrl:(NSString*)url forTab:(NSString*)tabId;
- (void)updateSettings:(NSDictionary*)settings;
- (void)goBack:(NSString*)tabId;
- (void)goForward:(NSString*)tabId;
- (void)reload:(NSString*)tabId;
- (void)stop:(NSString*)tabId;
- (void)openDevTools:(NSString*)tabId;
- (void)respondToPermissionPrompt:(uint64_t)promptId
                           forTab:(NSString*)tabId
                            allow:(BOOL)allow;
- (void)dismissPermissionPrompt:(uint64_t)promptId forTab:(NSString*)tabId;
- (void)syncPermissionDecisions:(NSArray<NSDictionary*>*)decisions;
- (void)emitPageMetadataForTab:(const std::string&)tabId
                         title:(NSString*)title
                           url:(NSString*)url
                    faviconUrl:(NSString*)faviconUrl;
- (void)emitLoadStateForTab:(const std::string&)tabId isLoading:(BOOL)isLoading;
- (void)emitLoadErrorForTab:(const std::string&)tabId
                       code:(int)code
                  errorText:(NSString*)errorText
                  failedUrl:(NSString*)failedUrl;
- (void)emitPopupRequestForTab:(const std::string&)tabId
                     targetUrl:(NSString*)targetUrl
                     frameName:(NSString*)frameName;
- (void)emitPermissionPromptForTab:(const std::string&)tabId
                          promptId:(uint64_t)promptId
                            origin:(NSString*)origin
                        permission:(NSString*)permission;
- (void)emitEngineFocusChangedForTab:(const std::string&)tabId focused:(BOOL)focused;
- (void)browserCreated:(CefRefPtr<CefBrowser>)browser forTab:(const std::string&)tabId;
- (void)browserClosedForTab:(const std::string&)tabId;
- (void)setBrowserFocus:(BOOL)focused forTab:(NSString*)tabId;
- (BOOL)handlePermissionPromptForTab:(const std::string&)tabId
                            promptId:(uint64_t)promptId
                               origin:(NSString*)origin
               requestedPermissions:(uint32_t)requestedPermissions
                            callback:(CefRefPtr<CefPermissionPromptCallback>)callback;
- (void)dismissPendingPermissionPrompt:(uint64_t)promptId
                                result:(cef_permission_request_result_t)result;
- (BOOL)shouldBlockRequestUrl:(const std::string&)url isMainFrame:(BOOL)isMainFrame;
@end

@interface CefContainerView : NSView
@property(nonatomic, weak) CefBrowserManager* manager;
@property(nonatomic, copy) NSString* tabId;
@end

@implementation CefContainerView

- (BOOL)acceptsFirstMouse:(NSEvent*)event {
  return YES;
}

- (BOOL)canBecomeKeyView {
  return YES;
}

- (BOOL)acceptsFirstResponder {
  return YES;
}

- (BOOL)becomeFirstResponder {
  [self.manager setBrowserFocus:YES forTab:self.tabId];
  return [super becomeFirstResponder];
}

- (BOOL)resignFirstResponder {
  [self.manager setBrowserFocus:NO forTab:self.tabId];
  return [super resignFirstResponder];
}

- (void)mouseDown:(NSEvent*)event {
  [[self window] makeFirstResponder:self];
  [self.manager setBrowserFocus:YES forTab:self.tabId];
  [super mouseDown:event];
}

- (void)rightMouseDown:(NSEvent*)event {
  [[self window] makeFirstResponder:self];
  [self.manager setBrowserFocus:YES forTab:self.tabId];
  [super rightMouseDown:event];
}

- (void)otherMouseDown:(NSEvent*)event {
  [[self window] makeFirstResponder:self];
  [self.manager setBrowserFocus:YES forTab:self.tabId];
  [super otherMouseDown:event];
}

- (void)layout {
  [super layout];
  [self.manager resizeTab:self.tabId];
}

- (void)dealloc {
  LOG(INFO) << "CefContainerView dealloc tab=" << ToStdString(self.tabId)
            << " view=" << (__bridge void*)self;
  [self.manager detachTab:self.tabId fromContainer:self];
}

@end

class CefFlutterPluginImpl {
 public:
  explicit CefFlutterPluginImpl(CefBrowserManager* manager) : manager_(manager) {}

  bool Initialize(FlutterError* __autoreleasing* error) {
    if (initialized_) {
      return true;
    }

    NSString* app_name = NSBundle.mainBundle.bundleURL.lastPathComponent.stringByDeletingPathExtension;
    NSString* framework_root =
        [NSBundle.mainBundle.privateFrameworksPath
            stringByAppendingPathComponent:@"Chromium Embedded Framework.framework"];
    NSString* helper_root =
        [NSBundle.mainBundle.privateFrameworksPath
            stringByAppendingPathComponent:[NSString stringWithFormat:@"%@ Helper.app/Contents/MacOS/%@ Helper",
                                                                     app_name,
                                                                     app_name]];

    if (![NSFileManager.defaultManager fileExistsAtPath:framework_root]) {
      if (error != nullptr) {
        *error = [FlutterError errorWithCode:@"cef_missing_framework"
                                     message:@"Chromium Embedded Framework.framework was not bundled."
                                     details:framework_root];
      }
      return false;
    }

    if (![NSFileManager.defaultManager fileExistsAtPath:helper_root]) {
      if (error != nullptr) {
        *error = [FlutterError errorWithCode:@"cef_missing_helper"
                                     message:@"CEF helper executable was not bundled."
                                     details:helper_root];
      }
      return false;
    }

    library_loader_ = std::make_unique<CefScopedLibraryLoader>();
    if (!library_loader_->LoadInMain()) {
      library_loader_.reset();
      if (error != nullptr) {
        *error = [FlutterError errorWithCode:@"cef_load_library_failed"
                                     message:@"Failed to load Chromium Embedded Framework in the main process."
                                     details:nil];
      }
      return false;
    }

    CefSettings settings;
    settings.no_sandbox = true;
    settings.external_message_pump = true;
    settings.windowless_rendering_enabled = false;
    settings.log_severity = LOGSEVERITY_INFO;

    NSArray<NSURL*>* support_urls =
        [NSFileManager.defaultManager URLsForDirectory:NSApplicationSupportDirectory
                                             inDomains:NSUserDomainMask];
    NSURL* support_url = support_urls.firstObject;
    NSString* cache_root = [[support_url path] stringByAppendingPathComponent:@"FubukiBrowser/CEF"];
    NSString* cache_path = [cache_root stringByAppendingPathComponent:@"Default"];
    [NSFileManager.defaultManager createDirectoryAtPath:cache_path
                            withIntermediateDirectories:YES
                                             attributes:nil
                                                  error:nil];
    AssignPath(&settings.browser_subprocess_path, helper_root);
    AssignPath(&settings.root_cache_path, cache_root);
    AssignPath(&settings.cache_path, cache_path);

    CefMainArgs main_args;
    application_ = new FlutterCefApp(this);
    initialized_ = CefInitialize(main_args, settings, application_, nullptr);
    if (!initialized_) {
      application_ = nullptr;
      if (error != nullptr) {
        *error = [FlutterError errorWithCode:@"cef_initialize_failed"
                                     message:@"CefInitialize returned false."
                                     details:nil];
      }
      return false;
    }

    StartMessagePump();
    return true;
  }

  void Shutdown() {
    if (!initialized_) {
      return;
    }

    [message_pump_timer_ invalidate];
    message_pump_timer_ = nil;
    pending_permission_prompts_.clear();
    persisted_permission_decisions_.clear();
    tabs_.clear();
    CefShutdown();
    application_ = nullptr;
    library_loader_.reset();
    initialized_ = false;
  }

  void StartMessagePump() {
    if (!initialized_) {
      return;
    }

    ScheduleMessagePumpWork(0);
  }

  void ScheduleMessagePumpWork(int64_t delay_ms) {
    if (!initialized_) {
      return;
    }

    if (delay_ms <= 0) {
      DoMessagePumpWork();
      return;
    }

    if (delay_ms == kMessagePumpDelayPlaceholder && message_pump_timer_ != nil) {
      return;
    }

    [message_pump_timer_ invalidate];
    if (delay_ms > kMaxMessagePumpDelayMs) {
      delay_ms = kMaxMessagePumpDelayMs;
    }

    const NSTimeInterval delay = static_cast<NSTimeInterval>(delay_ms) / 1000.0;
    message_pump_timer_ =
        [NSTimer timerWithTimeInterval:delay
                               repeats:NO
                                 block:^(__unused NSTimer* timer) {
                                   message_pump_timer_ = nil;
                                   if (initialized_) {
                                     DoMessagePumpWork();
                                   }
                                 }];
    [NSRunLoop.currentRunLoop addTimer:message_pump_timer_
                               forMode:NSRunLoopCommonModes];
    [NSRunLoop.currentRunLoop addTimer:message_pump_timer_
                               forMode:NSEventTrackingRunLoopMode];
  }

  void DoMessagePumpWork() {
    if (message_pump_active_) {
      message_pump_reentrancy_detected_ = true;
      return;
    }

    message_pump_reentrancy_detected_ = false;
    message_pump_active_ = true;
    CefDoMessageLoopWork();
    message_pump_active_ = false;

    if (message_pump_reentrancy_detected_) {
      ScheduleMessagePumpWork(0);
    } else if (message_pump_timer_ == nil) {
      ScheduleMessagePumpWork(kMessagePumpDelayPlaceholder);
    }
  }

  void CreateTab(NSString* tab_id) {
    std::string key = ToStdString(tab_id);
    if (tabs_.find(key) != tabs_.end()) {
      return;
    }

    auto entry = std::make_unique<TabEntry>();
    entry->tab_id = key;
    entry->handler = new TabClientHandler(manager_, key);
    tabs_[key] = std::move(entry);
  }

  void CloseTab(NSString* tab_id) {
    const std::string key = ToStdString(tab_id);
    auto it = tabs_.find(key);
    if (it == tabs_.end()) {
      LOG(INFO) << "CloseTab ignored missing tab=" << key;
      return;
    }

    LOG(INFO) << "CloseTab requested tab=" << key
              << " has_browser=" << static_cast<bool>(it->second->browser)
              << " container=" << (it->second->container_view != nil)
              << " closing=" << it->second->closing;
    if (it->second->browser) {
      it->second->closing = true;
      DismissPendingPermissionPromptsForTab(key);
      NSView* browser_view =
          (__bridge NSView*)it->second->browser->GetHost()->GetWindowHandle();
      if (browser_view != nil) {
        LOG(INFO) << "CloseTab removing browser view tab=" << key
                  << " browser_view=" << (__bridge void*)browser_view;
        [browser_view removeFromSuperview];
      }
      it->second->container_view = nil;
      it->second->browser->GetHost()->CloseBrowser(true);
      return;
    }
    DismissPendingPermissionPromptsForTab(key);
    LOG(INFO) << "CloseTab erasing unattached tab=" << key;
    tabs_.erase(it);
  }

  void AttachTab(NSString* tab_id, NSView* container_view) {
    const std::string key = ToStdString(tab_id);
    auto* entry = GetOrCreateEntry(key);
    if (entry->closing) {
      LOG(INFO) << "AttachTab skipped closing tab=" << key
                << " container=" << (__bridge void*)container_view;
      return;
    }
    LOG(INFO) << "AttachTab tab=" << key
              << " container=" << (__bridge void*)container_view
              << " has_browser=" << static_cast<bool>(entry->browser);
    entry->container_view = container_view;
    if (entry->browser) {
      AttachExistingBrowserView(*entry);
      return;
    }
    CreateBrowserIfPossible(*entry);
  }

  void DetachTab(NSString* tab_id, NSView* container_view) {
    auto it = tabs_.find(ToStdString(tab_id));
    if (it == tabs_.end()) {
      LOG(INFO) << "DetachTab ignored missing tab=" << ToStdString(tab_id);
      return;
    }
    LOG(INFO) << "DetachTab tab=" << it->second->tab_id
              << " container=" << (__bridge void*)container_view
              << " matches=" << (it->second->container_view == container_view)
              << " closing=" << it->second->closing;
    if (it->second->container_view == container_view) {
      it->second->container_view = nil;
    }
  }

  void ResizeTab(NSString* tab_id) {
    auto it = tabs_.find(ToStdString(tab_id));
    if (it == tabs_.end() || !it->second->browser || it->second->container_view == nil) {
      return;
    }

    NSView* browser_view =
        (__bridge NSView*)it->second->browser->GetHost()->GetWindowHandle();
    if (browser_view == nil) {
      return;
    }

    browser_view.frame = it->second->container_view.bounds;
    [browser_view setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
    it->second->browser->GetHost()->NotifyMoveOrResizeStarted();
  }

  void LoadUrl(NSString* tab_id, NSString* url) {
    auto* entry = GetOrCreateEntry(ToStdString(tab_id));
    if (entry->closing) {
      return;
    }
    entry->pending_url = LooksLikeBlockedExtensionUrl(ToStdString(url))
                             ? BlockedExtensionPageUrl()
                             : ResolvePageUrl(ToStdString(url));
    if (entry->browser) {
      entry->browser->GetMainFrame()->LoadURL(entry->pending_url);
    }
  }

  void UpdateSettings(NSDictionary* settings) {
    if (![settings isKindOfClass:[NSDictionary class]]) {
      return;
    }

    id enabled_value = settings[@"adblockEnabled"];
    adblock_enabled_ = [enabled_value respondsToSelector:@selector(boolValue)] &&
                       [enabled_value boolValue];
    adblock_rules_ = ParseAdblockFilters(settings[@"adblockFilters"]);
  }

  void GoBack(NSString* tab_id) {
    if (auto browser = GetBrowser(tab_id); browser && browser->CanGoBack()) {
      browser->GoBack();
    }
  }

  void GoForward(NSString* tab_id) {
    if (auto browser = GetBrowser(tab_id); browser && browser->CanGoForward()) {
      browser->GoForward();
    }
  }

  void Reload(NSString* tab_id) {
    if (auto browser = GetBrowser(tab_id)) {
      browser->Reload();
    }
  }

  void Stop(NSString* tab_id) {
    if (auto browser = GetBrowser(tab_id)) {
      browser->StopLoad();
    }
  }

  void OpenDevTools(NSString* tab_id) {
    auto browser = GetBrowser(tab_id);
    if (!browser) {
      return;
    }

    CefWindowInfo window_info;
    browser->GetHost()->ShowDevTools(window_info, browser->GetHost()->GetClient(),
                                     CefBrowserSettings(), CefPoint());
  }

  void RespondToPermissionPrompt(NSString* tab_id, uint64_t prompt_id, bool allow) {
    auto it = pending_permission_prompts_.find(prompt_id);
    if (it == pending_permission_prompts_.end()) {
      LOG(INFO) << "RespondToPermissionPrompt ignored missing prompt_id=" << prompt_id;
      return;
    }
    if (it->second->tab_id != ToStdString(tab_id)) {
      LOG(WARNING) << "RespondToPermissionPrompt tab mismatch prompt_id=" << prompt_id
                   << " expected=" << it->second->tab_id
                   << " actual=" << ToStdString(tab_id);
      return;
    }

    LOG(INFO) << "RespondToPermissionPrompt tab=" << it->second->tab_id
              << " prompt_id=" << prompt_id << " allow=" << allow
              << " origin=" << it->second->origin;
    if (it->second->callback) {
      it->second->callback->Continue(allow ? CEF_PERMISSION_RESULT_ACCEPT
                                           : CEF_PERMISSION_RESULT_DENY);
    }
    pending_permission_prompts_.erase(it);
  }

  void DismissPermissionPrompt(NSString* tab_id, uint64_t prompt_id) {
    auto it = pending_permission_prompts_.find(prompt_id);
    if (it == pending_permission_prompts_.end()) {
      return;
    }
    if (it->second->tab_id != ToStdString(tab_id)) {
      return;
    }

    LOG(INFO) << "DismissPermissionPrompt tab=" << it->second->tab_id
              << " prompt_id=" << prompt_id << " origin=" << it->second->origin;
    if (it->second->callback) {
      it->second->callback->Continue(CEF_PERMISSION_RESULT_DENY);
    }
    pending_permission_prompts_.erase(it);
  }

  void SyncPermissionDecisions(NSArray<NSDictionary*>* decisions) {
    persisted_permission_decisions_.clear();
    if (![decisions isKindOfClass:[NSArray class]]) {
      return;
    }

    for (id entry in decisions) {
      if (![entry isKindOfClass:[NSDictionary class]]) {
        continue;
      }
      NSString* origin = [entry[@"origin"] isKindOfClass:[NSString class]] ? entry[@"origin"] : nil;
      NSString* permission =
          [entry[@"permission"] isKindOfClass:[NSString class]] ? entry[@"permission"] : nil;
      NSString* decision =
          [entry[@"decision"] isKindOfClass:[NSString class]] ? entry[@"decision"] : nil;
      if (origin == nil || permission == nil || decision == nil) {
        continue;
      }
      persisted_permission_decisions_[NormalizeOrigin(ToStdString(origin))]
                                     [ToStdString(permission)] = ToStdString(decision);
    }
    LOG(INFO) << "Synced persisted permission decisions count="
              << persisted_permission_decisions_.size();
  }

  void BrowserCreated(const std::string& tab_id, CefRefPtr<CefBrowser> browser) {
    LOG(INFO) << "BrowserCreated tab=" << tab_id;
    auto* entry = GetOrCreateEntry(tab_id);
    entry->browser = browser;
    AttachExistingBrowserView(*entry);
  }

  void BrowserClosed(const std::string& tab_id) {
    LOG(INFO) << "BrowserClosed tab=" << tab_id;
    DismissPendingPermissionPromptsForTab(tab_id);
    auto it = tabs_.find(tab_id);
    if (it == tabs_.end()) {
      LOG(INFO) << "BrowserClosed missing tab=" << tab_id;
      return;
    }
    it->second->browser = nullptr;
    if (it->second->closing) {
      LOG(INFO) << "BrowserClosed erasing tab=" << tab_id;
      tabs_.erase(it);
    }
  }

  bool ShouldBlockRequestUrl(const std::string& url, bool is_main_frame) const {
    if (LooksLikeBlockedExtensionUrl(url)) {
      return true;
    }
    if (!adblock_enabled_) {
      return false;
    }
    for (const AdblockFilterRule& rule : adblock_rules_) {
      if (MatchesAdblockRule(url, rule)) {
        return true;
      }
    }
    return false;
  }

  void SetBrowserFocus(NSString* tab_id, bool focused) {
    auto it = tabs_.find(ToStdString(tab_id));
    if (it == tabs_.end() || !it->second->browser) {
      return;
    }
    it->second->focused = focused;
    LOG(INFO) << "SetBrowserFocus tab=" << it->second->tab_id << " focused=" << focused;
    it->second->browser->GetHost()->SetFocus(focused);
    [manager_ emitEngineFocusChangedForTab:it->second->tab_id focused:focused];
  }

  bool HandlePermissionPrompt(const std::string& tab_id,
                              uint64_t prompt_id,
                              const std::string& raw_origin,
                              uint32_t requested_permissions,
                              CefRefPtr<CefPermissionPromptCallback> callback) {
    const std::string normalized_origin = NormalizeOrigin(raw_origin);
    LOG(INFO) << "OnShowPermissionPrompt tab=" << tab_id << " origin=" << normalized_origin
              << " prompt_id=" << prompt_id
              << " requested_permissions=" << requested_permissions
              << " flags=" << DescribePermissionRequestTypes(requested_permissions);

    if (!callback || !IsPointerLockPermissionRequest(requested_permissions)) {
      return false;
    }

    if (!IsPointerLockOnlyPermissionRequest(requested_permissions)) {
      LOG(WARNING) << "Pointer lock prompt included additional permissions tab=" << tab_id
                   << " origin=" << normalized_origin << " prompt_id=" << prompt_id;
      callback->Continue(CEF_PERMISSION_RESULT_DENY);
      return true;
    }

    if (IsDevelopmentBuild() && IsLoopbackOrigin(normalized_origin)) {
      LOG(INFO) << "Auto-allowing loopback pointer lock tab=" << tab_id
                << " origin=" << normalized_origin;
      callback->Continue(CEF_PERMISSION_RESULT_ACCEPT);
      return true;
    }

    auto decision_it = persisted_permission_decisions_.find(normalized_origin);
    if (decision_it != persisted_permission_decisions_.end()) {
      auto permission_it = decision_it->second.find("pointerLock");
      if (permission_it != decision_it->second.end()) {
        const bool allow = permission_it->second == "allow";
        LOG(INFO) << "Applying persisted pointer lock decision tab=" << tab_id
                  << " origin=" << normalized_origin << " allow=" << allow;
        callback->Continue(allow ? CEF_PERMISSION_RESULT_ACCEPT
                                 : CEF_PERMISSION_RESULT_DENY);
        return true;
      }
    }

    auto prompt = std::make_unique<PendingPermissionPrompt>();
    prompt->tab_id = tab_id;
    prompt->origin = normalized_origin;
    prompt->permission = "pointerLock";
    prompt->callback = callback;
    pending_permission_prompts_[prompt_id] = std::move(prompt);
    LOG(INFO) << "Queued pointer lock permission prompt tab=" << tab_id
              << " origin=" << normalized_origin << " prompt_id=" << prompt_id;
    [manager_ emitPermissionPromptForTab:tab_id promptId:prompt_id
                                  origin:[NSString stringWithUTF8String:normalized_origin.c_str()]
                              permission:@"pointerLock"];
    return true;
  }

  void DismissPendingPermissionPrompt(uint64_t prompt_id,
                                      cef_permission_request_result_t result) {
    auto it = pending_permission_prompts_.find(prompt_id);
    if (it == pending_permission_prompts_.end()) {
      return;
    }
    LOG(INFO) << "Pending permission prompt dismissed tab=" << it->second->tab_id
              << " prompt_id=" << prompt_id << " result=" << result;
    pending_permission_prompts_.erase(it);
  }

 private:
  void DismissPendingPermissionPromptsForTab(const std::string& tab_id) {
    std::vector<uint64_t> prompt_ids;
    for (const auto& entry : pending_permission_prompts_) {
      if (entry.second->tab_id == tab_id) {
        prompt_ids.push_back(entry.first);
      }
    }
    for (uint64_t prompt_id : prompt_ids) {
      auto it = pending_permission_prompts_.find(prompt_id);
      if (it == pending_permission_prompts_.end()) {
        continue;
      }
      if (it->second->callback) {
        it->second->callback->Continue(CEF_PERMISSION_RESULT_DENY);
      }
      pending_permission_prompts_.erase(it);
    }
  }

  CefRefPtr<CefBrowser> GetBrowser(NSString* tab_id) {
    auto it = tabs_.find(ToStdString(tab_id));
    if (it == tabs_.end() || !it->second->browser) {
      return nullptr;
    }
    return it->second->browser;
  }

  TabEntry* GetOrCreateEntry(const std::string& tab_id) {
    auto it = tabs_.find(tab_id);
    if (it != tabs_.end()) {
      return it->second.get();
    }

    auto entry = std::make_unique<TabEntry>();
    entry->tab_id = tab_id;
    entry->handler = new TabClientHandler(manager_, tab_id);
    auto* raw_entry = entry.get();
    tabs_[tab_id] = std::move(entry);
    return raw_entry;
  }

  void CreateBrowserIfPossible(TabEntry& entry) {
    if (entry.container_view == nil || entry.browser) {
      return;
    }

    LOG(INFO) << "CreateBrowserIfPossible tab=" << entry.tab_id;
    CefWindowInfo window_info;
    NSRect bounds = entry.container_view.bounds;
    window_info.SetAsChild((CefWindowHandle)(__bridge void*)entry.container_view,
                           CefRect(0, 0, bounds.size.width, bounds.size.height));
    window_info.runtime_style = CEF_RUNTIME_STYLE_ALLOY;

    CefBrowserSettings browser_settings;
    const bool created = CefBrowserHost::CreateBrowser(
        window_info, entry.handler.get(),
        entry.pending_url.empty() ? "about:blank" : entry.pending_url,
        browser_settings, nullptr, nullptr);
    LOG(INFO) << "CreateBrowser returned=" << created << " tab=" << entry.tab_id;
  }

  void AttachExistingBrowserView(TabEntry& entry) {
    if (!entry.browser || entry.container_view == nil) {
      LOG(INFO) << "AttachExistingBrowserView skipped tab=" << entry.tab_id
                << " browser=" << static_cast<bool>(entry.browser)
                << " container=" << (entry.container_view != nil);
      return;
    }

    NSView* browser_view = (__bridge NSView*)entry.browser->GetHost()->GetWindowHandle();
    if (browser_view == nil) {
      LOG(INFO) << "AttachExistingBrowserView missing window handle tab=" << entry.tab_id;
      return;
    }

    LOG(INFO) << "AttachExistingBrowserView attaching tab=" << entry.tab_id;
    [browser_view removeFromSuperview];
    browser_view.frame = entry.container_view.bounds;
    [browser_view setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
    [entry.container_view addSubview:browser_view];
    if (entry.container_view.window != nil) {
      [entry.container_view.window makeFirstResponder:entry.container_view];
    }
    entry.browser->GetHost()->SetFocus(true);
    entry.focused = true;
    [manager_ emitEngineFocusChangedForTab:entry.tab_id focused:YES];
  }

  CefBrowserManager* manager_;
  CefRefPtr<FlutterCefApp> application_;
  std::unique_ptr<CefScopedLibraryLoader> library_loader_;
  std::map<std::string, std::unique_ptr<TabEntry>> tabs_;
  NSTimer* message_pump_timer_ = nil;
  bool initialized_ = false;
  bool message_pump_active_ = false;
  bool message_pump_reentrancy_detected_ = false;
  bool adblock_enabled_ = false;
  std::vector<AdblockFilterRule> adblock_rules_;
  std::map<uint64_t, std::unique_ptr<PendingPermissionPrompt>> pending_permission_prompts_;
  std::map<std::string, std::map<std::string, std::string>> persisted_permission_decisions_;
};

void FlutterCefApp::OnScheduleMessagePumpWork(int64_t delay_ms) {
  if (plugin_ == nullptr) {
    return;
  }

  dispatch_async(dispatch_get_main_queue(), ^{
    plugin_->ScheduleMessagePumpWork(delay_ms);
  });
}

void TabClientHandler::OnAddressChange(CefRefPtr<CefBrowser> browser,
                                       CefRefPtr<CefFrame> frame,
                                       const CefString& url) {
  if (!frame->IsMain()) {
    return;
  }
  [plugin_ emitPageMetadataForTab:tab_id_
                            title:nil
                              url:ToNSString(url)
                       faviconUrl:nil];
}

void TabClientHandler::OnTitleChange(CefRefPtr<CefBrowser> browser,
                                     const CefString& title) {
  [plugin_ emitPageMetadataForTab:tab_id_
                            title:ToNSString(title)
                              url:nil
                       faviconUrl:nil];
}

void TabClientHandler::OnFaviconURLChange(
    CefRefPtr<CefBrowser> browser,
    const std::vector<CefString>& icon_urls) {
  if (icon_urls.empty()) {
    return;
  }
  [plugin_ emitPageMetadataForTab:tab_id_
                            title:nil
                              url:nil
                       faviconUrl:ToNSString(icon_urls.front())];
}

bool TabClientHandler::OnConsoleMessage(CefRefPtr<CefBrowser> browser,
                                        cef_log_severity_t level,
                                        const CefString& message,
                                        const CefString& source,
                                        int line) {
  LOG(INFO) << "ConsoleMessage tab=" << tab_id_ << " level=" << level
            << " source=" << source.ToString() << ":" << line
            << " message=" << message.ToString();
  return false;
}

void TabClientHandler::OnLoadingStateChange(CefRefPtr<CefBrowser> browser,
                                            bool is_loading,
                                            bool can_go_back,
                                            bool can_go_forward) {
  [plugin_ emitLoadStateForTab:tab_id_ isLoading:is_loading];
}

void TabClientHandler::OnLoadError(CefRefPtr<CefBrowser> browser,
                                   CefRefPtr<CefFrame> frame,
                                   ErrorCode error_code,
                                   const CefString& error_text,
                                   const CefString& failed_url) {
  if (!frame->IsMain() || error_code == ERR_ABORTED) {
    return;
  }
  LOG(ERROR) << "Load error tab=" << tab_id_ << " code=" << error_code
             << " url=" << failed_url.ToString()
             << " message=" << error_text.ToString();
  [plugin_ emitLoadErrorForTab:tab_id_
                          code:error_code
                     errorText:ToNSString(error_text)
                     failedUrl:ToNSString(failed_url)];
}

bool TabClientHandler::OnShowPermissionPrompt(
    CefRefPtr<CefBrowser> browser,
    uint64_t prompt_id,
    const CefString& requesting_origin,
    uint32_t requested_permissions,
    CefRefPtr<CefPermissionPromptCallback> callback) {
  return [plugin_ handlePermissionPromptForTab:tab_id_
                                      promptId:prompt_id
                                         origin:ToNSString(requesting_origin)
                         requestedPermissions:requested_permissions
                                      callback:callback];
}

void TabClientHandler::OnDismissPermissionPrompt(
    CefRefPtr<CefBrowser> browser,
    uint64_t prompt_id,
    cef_permission_request_result_t result) {
  LOG(INFO) << "Permission prompt dismissed tab=" << tab_id_
            << " prompt_id=" << prompt_id << " result=" << result;
  [plugin_ dismissPendingPermissionPrompt:prompt_id result:result];
}

bool TabClientHandler::OnBeforeBrowse(CefRefPtr<CefBrowser> browser,
                                      CefRefPtr<CefFrame> frame,
                                      CefRefPtr<CefRequest> request,
                                      bool user_gesture,
                                      bool is_redirect) {
  const std::string target_url = request ? request->GetURL().ToString() : std::string();
  if (![plugin_ shouldBlockRequestUrl:target_url isMainFrame:frame && frame->IsMain()]) {
    return false;
  }

  if (frame && frame->IsMain()) {
    frame->LoadURL(LooksLikeBlockedExtensionUrl(target_url) ? BlockedExtensionPageUrl()
                                                            : BlockedByAdblockPageUrl());
  }
  return true;
}

bool TabClientHandler::OnBeforePopup(CefRefPtr<CefBrowser> browser,
                                     CefRefPtr<CefFrame> frame,
                                     int popup_id,
                                     const CefString& target_url,
                                     const CefString& target_frame_name,
                                     WindowOpenDisposition target_disposition,
                                     bool user_gesture,
                                     const CefPopupFeatures& popup_features,
                                     CefWindowInfo& window_info,
                                     CefRefPtr<CefClient>& client,
                                     CefBrowserSettings& settings,
                                     CefRefPtr<CefDictionaryValue>& extra_info,
                                     bool* no_javascript_access) {
  NSString* targetUrl = ToNSString(target_url);
  NSString* frameName = ToNSString(target_frame_name);
  [plugin_ emitPopupRequestForTab:tab_id_ targetUrl:targetUrl frameName:frameName];
  return true;
}

CefRefPtr<CefResourceRequestHandler> TabClientHandler::GetResourceRequestHandler(
    CefRefPtr<CefBrowser> browser,
    CefRefPtr<CefFrame> frame,
    CefRefPtr<CefRequest> request,
    bool is_navigation,
    bool is_download,
    const CefString& request_initiator,
    bool& disable_default_handling) {
  return this;
}

cef_return_value_t TabClientHandler::OnBeforeResourceLoad(CefRefPtr<CefBrowser> browser,
                                                          CefRefPtr<CefFrame> frame,
                                                          CefRefPtr<CefRequest> request,
                                                          CefRefPtr<CefCallback> callback) {
  if (frame && frame->IsMain()) {
    return RV_CONTINUE;
  }
  const std::string target_url = request ? request->GetURL().ToString() : std::string();
  if (![plugin_ shouldBlockRequestUrl:target_url isMainFrame:frame && frame->IsMain()]) {
    return RV_CONTINUE;
  }
  return RV_CANCEL;
}

void TabClientHandler::OnAfterCreated(CefRefPtr<CefBrowser> browser) {
  LOG(INFO) << "OnAfterCreated tab=" << tab_id_;
  [plugin_ browserCreated:browser forTab:tab_id_];
}

void TabClientHandler::OnBeforeClose(CefRefPtr<CefBrowser> browser) {
  [plugin_ browserClosedForTab:tab_id_];
}

@interface CefBrowserManager ()
@property(nonatomic, strong) NSMutableDictionary<NSString*, NSValue*>* viewRegistry;
@end

@implementation CefBrowserManager {
  std::unique_ptr<CefFlutterPluginImpl> _impl;
}

- (instancetype)init {
  self = [super init];
  if (self != nil) {
    _impl = std::make_unique<CefFlutterPluginImpl>(self);
    _viewRegistry = [[NSMutableDictionary alloc] init];
  }
  return self;
}

- (BOOL)initializeIfNeeded:(FlutterError* __autoreleasing*)error {
  return _impl->Initialize(error);
}

- (void)shutdown {
  _impl->Shutdown();
}

- (void)createTab:(NSString*)tabId {
  _impl->CreateTab(tabId);
}

- (void)closeTab:(NSString*)tabId {
  _impl->CloseTab(tabId);
}

- (void)attachTab:(NSString*)tabId toContainer:(NSView*)containerView {
  _impl->AttachTab(tabId, containerView);
}

- (void)detachTab:(NSString*)tabId fromContainer:(NSView*)containerView {
  _impl->DetachTab(tabId, containerView);
}

- (void)resizeTab:(NSString*)tabId {
  _impl->ResizeTab(tabId);
}

- (void)loadUrl:(NSString*)url forTab:(NSString*)tabId {
  _impl->LoadUrl(tabId, url);
}

- (void)updateSettings:(NSDictionary*)settings {
  _impl->UpdateSettings(settings);
}

- (void)goBack:(NSString*)tabId {
  _impl->GoBack(tabId);
}

- (void)goForward:(NSString*)tabId {
  _impl->GoForward(tabId);
}

- (void)reload:(NSString*)tabId {
  _impl->Reload(tabId);
}

- (void)stop:(NSString*)tabId {
  _impl->Stop(tabId);
}

- (void)openDevTools:(NSString*)tabId {
  _impl->OpenDevTools(tabId);
}

- (void)respondToPermissionPrompt:(uint64_t)promptId
                           forTab:(NSString*)tabId
                            allow:(BOOL)allow {
  _impl->RespondToPermissionPrompt(tabId, promptId, allow);
}

- (void)dismissPermissionPrompt:(uint64_t)promptId forTab:(NSString*)tabId {
  _impl->DismissPermissionPrompt(tabId, promptId);
}

- (void)syncPermissionDecisions:(NSArray<NSDictionary*>*)decisions {
  _impl->SyncPermissionDecisions(decisions);
}

- (void)emitPageMetadataForTab:(const std::string&)tabId
                         title:(NSString*)title
                           url:(NSString*)url
                    faviconUrl:(NSString*)faviconUrl {
  if (self.eventSink == nil) {
    return;
  }
  NSMutableDictionary* event = [@{
    @"tabId" : TabIdString(tabId),
    @"type" : @"pageMetadataChanged",
  } mutableCopy];
  if (title != nil) {
    event[@"title"] = title;
  }
  if (url != nil) {
    event[@"url"] = url;
  }
  if (faviconUrl != nil) {
    event[@"faviconUrl"] = faviconUrl;
  }
  self.eventSink(event);
}

- (void)emitLoadStateForTab:(const std::string&)tabId isLoading:(BOOL)isLoading {
  if (self.eventSink == nil) {
    return;
  }
  self.eventSink(@{
    @"tabId" : TabIdString(tabId),
    @"type" : @"loadStateChanged",
    @"isLoading" : @(isLoading),
    @"progress" : isLoading ? @0 : @1,
  });
}

- (void)emitLoadErrorForTab:(const std::string&)tabId
                       code:(int)code
                  errorText:(NSString*)errorText
                  failedUrl:(NSString*)failedUrl {
  if (self.eventSink == nil) {
    return;
  }
  NSMutableDictionary* event = [@{
    @"tabId" : TabIdString(tabId),
    @"type" : @"loadError",
    @"code" : @(code),
    @"errorText" : (errorText ?: @"Unknown CEF error"),
  } mutableCopy];
  if (failedUrl != nil) {
    event[@"failedUrl"] = failedUrl;
  }
  self.eventSink(event);
}

- (void)emitPopupRequestForTab:(const std::string&)tabId
                     targetUrl:(NSString*)targetUrl
                     frameName:(NSString*)frameName {
  if (self.eventSink == nil) {
    return;
  }
  NSMutableDictionary* event = [@{
    @"tabId" : TabIdString(tabId),
    @"type" : @"popupRequested",
    @"targetUrl" : (targetUrl ?: @""),
  } mutableCopy];
  if (frameName != nil && frameName.length > 0) {
    event[@"frameName"] = frameName;
  }
  self.eventSink(event);
}

- (void)emitPermissionPromptForTab:(const std::string&)tabId
                          promptId:(uint64_t)promptId
                            origin:(NSString*)origin
                        permission:(NSString*)permission {
  if (self.eventSink == nil) {
    return;
  }
  self.eventSink(@{
    @"tabId" : TabIdString(tabId),
    @"type" : @"permissionPromptRequested",
    @"promptId" : @(promptId),
    @"origin" : origin ?: @"",
    @"permission" : permission ?: @"",
  });
}

- (void)emitEngineFocusChangedForTab:(const std::string&)tabId focused:(BOOL)focused {
  if (self.eventSink == nil) {
    return;
  }
  self.eventSink(@{
    @"tabId" : TabIdString(tabId),
    @"type" : @"engineFocusChanged",
    @"focused" : @(focused),
  });
}

- (void)browserCreated:(CefRefPtr<CefBrowser>)browser forTab:(const std::string&)tabId {
  _impl->BrowserCreated(tabId, browser);
}

- (void)browserClosedForTab:(const std::string&)tabId {
  _impl->BrowserClosed(tabId);
}

- (void)setBrowserFocus:(BOOL)focused forTab:(NSString*)tabId {
  _impl->SetBrowserFocus(tabId, focused);
}

- (BOOL)handlePermissionPromptForTab:(const std::string&)tabId
                            promptId:(uint64_t)promptId
                               origin:(NSString*)origin
               requestedPermissions:(uint32_t)requestedPermissions
                            callback:(CefRefPtr<CefPermissionPromptCallback>)callback {
  return _impl->HandlePermissionPrompt(tabId, promptId, ToStdString(origin),
                                       requestedPermissions, callback);
}

- (void)dismissPendingPermissionPrompt:(uint64_t)promptId
                                result:(cef_permission_request_result_t)result {
  _impl->DismissPendingPermissionPrompt(promptId, result);
}

- (BOOL)shouldBlockRequestUrl:(const std::string&)url isMainFrame:(BOOL)isMainFrame {
  return _impl->ShouldBlockRequestUrl(url, isMainFrame);
}

@end

@interface CefFlutterPlugin () <FlutterStreamHandler, FlutterPlatformViewFactory>
@property(nonatomic, strong) CefBrowserManager* manager;
@end

@implementation CefFlutterPlugin

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar>*)registrar {
  CefFlutterPlugin* instance = [[CefFlutterPlugin alloc] init];
  instance.manager = [[CefBrowserManager alloc] init];

  FlutterMethodChannel* method_channel =
      [FlutterMethodChannel methodChannelWithName:@"fubuki_browser/cef/commands"
                                  binaryMessenger:registrar.messenger];
  [registrar addMethodCallDelegate:instance channel:method_channel];

  FlutterEventChannel* event_channel =
      [FlutterEventChannel eventChannelWithName:@"fubuki_browser/cef/events"
                                binaryMessenger:registrar.messenger];
  [event_channel setStreamHandler:instance];

  [registrar registerViewFactory:instance withId:@"fubuki_browser/cef_view"];
}

- (NSObject<FlutterMessageCodec>*)createArgsCodec {
  return FlutterStandardMessageCodec.sharedInstance;
}

- (NSView*)createWithViewIdentifier:(int64_t)viewId arguments:(id _Nullable)arguments {
  NSDictionary* params =
      [arguments isKindOfClass:[NSDictionary class]] ? arguments : @{};
  NSString* tabId =
      [params[@"tabId"] isKindOfClass:[NSString class]] ? params[@"tabId"] : @"";
  CefContainerView* containerView = [[CefContainerView alloc] initWithFrame:CGRectZero];
  containerView.manager = self.manager;
  containerView.tabId = tabId;
  containerView.wantsLayer = YES;
  containerView.layer.backgroundColor = NSColor.whiteColor.CGColor;
  [self.manager attachTab:tabId toContainer:containerView];
  return containerView;
}

- (FlutterError* _Nullable)onListenWithArguments:(id _Nullable)arguments
                                       eventSink:(FlutterEventSink)events {
  self.manager.eventSink = events;
  return nil;
}

- (FlutterError* _Nullable)onCancelWithArguments:(id _Nullable)arguments {
  self.manager.eventSink = nil;
  return nil;
}

- (void)handleMethodCall:(FlutterMethodCall*)call result:(FlutterResult)result {
  NSDictionary* arguments =
      [call.arguments isKindOfClass:[NSDictionary class]] ? call.arguments : @{};
  NSString* tabId =
      [arguments[@"tabId"] isKindOfClass:[NSString class]] ? arguments[@"tabId"] : nil;

  FlutterError* setupError = nil;
  if (![self.manager initializeIfNeeded:&setupError]) {
    result(setupError);
    return;
  }

  if ([call.method isEqualToString:@"createTab"]) {
    [self.manager createTab:tabId];
    result(nil);
  } else if ([call.method isEqualToString:@"closeTab"]) {
    [self.manager closeTab:tabId];
    result(nil);
  } else if ([call.method isEqualToString:@"loadUrl"]) {
    NSString* url =
        [arguments[@"url"] isKindOfClass:[NSString class]] ? arguments[@"url"] : nil;
    if (tabId == nil || url == nil) {
      result([FlutterError errorWithCode:@"bad_args"
                                 message:@"tabId and url are required."
                                 details:nil]);
      return;
    }
    [self.manager loadUrl:url forTab:tabId];
    result(nil);
  } else if ([call.method isEqualToString:@"updateSettings"]) {
    [self.manager updateSettings:arguments];
    result(nil);
  } else if ([call.method isEqualToString:@"goBack"]) {
    [self.manager goBack:tabId];
    result(nil);
  } else if ([call.method isEqualToString:@"goForward"]) {
    [self.manager goForward:tabId];
    result(nil);
  } else if ([call.method isEqualToString:@"reload"]) {
    [self.manager reload:tabId];
    result(nil);
  } else if ([call.method isEqualToString:@"stop"]) {
    [self.manager stop:tabId];
    result(nil);
  } else if ([call.method isEqualToString:@"openDevTools"]) {
    [self.manager openDevTools:tabId];
    result(nil);
  } else if ([call.method isEqualToString:@"respondToPermissionPrompt"]) {
    NSNumber* promptId = [arguments[@"promptId"] isKindOfClass:[NSNumber class]]
                             ? arguments[@"promptId"]
                             : nil;
    NSNumber* allow =
        [arguments[@"allow"] isKindOfClass:[NSNumber class]] ? arguments[@"allow"] : nil;
    if (tabId == nil || promptId == nil || allow == nil) {
      result([FlutterError errorWithCode:@"bad_args"
                                 message:@"tabId, promptId, and allow are required."
                                 details:nil]);
      return;
    }
    [self.manager respondToPermissionPrompt:promptId.unsignedLongLongValue
                                     forTab:tabId
                                      allow:allow.boolValue];
    result(nil);
  } else if ([call.method isEqualToString:@"dismissPermissionPrompt"]) {
    NSNumber* promptId = [arguments[@"promptId"] isKindOfClass:[NSNumber class]]
                             ? arguments[@"promptId"]
                             : nil;
    if (tabId == nil || promptId == nil) {
      result([FlutterError errorWithCode:@"bad_args"
                                 message:@"tabId and promptId are required."
                                 details:nil]);
      return;
    }
    [self.manager dismissPermissionPrompt:promptId.unsignedLongLongValue forTab:tabId];
    result(nil);
  } else if ([call.method isEqualToString:@"syncPermissionDecisions"]) {
    NSArray<NSDictionary*>* decisions =
        [arguments[@"decisions"] isKindOfClass:[NSArray class]] ? arguments[@"decisions"] : @[];
    [self.manager syncPermissionDecisions:decisions];
    result(nil);
  } else {
    result(FlutterMethodNotImplemented);
  }
}

@end
