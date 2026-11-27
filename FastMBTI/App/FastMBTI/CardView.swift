import SwiftUI

struct CardView: View {
    let image: UIImage
    let onSave: () -> Void
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()

                Button(action: onSave) {
                    Text(ContextCopy.string("ui.card.save"))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("card.save")
            }
            .padding()
            .navigationTitle(ContextCopy.string("ui.card.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(ContextCopy.string("ui.card.close"), action: onClose)
                        .accessibilityIdentifier("card.close")
                }
            }
        }
    }
}
