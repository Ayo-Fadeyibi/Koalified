//
//  StudentCardPhoto.swift
//  Koalified
//
//  A private copy of the student's real card, kept as a file on this phone only.
//

import SwiftUI
import PhotosUI

/// Where the card photo lives: Application Support in the app's own container, excluded from iCloud backup.
enum StudentCardPhotoStore {
    private static var url: URL {
        URL.applicationSupportDirectory.appending(path: "student-card.jpg")
    }

    static func load() -> UIImage? {
        UIImage(contentsOfFile: url.path())
    }

    static func save(_ data: Data) throws {
        try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        var target = url
        try data.write(to: target, options: [.atomic, .completeFileProtection])
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? target.setResourceValues(values)
    }

    static func delete() {
        try? FileManager.default.removeItem(at: url)
    }
}

/// Shows the saved card photo, or lets the student pick one. Replace and Remove sit underneath.
struct StudentCardPhotoSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var image = StudentCardPhotoStore.load()
    @State private var pickerItem: PhotosPickerItem?
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: Layout.screenPadding) {
            HStack {
                Text("Student card photo")
                    .font(.fredoka(.title2, .bold))
                    .foregroundStyle(Color.textPrimary)
                Spacer()
                TextButton(title: "Done") { dismiss() }
            }

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: Layout.radiusCard))
                    .overlay(RoundedRectangle(cornerRadius: Layout.radiusCard)
                        .strokeBorder(Color.inkBorder, lineWidth: Layout.borderWidth))
                    .frame(maxWidth: .infinity)
                    .transition(.opacity)
                    .accessibilityLabel(Text("Your student card photo"))
            } else {
                PlainCard(bgColor: Color.tintMint) {
                    Text("No photo yet")
                        .font(.fredoka(.headline, .bold))
                        .foregroundStyle(Color.textPrimary)
                    Text("Keep a copy of your card here. It stays on this phone and is never uploaded.")
                        .secondaryTextStyling()
                }
            }

            if failed {
                Text("Couldn't save that photo. Try another one.")
                    .font(.fredoka(.footnote, .semibold))
                    .foregroundStyle(Color.redFill)
            }

            Spacer(minLength: 0)

            PhotosPicker(selection: $pickerItem, matching: .images) {
                Text(image == nil ? "Choose a photo" : "Replace photo")
                    .font(.fredoka(.body, .bold))
                    .foregroundStyle(Color.onMint)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.mintFill, in: RoundedRectangle(cornerRadius: Layout.radiusLarge))
                    .overlay(RoundedRectangle(cornerRadius: Layout.radiusLarge)
                        .strokeBorder(Color.inkBorder, lineWidth: 2))
            }
            .buttonStyle(.pressable)

            if image != nil {
                TextButton(title: "Remove photo", color: Color.redFill) {
                    StudentCardPhotoStore.delete()
                    withAnimation(.easeOut(duration: 0.2)) { image = nil }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(Layout.screenPadding)
        .animation(.easeOut(duration: 0.2), value: image == nil)
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                defer { pickerItem = nil }
                guard let data = try? await item.loadTransferable(type: Data.self),
                      let picked = UIImage(data: data),
                      let jpeg = picked.jpegData(compressionQuality: 0.85) else {
                    failed = true
                    return
                }
                do {
                    try StudentCardPhotoStore.save(jpeg)
                    failed = false
                    image = picked
                } catch {
                    failed = true
                }
            }
        }
    }
}
