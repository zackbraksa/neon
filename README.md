<p align="center">
  <img src="docs/neon-icon.png" alt="Neon app icon" width="120">
</p>

# Neon

Neon is a native AI chat app for iPhone, iPad, and Mac. Use OpenRouter with a self-hosted Neon backend, or connect to Ollama on your Mac.

**[Download Neon for Mac](https://github.com/zackbraksa/neon/releases/download/v1.0.0/Neon-1.0.0-macOS.zip)** · [Website](https://braksa.xyz/apps/neon/)

Unzip the download and move **Neon.app** to Applications. Requires macOS 14 or later. The download supports Apple silicon and Intel Macs.

![Neon on macOS showing the conversation sidebar, model picker, and chat composer](docs/neon-macos.png)

- Branch a conversation by editing an earlier prompt while keeping the original.
- Queue follow-up messages while a reply is running.
- Automatically title new chats from the first text prompt with Apple Intelligence. Older devices and servers without conditional title updates keep the prompt-based title.
- Sync OpenRouter chats across devices and let replies finish in the background.

## Build from source

You’ll need Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen). Neon runs on iOS 17 or later and macOS 14 or later.

```sh
brew install xcodegen
git clone https://github.com/zackbraksa/neon.git
cd neon
./script/build_and_run.sh
```

For iPhone or iPad development, run `xcodegen generate` and open `OpenChat.xcodeproj`. Select the **OpenChat** scheme and an iOS Simulator. For a physical device, use your own signing team and bundle identifier.

## Connect a model

**Ollama on Mac.** Start [Ollama](https://ollama.com/) with a model installed, then choose **Use Ollama on this Mac**. Chats stay on that Mac. Choose a local model for on-device processing.

**OpenRouter.** Set `OPENROUTER_API_KEY` on your [Neon backend](backend/README.md). In the app, enter your server’s HTTPS URL and its Neon server access token (`API_TOKEN`). The app exchanges that token for a device session saved in Keychain. To switch servers later, open **Settings → Neon server**. Neon keeps chats, drafts, and queued messages separate for each server and workspace.

For a backend running on the same device, Neon also accepts loopback HTTP URLs such as `http://localhost:8080`, the default in source builds. Builders can set `NEON_BACKEND_URL` in [project.yml](project.yml) or through the Mac runner to change the initial default.

The backend uses the server-configured OpenRouter key to generate replies. It stores synced chat text and images unencrypted in SQLite and sends relevant content to OpenRouter and the model provider.

## License

[MIT](LICENSE)
