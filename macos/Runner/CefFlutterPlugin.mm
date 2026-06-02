#import "CefFlutterPlugin.h"

#import <Cocoa/Cocoa.h>

#include <map>
#include <memory>
#include <string>

#include "include/base/cef_logging.h"
#include "include/cef_app.h"
#include "include/cef_browser.h"
#include "include/cef_client.h"
#include "include/cef_frame.h"
#include "include/cef_load_handler.h"

@class CefBrowserManager;

namespace {

std::string ToStdString(NSString* value) {
  if (value == nil) {
    return std::string();
  }
  const char* utf8 = value.fileSystemRepresentation;
  return utf8 == nullptr ? std::string() : std::string(utf8);
}

NSString* ToNSString(const CefString& value) {
  return [NSString stringWithUTF8String:value.ToString().c_str()] ?: @"";
}

NSString* TabIdString(const std::string& value) {
  return [NSString stringWithUTF8String:value.c_str()] ?: @"";
}

void AssignPath(cef_string_t* target, NSString* value) {
  CefString(target).FromString(ToStdString(value));
}

class TabClientHandler final : public CefClient,
                               public CefDisplayHandler,
                               public CefLifeSpanHandler,
                               public CefLoadHandler {
 public:
  TabClientHandler(CefBrowserManager* plugin, std::string tab_id)
      : plugin_(plugin), tab_id_(std::move(tab_id)) {}

  CefRefPtr<CefDisplayHandler> GetDisplayHandler() override { return this; }
  CefRefPtr<CefLifeSpanHandler> GetLifeSpanHandler() override { return this; }
  CefRefPtr<CefLoadHandler> GetLoadHandler() override { return this; }

  void OnAddressChange(CefRefPtr<CefBrowser> browser,
                       CefRefPtr<CefFrame> frame,
                       const CefString& url) override;
  void OnTitleChange(CefRefPtr<CefBrowser> browser,
                     const CefString& title) override;
  void OnLoadingStateChange(CefRefPtr<CefBrowser> browser,
                            bool is_loading,
                            bool can_go_back,
                            bool can_go_forward) override;
  void OnLoadError(CefRefPtr<CefBrowser> browser,
                   CefRefPtr<CefFrame> frame,
                   ErrorCode error_code,
                   const CefString& error_text,
                   const CefString& failed_url) override;
  void OnAfterCreated(CefRefPtr<CefBrowser> browser) override;
  void OnBeforeClose(CefRefPtr<CefBrowser> browser) override;

 private:
  CefBrowserManager* plugin_;
  const std::string tab_id_;

  IMPLEMENT_REFCOUNTING(TabClientHandler);
};

struct TabEntry {
  std::string tab_id;
  NSView* container_view = nil;
  CefRefPtr<CefBrowser> browser;
  CefRefPtr<TabClientHandler> handler;
  std::string pending_url = "about:blank";
};

}  // namespace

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
- (void)goBack:(NSString*)tabId;
- (void)goForward:(NSString*)tabId;
- (void)reload:(NSString*)tabId;
- (void)stop:(NSString*)tabId;
- (void)openDevTools:(NSString*)tabId;
- (void)emitPageMetadataForTab:(const std::string&)tabId
                         title:(NSString*)title
                           url:(NSString*)url;
- (void)emitLoadStateForTab:(const std::string&)tabId isLoading:(BOOL)isLoading;
- (void)emitLoadErrorForTab:(const std::string&)tabId
                       code:(int)code
                  errorText:(NSString*)errorText
                  failedUrl:(NSString*)failedUrl;
- (void)browserCreated:(CefRefPtr<CefBrowser>)browser forTab:(const std::string&)tabId;
- (void)browserClosedForTab:(const std::string&)tabId;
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

