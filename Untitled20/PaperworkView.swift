//
//  PaperworkView.swift
//  Untitled20
//

import SwiftUI
import PhotosUI
import UIKit

// MARK: - Route

/// The paperwork screen belonging to one ceremony.
struct PaperworkRoute: Hashable {
    let ceremonyID: UUID
}

// MARK: - Local photo storage

enum PaperworkPhotoStorage {
    private static func directory(for ceremonyID: UUID) -> URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documents.appendingPathComponent("Paperwork", isDirectory: true)
            .appendingPathComponent(ceremonyID.uuidString, isDirectory: true)
    }

    static func save(_ image: UIImage, title: String, for ceremonyID: UUID) -> PaperworkPhoto? {
        guard let data = image.jpegData(compressionQuality: 0.9) else { return nil }
        let photo = PaperworkPhoto(title: title, fileName: "\(UUID().uuidString).jpg")
        let folder = directory(for: ceremonyID)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: folder.appendingPathComponent(photo.fileName), options: .atomic)
            return photo
        } catch {
            return nil
        }
    }

    static func image(for photo: PaperworkPhoto, ceremonyID: UUID) -> UIImage? {
        let url = directory(for: ceremonyID).appendingPathComponent(photo.fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    static func delete(_ photo: PaperworkPhoto, for ceremonyID: UUID) {
        let url = directory(for: ceremonyID).appendingPathComponent(photo.fileName)
        try? FileManager.default.removeItem(at: url)
    }
}

private enum PaperworkPhotoCategory: String, CaseIterable, Identifiable {
    case signedLicence = "Signed licence"
    case certificate = "Certificate"
    case venueForm = "Venue form"
    case other = "Other paperwork"

    var id: String { rawValue }
}

private struct PendingPaperworkImage: Identifiable {
    let id = UUID()
    let image: UIImage
}

// MARK: - Paperwork screen

struct PaperworkView: View {
    let ceremonyID: UUID

    @EnvironmentObject private var store: CeremonyStore
    @State private var selectedPhoto: PaperworkPhoto?
    @State private var pendingImage: PendingPaperworkImage?
    @State private var selectedPickerItem: PhotosPickerItem?
    @State private var showingCamera = false
    @State private var showingPhotoCategory = false
    @State private var showingCameraUnavailable = false

    private var ceremony: Ceremony {
        store.ceremonies.first(where: { $0.id == ceremonyID }) ?? Ceremony()
    }

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                LazyVGrid(columns: columns, alignment: .center, spacing: 12) {
                    ForEach(ceremony.paperworkPhotos) { photo in
                        photoCard(photo)
                    }
                    PhotosPicker(selection: $selectedPickerItem, matching: .images, photoLibrary: .shared()) {
                        addPhotoTile
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Add a paperwork photo from your photo library")
                }

                Text(photoCountText)
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSoft)
                    .padding(.top, 1)
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(Theme.ivory.ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
        .onChange(of: selectedPickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    pendingImage = PendingPaperworkImage(image: image)
                    showingPhotoCategory = true
                }
                selectedPickerItem = nil
            }
        }
        .sheet(isPresented: $showingCamera, onDismiss: {
            guard pendingImage != nil else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                showingPhotoCategory = pendingImage != nil
            }
        }) {
            CameraCaptureView(isPresented: $showingCamera) { image in
                pendingImage = PendingPaperworkImage(image: image)
            }
            .ignoresSafeArea()
        }
        .confirmationDialog("What does this photo show?",
                           isPresented: $showingPhotoCategory,
                           titleVisibility: .visible) {
            ForEach(PaperworkPhotoCategory.allCases) { category in
                Button(category.rawValue) { savePendingImage(as: category.rawValue) }
            }
            Button("Cancel", role: .cancel) { pendingImage = nil }
        } message: {
            Text("Choose a label for this paperwork photo.")
        }
        .alert("Camera unavailable", isPresented: $showingCameraUnavailable) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("A camera isn't available on this device. Choose a photo from your library instead.")
        }
        .fullScreenCover(item: $selectedPhoto) { photo in
            PaperworkPhotoViewer(
                photo: photo,
                image: PaperworkPhotoStorage.image(for: photo, ceremonyID: ceremonyID),
                onDelete: { deletePhoto(photo) }
            )
        }
        .tint(Theme.gold)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Paperwork")
                .font(.system(size: 38, weight: .semibold, design: .serif))
                .foregroundStyle(Theme.ink)
            Text("Kept on this device with the ceremony.")
                .font(.title3)
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, 4)
    }

    private func photoCard(_ photo: PaperworkPhoto) -> some View {
        Button {
            selectedPhoto = photo
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                GeometryReader { geometry in
                    if let image = PaperworkPhotoStorage.image(for: photo, ceremonyID: ceremonyID) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped()
                    } else {
                        photoPlaceholder
                            .frame(width: geometry.size.width, height: geometry.size.height)
                    }
                }
                .aspectRatio(1.12, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 11))

                Text("\(photo.title) · \(photo.dateText)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.ink.opacity(0.82))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .padding(.horizontal, 1)
                    .padding(.bottom, 1)
            }
            .padding(8)
            .background(Theme.card.opacity(0.88), in: RoundedRectangle(cornerRadius: 15))
            .shadow(color: .black.opacity(0.025), radius: 8, y: 3)
            .contentShape(RoundedRectangle(cornerRadius: 15))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(photo.title), \(photo.dateText). Open photo.")
    }

    private var photoPlaceholder: some View {
        ZStack {
            Theme.goldSoft
            Image(systemName: "doc.text.image")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(Theme.gold)
        }
    }

    private var addPhotoTile: some View {
        Color.clear
            .overlay {
                VStack(spacing: 10) {
                    Image(systemName: "plus")
                        .font(.system(size: 27, weight: .regular))
                    Text("Add photo")
                        .font(.headline)
                }
                .foregroundStyle(Theme.gold)
            }
            .aspectRatio(0.94, contentMode: .fit)
            .overlay {
                RoundedRectangle(cornerRadius: 15)
                    .strokeBorder(Theme.gold.opacity(0.65), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
            }
    }

    private var bottomBar: some View {
        VStack(spacing: 12) {
            Text("Photos stay on this device.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)

            HStack(spacing: 10) {
                Button {
                    guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
                        showingCameraUnavailable = true
                        return
                    }
                    showingCamera = true
                } label: {
                    Label("Take photo", systemImage: "camera")
                        .font(.headline.weight(.medium))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Theme.gold, in: Capsule())
                }
                .buttonStyle(.plain)

                PhotosPicker(selection: $selectedPickerItem, matching: .images, photoLibrary: .shared()) {
                    Label("Choose photo", systemImage: "photo.on.rectangle.angled")
                        .font(.headline.weight(.medium))
                        .foregroundStyle(Theme.gold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Theme.ivory, in: Capsule())
                        .overlay(Capsule().strokeBorder(Theme.gold.opacity(0.12), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 14)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 34))
        .overlay {
            RoundedRectangle(cornerRadius: 34)
                .strokeBorder(Color.white.opacity(0.65), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.07), radius: 18, y: 6)
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private var photoCountText: String {
        let count = ceremony.paperworkPhotos.count
        return "\(count) photo\(count == 1 ? "" : "s")"
    }

    private func savePendingImage(as title: String) {
        guard let pendingImage,
              let photo = PaperworkPhotoStorage.save(pendingImage.image, title: title, for: ceremonyID)
        else {
            self.pendingImage = nil
            return
        }
        store.mutate(ceremonyID) { $0.paperworkPhotos.append(photo) }
        self.pendingImage = nil
    }

    private func deletePhoto(_ photo: PaperworkPhoto) {
        PaperworkPhotoStorage.delete(photo, for: ceremonyID)
        store.mutate(ceremonyID) { $0.paperworkPhotos.removeAll { $0.id == photo.id } }
        selectedPhoto = nil
    }
}

// MARK: - Full-screen photo

private struct PaperworkPhotoViewer: View {
    let photo: PaperworkPhoto
    let image: UIImage?
    var onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showingDeleteConfirmation = false
    @State private var scale: CGFloat = 1
    @State private var previousScale: CGFloat = 1
    @State private var offset = CGSize.zero
    @State private var previousOffset = CGSize.zero

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.night.ignoresSafeArea()
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(12)
                        .scaleEffect(scale)
                        .offset(offset)
                        .gesture(
                            MagnificationGesture()
                                .onChanged { value in
                                    scale = min(max(previousScale * value, 1), 4)
                                }
                                .onEnded { _ in
                                    previousScale = scale
                                    if scale == 1 {
                                        offset = .zero
                                        previousOffset = .zero
                                    }
                                }
                        )
                        .simultaneousGesture(
                            DragGesture()
                                .onChanged { value in
                                    guard scale > 1 else { return }
                                    offset = CGSize(
                                        width: previousOffset.width + value.translation.width,
                                        height: previousOffset.height + value.translation.height
                                    )
                                }
                                .onEnded { _ in previousOffset = offset }
                        )
                } else {
                    ContentUnavailableView(
                        "Photo unavailable",
                        systemImage: "photo.slash",
                        description: Text("This photo file could not be opened.")
                    )
                    .foregroundStyle(Theme.nightText)
                }
            }
            .navigationTitle(photo.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Theme.nightText)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        showingDeleteConfirmation = true
                    } label: {
                        Image(systemName: "trash")
                    }
                    .accessibilityLabel("Delete photo")
                }
            }
            .confirmationDialog("Delete this photo?",
                                isPresented: $showingDeleteConfirmation,
                                titleVisibility: .visible) {
                Button("Delete photo", role: .destructive) {
                    onDelete()
                    dismiss()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This photo will be removed from this ceremony.")
            }
        }
        .preferredColorScheme(.dark)
        .tint(Theme.gold)
    }
}

// MARK: - Camera

private struct CameraCaptureView: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    var onImage: (UIImage) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) { }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        private let parent: CameraCaptureView

        init(parent: CameraCaptureView) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController,
                                  didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImage(image)
            }
            parent.isPresented = false
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.isPresented = false
        }
    }
}
