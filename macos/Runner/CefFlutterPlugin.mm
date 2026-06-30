#import "CefFlutterPlugin.h"

#import <Cocoa/Cocoa.h>
#import <objc/runtime.h>

#include <algorithm>
#include <cctype>
#include <climits>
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
#include "include/cef_download_handler.h"
#include "include/cef_frame.h"
#include "include/cef_load_handler.h"
#include "include/cef_permission_handler.h"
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

NSString* DefaultDownloadDirectoryPath() {
  NSArray<NSURL*>* download_urls =
      [NSFileManager.defaultManager URLsForDirectory:NSDownloadsDirectory
                                           inDomains:NSUserDomainMask];
  return download_urls.firstObject.path ?: NSTemporaryDirectory();
}

NSString* SanitizeDownloadFileName(NSString* suggested_name) {
  NSString* candidate =
      suggested_name.length > 0 ? suggested_name.lastPathComponent : @"download";
  candidate = [candidate stringByReplacingOccurrencesOfString:@"\\" withString:@"_"];

  NSMutableString* sanitized = [NSMutableString stringWithCapacity:candidate.length];
  NSCharacterSet* invalid_characters =
      [NSCharacterSet characterSetWithCharactersInString:@"/:\n\r\t"];
  for (NSUInteger index = 0; index < candidate.length; ++index) {
    unichar character = [candidate characterAtIndex:index];
    if ([invalid_characters characterIsMember:character] ||
        [[NSCharacterSet controlCharacterSet] characterIsMember:character]) {
      [sanitized appendString:@"_"];
    } else {
      [sanitized appendFormat:@"%C", character];
    }
  }

  NSString* collapsed =
      [[sanitized stringByTrimmingCharactersInSet:
                     [NSCharacterSet whitespaceAndNewlineCharacterSet]]
          stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"."]];
  if (collapsed.length == 0 || [collapsed isEqualToString:@".."]) {
    return @"download";
  }
  return collapsed;
}

NSString* UniqueDownloadPathForDirectory(NSString* directory_path, NSString* suggested_name) {
  NSString* resolved_directory =
      directory_path.length > 0 ? directory_path : DefaultDownloadDirectoryPath();
  NSString* resolved_name = SanitizeDownloadFileName(suggested_name);
  NSString* extension = resolved_name.pathExtension;
  NSString* base_name = [resolved_name stringByDeletingPathExtension];
  if (base_name.length == 0) {
    base_name = @"download";
  }

  NSString* candidate =
      [resolved_directory stringByAppendingPathComponent:resolved_name];
  NSFileManager* file_manager = NSFileManager.defaultManager;
  for (NSInteger suffix = 1; [file_manager fileExistsAtPath:candidate]; ++suffix) {
    NSString* numbered_name = extension.length > 0
        ? [NSString stringWithFormat:@"%@ (%ld).%@", base_name, (long)suffix, extension]
        : [NSString stringWithFormat:@"%@ (%ld)", base_name, (long)suffix];
    candidate = [resolved_directory stringByAppendingPathComponent:numbered_name];
  }
  return candidate;
}

