//
//  OrahLoginView.swift
//  Just Walk
//
//  Loads Orah's real hosted login page in a WKWebView. You sign in yourself
//  (including any school SSO). The app does not read your password; it only
//  watches the API requests the page makes afterward and captures the three
//  auth headers (code/session/key), then stores them in the Keychain.
//

import SwiftUI
import WebKit

struct OrahLoginView: View {
    /// Called once a session is captured and saved.
    var onCaptured: (OrahSession) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            OrahLoginWebView { session in
                try? OrahKeychain.save(session)
                onCaptured(session)
                dismiss()
            }
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle("Sign in to Orah")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

private struct OrahLoginWebView: UIViewRepresentable {
    var onCaptured: (OrahSession) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onCaptured: onCaptured) }

    func makeUIView(context: Context) -> WKWebView {
        let controller = WKUserContentController()
        controller.add(context.coordinator, name: "orahAuth")
        // Injected at document start: wrap fetch + XHR so we see the request
        // headers the app attaches. When one request carries all three auth
        // headers, hand them to native once.
        let js = """
        (function() {
          if (window.__orahHook) return; window.__orahHook = true;
          var sent = false;
          function maybeSend(h) {
            if (sent) return;
            var code = h['code'], session = h['session'], key = h['key'];
            if (code && session && key) {
              sent = true;
              window.webkit.messageHandlers.orahAuth.postMessage(
                { code: code, session: session, key: key });
            }
          }
          var of = window.fetch;
          window.fetch = function(input, init) {
            try {
              var h = {};
              var hs = (init && init.headers) ||
                       (input && input.headers) || {};
              if (hs && typeof hs.forEach === 'function') {
                hs.forEach(function(v, k){ h[k.toLowerCase()] = v; });
              } else {
                for (var k in hs) h[k.toLowerCase()] = hs[k];
              }
              maybeSend(h);
            } catch (e) {}
            return of.apply(this, arguments);
          };
          var os = XMLHttpRequest.prototype.setRequestHeader;
          XMLHttpRequest.prototype.setRequestHeader = function(k, v) {
            try {
              this.__h = this.__h || {};
              this.__h[String(k).toLowerCase()] = v;
              maybeSend(this.__h);
            } catch (e) {}
            return os.apply(this, arguments);
          };
        })();
        """
        controller.addUserScript(WKUserScript(
            source: js, injectionTime: .atDocumentStart, forMainFrameOnly: false))

        let config = WKWebViewConfiguration()
        config.userContentController = controller
        // Use a non-persistent store so a stale cookie can't skip a fresh login.
        config.websiteDataStore = .nonPersistent()

        let web = WKWebView(frame: .zero, configuration: config)
        web.load(URLRequest(url: URL(string: "https://app.orah.com/login")!))
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKScriptMessageHandler {
        let onCaptured: (OrahSession) -> Void
        init(onCaptured: @escaping (OrahSession) -> Void) { self.onCaptured = onCaptured }

        func userContentController(_ controller: WKUserContentController,
                                   didReceive message: WKScriptMessage) {
            guard message.name == "orahAuth",
                  let d = message.body as? [String: String],
                  let code = d["code"], let session = d["session"], let key = d["key"],
                  let parsed = OrahSession(code: code, session: session, key: key)
            else { return }
            DispatchQueue.main.async { self.onCaptured(parsed) }
        }
    }
}