- (void)dealloc {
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

    CefSettings settings;
    settings.no_sandbox = true;
    settings.windowless_rendering_enabled = false;
    settings.log_severity = LOGSEVERITY_INFO;

    AssignPath(&settings.browser_subprocess_path, helper_root);
    AssignPath(&settings.framework_dir_path, framework_root);
    AssignPath(&settings.resources_dir_path,
               [framework_root stringByAppendingPathComponent:@"Resources"]);
    AssignPath(&settings.locales_dir_path,
               [[framework_root stringByAppendingPathComponent:@"Resources"]
                   stringByAppendingPathComponent:@"locales"]);
    AssignPath(&settings.cache_path,
               [NSTemporaryDirectory() stringByAppendingPathComponent:@"fubuki_cef_cache"]);
    AssignPath(&settings.root_cache_path,
               [NSTemporaryDirectory() stringByAppendingPathComponent:@"fubuki_cef_root_cache"]);

    CefMainArgs main_args;
    initialized_ = CefInitialize(main_args, settings, nullptr, nullptr);
    if (!initialized_) {
      if (error != nullptr) {
        *error = [FlutterError errorWithCode:@"cef_initialize_failed"
                                     message:@"CefInitialize returned false."
                                     details:nil];
      }
      return false;
    }

    timer_ = [NSTimer scheduledTimerWithTimeInterval:0.01
                                              repeats:YES
                                                block:^(__unused NSTimer* timer) {
                                                  CefDoMessageLoopWork();
                                                }];
    return true;
  }

  void Shutdown() {
    if (!initialized_) {
      return;
    }

    [timer_ invalidate];
    timer_ = nil;
    tabs_.clear();
    CefShutdown();
    initialized_ = false;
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
      return;
    }

    if (it->second->browser) {
      it->second->browser->GetHost()->CloseBrowser(true);
    }
    tabs_.erase(it);
  }

  void AttachTab(NSString* tab_id, NSView* container_view) {
    const std::string key = ToStdString(tab_id);
    auto* entry = GetOrCreateEntry(key);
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
      return;
    }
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
    entry->pending_url = ToStdString(url);
    if (entry->browser) {
      entry->browser->GetMainFrame()->LoadURL(entry->pending_url);
    }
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
    auto* entry = GetOrCreateEntry(tab_id);
    entry->browser = browser;
    AttachExistingBrowserView(*entry);
  }

  void BrowserClosed(const std::string& tab_id) {
    auto it = tabs_.find(tab_id);
    if (it == tabs_.end()) {
      return;
    }
    it->second->browser = nullptr;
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

    CefWindowInfo window_info;
    NSRect bounds = entry.container_view.bounds;
    window_info.SetAsChild((CefWindowHandle)(__bridge void*)entry.container_view,
                           CefRect(0, 0, bounds.size.width, bounds.size.height));
    window_info.runtime_style = CEF_RUNTIME_STYLE_ALLOY;

    CefBrowserSettings browser_settings;
    CefBrowserHost::CreateBrowser(window_info, entry.handler.get(),
                                  entry.pending_url.empty() ? "about:blank"
                                                            : entry.pending_url,
                                  browser_settings, nullptr, nullptr);
  }

  void AttachExistingBrowserView(TabEntry& entry) {
    if (!entry.browser || entry.container_view == nil) {
      return;
    }

    NSView* browser_view = (__bridge NSView*)entry.browser->GetHost()->GetWindowHandle();
    if (browser_view == nil) {
      return;
    }

    [browser_view removeFromSuperview];
    browser_view.frame = entry.container_view.bounds;
    [browser_view setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
    [entry.container_view addSubview:browser_view];
    entry.browser->GetHost()->SetFocus(true);
  }

  CefBrowserManager* manager_;
  std::map<std::string, std::unique_ptr<TabEntry>> tabs_;
  NSTimer* timer_ = nil;
  bool initialized_ = false;
};

void TabClientHandler::OnAddressChange(CefRefPtr<CefBrowser> browser,
                                       CefRefPtr<CefFrame> frame,
                                       const CefString& url) {
  if (!frame->IsMain()) {
    return;
  }
  [plugin_ emitPageMetadataForTab:tab_id_ title:nil url:ToNSString(url)];
}

void TabClientHandler::OnTitleChange(CefRefPtr<CefBrowser> browser,
                                     const CefString& title) {
  [plugin_ emitPageMetadataForTab:tab_id_ title:ToNSString(title) url:nil];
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
  [plugin_ emitLoadErrorForTab:tab_id_
                          code:error_code
                     errorText:ToNSString(error_text)
                     failedUrl:ToNSString(failed_url)];
}

void TabClientHandler::OnAfterCreated(CefRefPtr<CefBrowser> browser) {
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
                           url:(NSString*)url {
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

- (void)browserCreated:(CefRefPtr<CefBrowser>)browser forTab:(const std::string&)tabId {
  _impl->BrowserCreated(tabId, browser);
}

- (void)browserClosedForTab:(const std::string&)tabId {
  _impl->BrowserClosed(tabId);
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