class TabClientHandler final : public CefClient,
                               public CefDisplayHandler,
                               public CefDownloadHandler,
                               public CefLifeSpanHandler,
                               public CefLoadHandler,
                               public CefPermissionHandler,
                               public CefRequestHandler,
                               public CefResourceRequestHandler {
 public:
  TabClientHandler(CefBrowserManager* plugin, std::string tab_id)
      : plugin_(plugin), tab_id_(std::move(tab_id)), web_request_language_("system") {}

  CefRefPtr<CefDisplayHandler> GetDisplayHandler() override { return this; }
  CefRefPtr<CefDownloadHandler> GetDownloadHandler() override { return this; }
  CefRefPtr<CefLifeSpanHandler> GetLifeSpanHandler() override { return this; }
  CefRefPtr<CefLoadHandler> GetLoadHandler() override { return this; }
  CefRefPtr<CefPermissionHandler> GetPermissionHandler() override { return this; }
  CefRefPtr<CefRequestHandler> GetRequestHandler() override { return this; }

  void SetWebRequestLanguage(const std::string& language) {
    web_request_language_ = language;
  }

  void OnAddressChange(CefRefPtr<CefBrowser> browser,
                       CefRefPtr<CefFrame> frame,
                       const CefString& url) override;
  void OnTitleChange(CefRefPtr<CefBrowser> browser,
                     const CefString& title) override;
  void OnFaviconURLChange(CefRefPtr<CefBrowser> browser,
                          const std::vector<CefString>& icon_urls) override;
  void OnLoadingStateChange(CefRefPtr<CefBrowser> browser,
                            bool is_loading,
                            bool can_go_back,
                            bool can_go_forward) override;
  bool OnBeforeDownload(CefRefPtr<CefBrowser> browser,
                        CefRefPtr<CefDownloadItem> download_item,
                        const CefString& suggested_name,
                        CefRefPtr<CefBeforeDownloadCallback> callback) override;
  void OnDownloadUpdated(CefRefPtr<CefBrowser> browser,
                         CefRefPtr<CefDownloadItem> download_item,
                         CefRefPtr<CefDownloadItemCallback> callback) override;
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
  std::string web_request_language_;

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
- (void)setFocus:(BOOL)focused forTab:(NSString*)tabId;
- (BOOL)focusBrowserViewForTab:(NSString*)tabId;
- (void)updateSettings:(NSDictionary*)settings;
- (NSString*)downloadPathForSuggestedName:(NSString*)suggestedName;
- (NSString* _Nullable)validatedDownloadPathForSuggestedName:(NSString*)suggestedName
                                                    errorText:(NSString* _Nullable __autoreleasing*)errorText;
- (NSString* _Nullable)pickDownloadDirectory;
- (BOOL)revealDownloadInFolder:(NSString*)path;
- (void)goBack:(NSString*)tabId;
- (void)goForward:(NSString*)tabId;
- (void)reload:(NSString*)tabId;
- (void)stop:(NSString*)tabId;
- (void)openDevTools:(NSString*)tabId;
- (void)emitPageMetadataForTab:(const std::string&)tabId
                         title:(NSString*)title
                           url:(NSString*)url
                    faviconUrl:(NSString*)faviconUrl;
- (void)emitLoadStateForTab:(const std::string&)tabId isLoading:(BOOL)isLoading;
- (void)emitNavigationStateForTab:(const std::string&)tabId
                        isLoading:(BOOL)isLoading
                         canGoBack:(BOOL)canGoBack
                       canGoForward:(BOOL)canGoForward;
- (void)emitLoadErrorForTab:(const std::string&)tabId
                       code:(int)code
                  errorText:(NSString*)errorText
                  failedUrl:(NSString*)failedUrl;
- (void)emitPopupRequestForTab:(const std::string&)tabId
                     targetUrl:(NSString*)targetUrl
                     frameName:(NSString*)frameName;
- (void)emitDownloadStateForTab:(const std::string&)tabId
                     downloadId:(NSNumber*)downloadId
                       fileName:(NSString*)fileName
                         status:(NSString*)status
                       fullPath:(NSString*)fullPath
                       progress:(NSNumber*)progress
                  receivedBytes:(NSNumber*)receivedBytes
                     totalBytes:(NSNumber*)totalBytes
                        message:(NSString*)message;
- (void)browserCreated:(CefRefPtr<CefBrowser>)browser forTab:(const std::string&)tabId;
- (void)browserClosedForTab:(const std::string&)tabId;
- (BOOL)shouldBlockRequestUrl:(const std::string&)url isMainFrame:(BOOL)isMainFrame;
@end

@interface CefContainerView : NSView
@property(nonatomic, weak) CefBrowserManager* manager;
@property(nonatomic, copy) NSString* tabId;
@end

@implementation CefContainerView

- (void)layout {
  [super layout];
  [self.manager resizeTab:self.tabId];
}

- (BOOL)acceptsFirstResponder {
  return NO;
}

- (BOOL)becomeFirstResponder {
  return [self.manager focusBrowserViewForTab:self.tabId];
}

- (BOOL)resignFirstResponder {
  [self.manager setFocus:NO forTab:self.tabId];
  return [super resignFirstResponder];
}

- (void)mouseDown:(NSEvent*)event {
  if (![self.manager focusBrowserViewForTab:self.tabId]) {
    [super mouseDown:event];
  }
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
    settings.no_sandbox = false;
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
                             : ToStdString(url);
    if (entry->browser) {
      entry->browser->GetMainFrame()->LoadURL(entry->pending_url);
    }
  }

  void SetFocus(NSString* tab_id, bool focused) {
    auto browser = GetBrowser(tab_id);
    if (!browser) {
      return;
    }
    LOG(INFO) << "SetFocus tab=" << ToStdString(tab_id) << " focused=" << focused;
    browser->GetHost()->SetFocus(focused);
  }

  bool FocusBrowserView(NSString* tab_id) {
    auto it = tabs_.find(ToStdString(tab_id));
    if (it == tabs_.end() || !it->second->browser) {
      return false;
    }

    NSView* browser_view =
        (__bridge NSView*)it->second->browser->GetHost()->GetWindowHandle();
    if (browser_view == nil) {
      return false;
    }

    NSWindow* window = browser_view.window ?: it->second->container_view.window;
    if (window != nil) {
      [window makeFirstResponder:browser_view];
    }
    it->second->browser->GetHost()->SetFocus(true);
    return YES;
  }

  void UpdateSettings(NSDictionary* settings) {
    if (![settings isKindOfClass:[NSDictionary class]]) {
      return;
    }

    id enabled_value = settings[@"adblockEnabled"];
    adblock_enabled_ = [enabled_value respondsToSelector:@selector(boolValue)] &&
                       [enabled_value boolValue];
    adblock_rules_ = ParseAdblockFilters(settings[@"adblockFilters"]);

    id download_directory_value = settings[@"downloadDirectoryPath"];
    if ([download_directory_value isKindOfClass:[NSString class]]) {
      NSString* download_directory = [((NSString*)download_directory_value)
          stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
      download_directory_path_ =
          download_directory.length > 0 ? ToStdString(download_directory) : std::string();
    } else if (download_directory_value == nil || download_directory_value == NSNull.null) {
      download_directory_path_.clear();
    }

    id web_request_language_value = settings[@"webRequestLanguage"];
    if ([web_request_language_value isKindOfClass:[NSString class]]) {
      web_request_language_ = ToStdString(web_request_language_value);
      for (auto& entry : tabs_) {
        if (entry.second->handler) {
          entry.second->handler->SetWebRequestLanguage(web_request_language_);
        }
      }
    }
  }

  NSString* DownloadPathForSuggestedName(NSString* suggested_name) const {
    NSString* directory_path =
        download_directory_path_.empty() ? DefaultDownloadDirectoryPath()
                                         : ToNSString(download_directory_path_);
    return UniqueDownloadPathForDirectory(directory_path, suggested_name);
  }

  NSString* ValidatedDownloadPathForSuggestedName(
      NSString* suggested_name,
      NSString* __autoreleasing* error_text) const {
    NSString* directory_path =
        download_directory_path_.empty() ? DefaultDownloadDirectoryPath()
                                         : ToNSString(download_directory_path_);
    BOOL is_directory = NO;
    if (![NSFileManager.defaultManager fileExistsAtPath:directory_path
                                            isDirectory:&is_directory] ||
        !is_directory) {
      if (error_text != nullptr) {
        *error_text = @"Download folder does not exist.";
      }
      return nil;
    }
    if (![NSFileManager.defaultManager isWritableFileAtPath:directory_path]) {
      if (error_text != nullptr) {
        *error_text = @"Download folder is not writable.";
      }
      return nil;
    }
    return UniqueDownloadPathForDirectory(directory_path, suggested_name);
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

  void BrowserCreated(const std::string& tab_id, CefRefPtr<CefBrowser> browser) {
    LOG(INFO) << "BrowserCreated tab=" << tab_id;
    auto* entry = GetOrCreateEntry(tab_id);
    entry->browser = browser;
    AttachExistingBrowserView(*entry);
  }

  void BrowserClosed(const std::string& tab_id) {
    LOG(INFO) << "BrowserClosed tab=" << tab_id;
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

 private:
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
    FocusBrowserView(ToNSString(entry.tab_id));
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
  std::string download_directory_path_;
  std::string web_request_language_ = "system";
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

void TabClientHandler::OnLoadingStateChange(CefRefPtr<CefBrowser> browser,
                                            bool is_loading,
                                            bool can_go_back,
                                            bool can_go_forward) {
  [plugin_ emitLoadStateForTab:tab_id_ isLoading:is_loading];
  [plugin_ emitNavigationStateForTab:tab_id_
                           isLoading:is_loading
                            canGoBack:can_go_back
                          canGoForward:can_go_forward];
}

bool TabClientHandler::OnBeforeDownload(
    CefRefPtr<CefBrowser> browser,
    CefRefPtr<CefDownloadItem> download_item,
    const CefString& suggested_name,
    CefRefPtr<CefBeforeDownloadCallback> callback) {
  NSNumber* download_id =
      download_item ? @(download_item->GetId()) : @(-1);
  NSString* file_name = ToNSString(suggested_name);
  NSString* error_text = nil;
  NSString* full_path =
      [plugin_ validatedDownloadPathForSuggestedName:file_name errorText:&error_text];
  if (full_path == nil || full_path.length == 0) {
    [plugin_ emitDownloadStateForTab:tab_id_
                          downloadId:download_id
                            fileName:SanitizeDownloadFileName(file_name)
                              status:@"failed"
                            fullPath:nil
                            progress:nil
                       receivedBytes:@0
                          totalBytes:download_item ? @(download_item->GetTotalBytes()) : nil
                             message:error_text];
    return true;
  }
  [plugin_ emitDownloadStateForTab:tab_id_
                          downloadId:download_id
                          fileName:full_path.lastPathComponent
                            status:@"inProgress"
                          fullPath:full_path
                          progress:@0
                     receivedBytes:@0
                        totalBytes:download_item ? @(download_item->GetTotalBytes()) : nil
                           message:nil];
  if (callback) {
    callback->Continue(ToStdString(full_path), false);
    return true;
  }
  [plugin_ emitDownloadStateForTab:tab_id_
                        downloadId:download_id
                          fileName:SanitizeDownloadFileName(file_name)
                            status:@"failed"
                          fullPath:full_path
                          progress:nil
                     receivedBytes:@0
                        totalBytes:download_item ? @(download_item->GetTotalBytes()) : nil
                           message:@"Download callback was unavailable."];
  return false;
}

void TabClientHandler::OnDownloadUpdated(CefRefPtr<CefBrowser> browser,
                                         CefRefPtr<CefDownloadItem> download_item,
                                         CefRefPtr<CefDownloadItemCallback> callback) {
  if (!download_item) {
    return;
  }

  NSString* full_path = ToNSString(download_item->GetFullPath());
  NSString* file_name = full_path.lastPathComponent;
  if (file_name.length == 0) {
    file_name = ToNSString(download_item->GetSuggestedFileName());
  }

  NSString* status = @"inProgress";
  if (download_item->IsComplete()) {
    status = @"completed";
  } else if (download_item->IsCanceled()) {
    status = @"canceled";
  } else if (download_item->IsValid() && !download_item->IsInProgress()) {
    status = @"failed";
  }

  NSNumber* progress = nil;
  const int percent_complete = download_item->GetPercentComplete();
  if (percent_complete >= 0) {
    progress = @(percent_complete / 100.0);
  }

  [plugin_ emitDownloadStateForTab:tab_id_
                        downloadId:@(download_item->GetId())
                          fileName:file_name
                            status:status
                          fullPath:full_path
                          progress:progress
                     receivedBytes:@(download_item->GetReceivedBytes())
                        totalBytes:@(download_item->GetTotalBytes())
                           message:nil];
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
  const uint32_t allowed_permissions =
      CEF_PERMISSION_TYPE_POINTER_LOCK | CEF_PERMISSION_TYPE_KEYBOARD_LOCK;
  const bool allows_only_supported_permissions =
      requested_permissions != CEF_PERMISSION_TYPE_NONE &&
      (requested_permissions & ~allowed_permissions) == 0;
  const cef_permission_request_result_t result =
      allows_only_supported_permissions ? CEF_PERMISSION_RESULT_ACCEPT
                                        : CEF_PERMISSION_RESULT_DENY;
  LOG(INFO) << "Permission prompt tab=" << tab_id_ << " prompt_id=" << prompt_id
            << " origin=" << requesting_origin.ToString()
            << " requested_permissions=" << requested_permissions
            << " result=" << result;
  callback->Continue(result);
  return true;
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
    if (web_request_language_ != "system" && request) {
      CefRequest::HeaderMap headers;
      request->GetHeaderMap(headers);
      
      std::string accept_language;
      if (web_request_language_ == "japanese") {
        accept_language = "ja,en-US;q=0.9,en;q=0.8";
      } else if (web_request_language_ == "english") {
        accept_language = "en-US,en;q=0.9";
      } else if (web_request_language_ == "chineseSimplified") {
        accept_language = "zh-CN,zh;q=0.9,en;q=0.8";
      } else if (web_request_language_ == "chineseTraditional") {
        accept_language = "zh-TW,zh;q=0.9,en;q=0.8";
      } else if (web_request_language_ == "korean") {
        accept_language = "ko-KR,ko;q=0.9,en-US;q=0.8,en;q=0.7";
      } else if (web_request_language_ == "french") {
        accept_language = "fr-FR,fr;q=0.9,en-US;q=0.8,en;q=0.7";
      } else if (web_request_language_ == "german") {
        accept_language = "de-DE,de;q=0.9,en-US;q=0.8,en;q=0.7";
      } else if (web_request_language_ == "spanish") {
        accept_language = "es-ES,es;q=0.9,en-US;q=0.8,en;q=0.7";
      }
      
      if (!accept_language.empty()) {
        headers.insert(std::make_pair(CefString("Accept-Language"), CefString(accept_language)));
        request->SetHeaderMap(headers);
      }
    }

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

- (void)setFocus:(BOOL)focused forTab:(NSString*)tabId {
  _impl->SetFocus(tabId, focused);
}

- (BOOL)focusBrowserViewForTab:(NSString*)tabId {
  return _impl->FocusBrowserView(tabId);
}

- (void)updateSettings:(NSDictionary*)settings {
  _impl->UpdateSettings(settings);
}

- (NSString*)downloadPathForSuggestedName:(NSString*)suggestedName {
  return _impl->DownloadPathForSuggestedName(suggestedName);
}

- (NSString* _Nullable)validatedDownloadPathForSuggestedName:(NSString*)suggestedName
                                                    errorText:(NSString* _Nullable __autoreleasing*)errorText {
  return _impl->ValidatedDownloadPathForSuggestedName(suggestedName, errorText);
}

- (NSString* _Nullable)pickDownloadDirectory {
  NSOpenPanel* panel = [NSOpenPanel openPanel];
  panel.canChooseFiles = NO;
  panel.canChooseDirectories = YES;
  panel.allowsMultipleSelection = NO;
  panel.canCreateDirectories = YES;
  panel.prompt = @"Choose";
  panel.directoryURL = [NSURL fileURLWithPath:DefaultDownloadDirectoryPath()];
  return [panel runModal] == NSModalResponseOK ? panel.URL.path : nil;
}

- (BOOL)revealDownloadInFolder:(NSString*)path {
  if (path.length == 0) {
    return NO;
  }

  BOOL is_directory = NO;
  if ([NSFileManager.defaultManager fileExistsAtPath:path isDirectory:&is_directory]) {
    NSURL* url = [NSURL fileURLWithPath:path];
    if (is_directory) {
      return [NSWorkspace.sharedWorkspace openURL:url];
    }
    [NSWorkspace.sharedWorkspace activateFileViewerSelectingURLs:@[ url ]];
    return YES;
  }

  NSString* parent_path = path.stringByDeletingLastPathComponent;
  if (parent_path.length == 0 ||
      ![NSFileManager.defaultManager fileExistsAtPath:parent_path isDirectory:&is_directory] ||
      !is_directory) {
    return NO;
  }

  return [NSWorkspace.sharedWorkspace openURL:[NSURL fileURLWithPath:parent_path]];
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

- (void)emitNavigationStateForTab:(const std::string&)tabId
                        isLoading:(BOOL)isLoading
                         canGoBack:(BOOL)canGoBack
                       canGoForward:(BOOL)canGoForward {
  if (self.eventSink == nil) {
    return;
  }
  self.eventSink(@{
    @"tabId" : TabIdString(tabId),
    @"type" : @"navigationStateChanged",
    @"isLoading" : @(isLoading),
    @"canGoBack" : @(canGoBack),
    @"canGoForward" : @(canGoForward),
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

- (void)emitDownloadStateForTab:(const std::string&)tabId
                     downloadId:(NSNumber*)downloadId
                       fileName:(NSString*)fileName
                         status:(NSString*)status
                       fullPath:(NSString*)fullPath
                       progress:(NSNumber*)progress
                  receivedBytes:(NSNumber*)receivedBytes
                     totalBytes:(NSNumber*)totalBytes
                        message:(NSString*)message {
  if (self.eventSink == nil) {
    return;
  }
  NSMutableDictionary* event = [@{
    @"tabId" : TabIdString(tabId),
    @"type" : @"downloadStateChanged",
    @"downloadId" : (downloadId ?: @(-1)),
    @"status" : (status ?: @"inProgress"),
    @"fileName" : (fileName ?: @""),
  } mutableCopy];
  if (fullPath != nil && fullPath.length > 0) {
    event[@"fullPath"] = fullPath;
  }
  if (progress != nil) {
    event[@"progress"] = progress;
  }
  if (receivedBytes != nil) {
    event[@"receivedBytes"] = receivedBytes;
  }
  if (totalBytes != nil) {
    event[@"totalBytes"] = totalBytes;
  }
  if (message != nil && message.length > 0) {
    event[@"message"] = message;
  }
  self.eventSink(event);
}

- (void)browserCreated:(CefRefPtr<CefBrowser>)browser forTab:(const std::string&)tabId {
  _impl->BrowserCreated(tabId, browser);
}

- (void)browserClosedForTab:(const std::string&)tabId {
  _impl->BrowserClosed(tabId);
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
  } else if ([call.method isEqualToString:@"pickDownloadDirectory"]) {
    result([self.manager pickDownloadDirectory]);
  } else if ([call.method isEqualToString:@"revealDownloadInFolder"]) {
    NSString* path =
        [arguments[@"path"] isKindOfClass:[NSString class]] ? arguments[@"path"] : nil;
    if (path == nil || path.length == 0) {
      result([FlutterError errorWithCode:@"bad_args"
                                 message:@"path is required."
                                 details:nil]);
      return;
    }
    if (![self.manager revealDownloadInFolder:path]) {
      result([FlutterError errorWithCode:@"reveal_failed"
                                 message:@"Failed to reveal the download in Finder."
                                 details:path]);
      return;
    }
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
  } else {
    result(FlutterMethodNotImplemented);
  }
}

@end
