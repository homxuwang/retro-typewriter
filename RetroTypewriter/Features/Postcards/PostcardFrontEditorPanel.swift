import PhotosUI
import SwiftUI

/// Front-side editor panel embedded inside the unified `TypewriterEditorView` when editing a Postcard.
/// Supports photo picking, 5 postcard templates, 5 CoreImage vintage filters, title, location, and date.
struct PostcardFrontEditorPanel: View {
    let viewModel: TypewriterEditorViewModel
    @State private var pickedPhoto: PhotosPickerItem?

    private let catalog = ThemeCatalog.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                // Live WYSIWYG 3:2 Front Preview + Interactive Sticker Layer
                ZStack {
                    PostcardFrontLiveView(snapshot: viewModel.buildPostcardSnapshot())

                    StickerCanvasOverlay(
                        placements: viewModel.decorationSnapshots,
                        pageIndex: 0,
                        isInteractive: true,
                        onUpdate: { id, nx, ny, scale, rot in
                            viewModel.updateDecoration(id: id, normalizedX: nx, normalizedY: ny, scale: scale, rotation: rot)
                        },
                        onDelete: { id in
                            viewModel.removeDecoration(id: id)
                        }
                    )
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                }
                .aspectRatio(1.5, contentMode: .fit)

                // Photo Picker Button
                let hasFrontPhoto = (viewModel.postcardFrontImage != nil)
                PhotosPicker(selection: $pickedPhoto, matching: .images, photoLibrary: .shared()) {
                    HStack(spacing: 8) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 15))
                        Text(LocalizedStringKey(hasFrontPhoto ? "postcard.front.change_photo" : "postcard.front.choose_photo"))
                            .font(DesignTokens.Typography.uiCallout.weight(.medium))
                    }
                    .foregroundStyle(DesignTokens.Colors.paperIvory)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(
                        RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                            .fill(DesignTokens.Colors.warmBrown)
                    )
                }

                // 5 Postcard Templates Strip
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    Text("postcard.front.template")
                        .font(DesignTokens.Typography.editorialSubhead)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: DesignTokens.Spacing.xs) {
                            ForEach(catalog.postcardTemplates) { tpl in
                                let selected = tpl.id == viewModel.postcardLayoutID
                                Button {
                                    viewModel.setPostcardLayout(tpl)
                                } label: {
                                    Text(LocalizedStringKey(tpl.localizedNameKey))
                                        .font(DesignTokens.Typography.uiCaption.weight(selected ? .semibold : .regular))
                                        .foregroundStyle(selected ? DesignTokens.Colors.paperIvory : DesignTokens.Colors.inkPrimaryUI)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(
                                            Capsule()
                                                .fill(selected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.surfaceElevated)
                                                .overlay(
                                                    Capsule()
                                                        .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: selected ? 0 : 0.8)
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // 5 Vintage Photo Filters Strip
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    Text("postcard.front.filter")
                        .font(DesignTokens.Typography.editorialSubhead)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: DesignTokens.Spacing.xs) {
                            ForEach(VintagePhotoFilterKind.allCases) { filter in
                                let selected = filter.rawValue == viewModel.postcardFilterID
                                Button {
                                    viewModel.setPostcardFilter(filter.rawValue)
                                } label: {
                                    Text(LocalizedStringKey(filter.localizationKey))
                                        .font(DesignTokens.Typography.uiCaption.weight(selected ? .semibold : .regular))
                                        .foregroundStyle(selected ? DesignTokens.Colors.paperIvory : DesignTokens.Colors.inkPrimaryUI)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(
                                            Capsule()
                                                .fill(selected ? DesignTokens.Colors.sageAccent : DesignTokens.Colors.surfaceElevated)
                                                .overlay(
                                                    Capsule()
                                                        .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: selected ? 0 : 0.8)
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Title & Location Fields
                VStack(spacing: DesignTokens.Spacing.sm) {
                    TextField(
                        String(localized: "postcard.front.title_placeholder"),
                        text: Binding(
                            get: { viewModel.titleText },
                            set: { viewModel.onTitleChanged($0) }
                        )
                    )
                    .font(DesignTokens.Typography.editorialSubhead)
                    .padding(12)
                    .background(fieldBackground)

                    TextField(
                        String(localized: "postcard.front.location_placeholder"),
                        text: Binding(
                            get: { viewModel.postcardLocation },
                            set: { viewModel.setPostcardLocation($0) }
                        )
                    )
                    .font(DesignTokens.Typography.uiBody)
                    .padding(12)
                    .background(fieldBackground)
                }
            }
            .padding(DesignTokens.Spacing.md)
            .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
            .frame(maxWidth: .infinity)
        }
        .onChange(of: pickedPhoto) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        viewModel.setPostcardFrontPhoto(imageData: data)
                        pickedPhoto = nil
                    }
                } else {
                    await MainActor.run {
                        pickedPhoto = nil
                    }
                }
            }
        }
    }

    private var fieldBackground: some View {
        RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
            .fill(DesignTokens.Colors.surfaceElevated)
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
            )
    }
}
