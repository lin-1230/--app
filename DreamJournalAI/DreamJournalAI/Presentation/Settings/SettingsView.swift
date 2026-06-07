import SwiftUI

struct SettingsView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var keyText: String = ""

    var body: some View {
        ZStack {
            GradientBackground()

            Form {
                // MARK: - AI Provider
                Section {
                    Picker("AI 提供商", selection: Binding(
                        get: { env.selectedSettingsProvider },
                        set: { newProvider in
                            env.selectedSettingsProvider = newProvider
                            env.refreshSettingsKeyForCurrentProvider()
                            keyText = env.savedSettingsKey
                        }
                    )) {
                        ForEach(AIProvider.allCases, id: \.rawValue) { provider in
                            HStack {
                                Image(systemName: provider.icon)
                                    .foregroundColor(AppTheme.accentLight)
                                Text(provider.displayName)
                            }
                            .tag(provider)
                        }
                    }
                    .pickerStyle(.menu)
                } header: {
                    Text("AI 提供商")
                } footer: {
                    Text("选择偏好的 AI 服务来分析你的梦境")
                }

                // MARK: - API Keys
                Section {
                    HStack(spacing: 10) {
                        SecureField("sk-...", text: $keyText)
                            .foregroundColor(AppTheme.textPrimary)

                        if env.settingsHasSavedKey {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 8, height: 8)
                                Text("已保存")
                                    .font(.caption2)
                                    .foregroundColor(.green)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(Color.green.opacity(0.12))
                            )
                        }
                    }

                    Button {
                        print("🟢 [UI] Save button tapped. keyText=\(keyText.prefix(10))... len=\(keyText.count)")
                        env.saveSettingsKey(keyText)
                    } label: {
                        Text("保存 API Key")
                            .font(.body)
                            .fontWeight(.medium)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(AppTheme.accentGradient)
                            )
                    }

                    if env.settingsHasSavedKey {
                        Button(role: .destructive) {
                            env.deleteSettingsKey()
                            keyText = ""
                        } label: {
                            HStack {
                                Image(systemName: "trash")
                                Text("删除已保存的 Key")
                            }
                            .font(.caption)
                            .foregroundColor(.red)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                        }
                    }
                } header: {
                    Text("API Key")
                } footer: {
                    Text("API Key 安全存储在系统 Keychain 中，不会离开你的设备。")
                }

                // MARK: - Speech Recognition

                Section {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("识别模式")
                                .foregroundColor(AppTheme.textPrimary)
                            Text(env.useOnDeviceRecognition ? "端侧识别（更隐私）" : "云端识别（更准确）")
                                .font(.caption)
                                .foregroundColor(AppTheme.textTertiary)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { !env.useOnDeviceRecognition },
                            set: { env.useOnDeviceRecognition = !$0 }
                        ))
                        .labelsHidden()
                        .tint(AppTheme.accentColor)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("语音识别")
                } footer: {
                    Text(env.useOnDeviceRecognition
                         ? "端侧识别在设备本地处理，无需联网，更保护隐私。但准确率可能略低。"
                         : "云端识别使用 Apple 服务器处理，准确率更高，但需要网络连接，语音数据会发送至 Apple。")
                }

                // MARK: - Network Status
                Section {
                    HStack {
                        Circle()
                            .fill(env.networkMonitor.isConnected ? Color.green : Color.red)
                            .frame(width: 8, height: 8)
                        Text(env.networkMonitor.isConnected ? "已连接" : "离线")
                            .foregroundColor(AppTheme.textSecondary)
                        Spacer()
                        Text(env.networkMonitor.isConnected
                             ? env.networkMonitor.connectionType.rawValue
                             : "无连接")
                            .foregroundColor(AppTheme.textTertiary)
                            .font(.caption)
                    }
                } header: {
                    Text("网络状态")
                }

                // MARK: - Data Management
                Section {
                    Button {
                        let cache = LocalCacheManager()
                        cache.clearCache()
                    } label: {
                        HStack {
                            Image(systemName: "trash.circle")
                                .foregroundColor(.orange)
                            Text("清理图片缓存")
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                } header: {
                    Text("数据管理")
                }

                // MARK: - Debug
                Section {
                    HStack {
                        Text("提供商")
                            .foregroundColor(AppTheme.textSecondary)
                        Spacer()
                        Text(env.selectedSettingsProvider.displayName)
                            .foregroundColor(AppTheme.textTertiary)
                    }
                    HStack {
                        Text("Keychain 中的 Key")
                            .foregroundColor(AppTheme.textSecondary)
                        Spacer()
                        HStack(spacing: 6) {
                            Circle()
                                .fill(env.settingsHasSavedKey ? Color.green : Color.red)
                                .frame(width: 8, height: 8)
                            Text(env.settingsHasSavedKey ? "YES (\(env.savedSettingsKey.prefix(8))...)" : "NO")
                                .foregroundColor(env.settingsHasSavedKey ? .green : .red)
                                .font(.caption)
                        }
                    }
                    Button {
                        // Force re-check keychain
                        env.refreshSettingsKeyForCurrentProvider()
                        print("🔧 [Debug] Refresh: hasKey=\(env.settingsHasSavedKey), key=\(env.savedSettingsKey.prefix(8))...")
                    } label: {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundColor(AppTheme.accentLight)
                            Text("刷新 Keychain 状态")
                                .foregroundColor(AppTheme.accentLight)
                        }
                    }
                } header: {
                    Text("🔧 调试")
                } footer: {
                    Text("Shows real Keychain state. If 'YES' here but AI still fails, the bug is in the AI service layer.")
                }

                // MARK: - About
                Section {
                    HStack {
                        Text("版本")
                            .foregroundColor(AppTheme.textSecondary)
                        Spacer()
                        Text("1.0 (1)")
                            .foregroundColor(AppTheme.textTertiary)
                    }
                    HStack {
                        Text("平台")
                            .foregroundColor(AppTheme.textSecondary)
                        Spacer()
                        Text("iOS 18+")
                            .foregroundColor(AppTheme.textTertiary)
                    }
                } header: {
                    Text("关于")
                } footer: {
                    Text("Dream Journal AI transforms your dreams into a beautiful, searchable journal with AI-powered analysis and illustrations.")
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.large)
        .onAppear {
            env.refreshSettingsKeyForCurrentProvider()
            // Only load saved key if user hasn't typed anything yet
            if keyText.isEmpty {
                keyText = env.savedSettingsKey
            }
        }
        .alert("API Key 已保存", isPresented: Binding(
            get: { env.settingsShowSavedConfirm },
            set: { env.settingsShowSavedConfirm = $0 }
        )) {
            Button("OK") {}
        } message: {
            Text("API Key 已安全保存。")
        }
        .alert("错误", isPresented: Binding(
            get: { env.settingsShowError },
            set: { env.settingsShowError = $0 }
        )) {
            Button("OK") {}
        } message: {
            Text(env.settingsErrorMessage)
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
            .environment(AppEnvironment())
    }
}
