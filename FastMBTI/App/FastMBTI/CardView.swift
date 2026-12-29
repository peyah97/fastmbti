import Photos
import SwiftUI
import PassKit

struct CardView: View {
    let image: UIImage
    let onClose: () -> Void
    var onAddToWallet: (String) async -> WalletAddResult = { _ in .failed }

    @State private var showNameSheet = false
    @State private var nameText = ""
    @State private var isAddingToWallet = false
    @State private var walletErrorMessage: String?
    @State private var saveAlertMessage: String?
    @State private var showSavedBanner = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()

                AddToWalletButton {
                    showNameSheet = true
                }
                .frame(height: 50)
                .accessibilityIdentifier("card.addToWallet")

                Button(action: saveToPhotos) {
                    Text(ContextCopy.string("ui.card.save"))
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(PaperTheme.onAccent)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("card.save")
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .paperScreen()
            .navigationTitle(ContextCopy.string("ui.card.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(ContextCopy.string("ui.close"), action: onClose)
                        .accessibilityIdentifier("card.close")
                }
            }
        }
        .sheet(isPresented: $showNameSheet) {
            nameSheet
                .presentationDetents([.height(230)])
        }
        .alert(
            Text(ContextCopy.string("ui.wallet.addConfirm")),
            isPresented: Binding(
                get: { walletErrorMessage != nil },
                set: { if !$0 { walletErrorMessage = nil } }
            )
        ) {
            Button(ContextCopy.string("ui.close"), role: .cancel) {}
        } message: {
            Text(walletErrorMessage ?? "")
        }
        .alert(
            Text(ContextCopy.string("ui.card.title")),
            isPresented: Binding(
                get: { saveAlertMessage != nil },
                set: { if !$0 { saveAlertMessage = nil } }
            )
        ) {
            Button(ContextCopy.string("ui.close"), role: .cancel) {}
        } message: {
            Text(saveAlertMessage ?? "")
        }
        .overlay(alignment: .bottom) {
            if showSavedBanner {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                    Text(ContextCopy.string("ui.card.saved"))
                }
                .font(.body.weight(.semibold))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial, in: Capsule())
                .shadow(radius: 8)
                .padding(.bottom, 24)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    private func saveToPhotos() {
        switch PHPhotoLibrary.authorizationStatus(for: .addOnly) {
        case .authorized, .limited:
            writeToPhotos()
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                Task { @MainActor in
                    if status == .authorized || status == .limited {
                        writeToPhotos()
                    } else {
                        saveAlertMessage = ContextCopy.string("ui.report.photoDenied")
                    }
                }
            }
        default:
            saveAlertMessage = ContextCopy.string("ui.report.photoDenied")
        }
    }

    private func writeToPhotos() {
        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        }) { success, error in
            Task { @MainActor in
                if success && error == nil {
                    withAnimation { showSavedBanner = true }
                    try? await Task.sleep(nanoseconds: 2_000_000_000)
                    withAnimation { showSavedBanner = false }
                } else {
                    saveAlertMessage = ContextCopy.string("ui.report.photoFailed")
                }
            }
        }
    }

    private var nameSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text(ContextCopy.string("ui.wallet.nameTitle"))
                    .font(.headline)

                TextField(ContextCopy.string("ui.wallet.namePlaceholder"), text: $nameText)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: nameText) { _, newValue in
                        if newValue.count > 20 {
                            nameText = String(newValue.prefix(20))
                        }
                    }
                    .accessibilityIdentifier("card.walletName")

                HStack(spacing: 12) {
                    Button(ContextCopy.string("ui.wallet.skip")) {
                        Task { await addToWallet(name: "") }
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("card.walletSkip")
                    .disabled(isAddingToWallet)

                    Button {
                        Task { await addToWallet(name: nameText.trimmingCharacters(in: .whitespaces)) }
                    } label: {
                        Text(ContextCopy.string("ui.wallet.addConfirm"))
                            .foregroundStyle(PaperTheme.onAccent)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("card.walletConfirm")
                    .disabled(isAddingToWallet)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .paperScreen()
            .navigationTitle(ContextCopy.string("ui.wallet.addConfirm"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func addToWallet(name: String) async {
        isAddingToWallet = true
        let result = await onAddToWallet(name)
        isAddingToWallet = false
        showNameSheet = false
        switch result {
        case .added:
            break
        case .notReady:
            walletErrorMessage = ContextCopy.string("ui.wallet.notReady")
        case .networkError:
            walletErrorMessage = ContextCopy.string("ui.wallet.networkError")
        case .failed:
            walletErrorMessage = ContextCopy.string("ui.wallet.failed")
        }
    }
}

/// System "Add to Apple Wallet" button. Always shown (including simulator,
/// where adding cannot complete) so the entry point stays discoverable.
private struct AddToWalletButton: UIViewRepresentable {
    var action: () -> Void

    func makeUIView(context: Context) -> PKAddPassButton {
        let button = PKAddPassButton()
        button.addPassButtonStyle = .black
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return button
    }

    func updateUIView(_ uiView: PKAddPassButton, context: Context) {}
}

// Preview-only solid sample image; live previews render a generated card.
private var previewCardImage: UIImage {
    UIGraphicsImageRenderer(size: CGSize(width: 270, height: 338)).image { context in
        PaperTheme.clay.setFill()
        context.fill(CGRect(x: 0, y: 0, width: 270, height: 338))
    }
}

#Preview("Card · en") {
    CardView(image: previewCardImage, onClose: {})
        .environment(\.locale, Locale(identifier: "en"))
}

#Preview("Card · zh-Hant") {
    CardView(image: previewCardImage, onClose: {})
        .environment(\.locale, Locale(identifier: "zh-Hant"))
}
