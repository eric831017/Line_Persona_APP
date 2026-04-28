# LinePersonaApp (iOS)

SwiftUI 應用程式骨架，對應 `docs` 設計文件中的 iOS 端。包含主 App、Share
Extension、單元測試三個 target。

## 需求

- macOS 14+
- Xcode 16+（Swift 6 / iOS 17 SDK）
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)：`brew install xcodegen`

## 第一次設定

```bash
cd ios
xcodegen generate          # 由 project.yml 產生 LinePersonaApp.xcodeproj
open LinePersonaApp.xcodeproj
```

在 Xcode 中：

1. 三個 target 都選一個 Apple Developer Team（Signing & Capabilities）
2. 主 App 與 Share Extension 都加上 App Group
   `group.ai.linepersona.shared`
3. 主 App 加上 **Sign in with Apple** capability
4. Run scheme 的環境變數加 `LP_API_BASE_URL`，指向 Workers 後端
   （沒設會 fallback 到 `https://api.linepersona.ai`）

## 目錄

```
ios/
├── project.yml                 # XcodeGen 設定
├── Sources/
│   ├── LinePersonaApp/
│   │   ├── App.swift           # @main entry
│   │   ├── Models/             # SwiftData @Model
│   │   ├── Services/           # API、Keychain、Crypto、Parser
│   │   ├── Stores/             # AppEnvironment、InboxBridge
│   │   └── Views/              # SwiftUI views
│   └── LinePersonaShareExt/
│       └── ShareViewController.swift
└── Tests/
    └── LinePersonaAppTests/    # XCTest，包含 Parser fixtures
```

## 測試

Cmd+U 跑全部測試，或：

```bash
xcodebuild test \
  -project LinePersonaApp.xcodeproj \
  -scheme LinePersonaApp \
  -destination 'platform=iOS Simulator,name=iPhone 15'
```

## 後續工作

骨架尚未實作的部分（依優先順序）：

- [ ] StoreKit 2 訂閱流程
- [ ] App Store Server API 收據驗證（後端）
- [ ] CryptoBox 與 SwiftData 整合（目前 persona 為明文）
- [ ] Background Tasks：蒸餾在背景完成後送通知
- [ ] Certificate pinning（`URLSessionDelegate`）
- [ ] LINE 匯出格式變動時的 OTA parser rules
- [ ] 後端 Cloudflare Workers (`/distill`、`/chat`、`/correct`)
