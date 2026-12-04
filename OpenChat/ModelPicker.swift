import SwiftUI

struct ModelPicker: View {
    @Bindable var store: ChatStore
    let id: UUID
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var search = ""
    @State private var reordering = false
    @State private var scope = Scope.all
    @AppStorage("favorite-model-ids") private var savedFavorites = "[]"
    @AppStorage("ollama-favorite-model-ids") private var savedLocalFavorites = "[]"

    private enum Scope: Hashable {
        case all, favorites, openRouter, ollama

        func includes(_ model: RouterModel) -> Bool {
            switch self {
            case .all, .favorites: true
            case .openRouter: !Ollama.isModel(model.id)
            case .ollama: Ollama.isModel(model.id)
            }
        }
    }

    private var favorites: ModelFavorites { ModelFavorites(ids: ModelFavorites(encoded: savedFavorites).ids + ModelFavorites(encoded: savedLocalFavorites).ids) }
    private var favoriteModels: [RouterModel] { favorites.models(in: store.models, search: search).filter(scope.includes) }
    private var catalogModels: [RouterModel] {
        guard scope != .favorites else { return [] }
        let favoriteIDs = Set(favorites.ids)
        let catalog = [ModelFavorites.auto] + store.models.filter { $0.id != ModelFavorites.auto.id }
        return catalog.filter { scope.includes($0) && !favoriteIDs.contains($0.id) && ModelFavorites.matches($0, search: search) }
    }

    var body: some View {
        let favoriteModels = favoriteModels
        let catalogModels = catalogModels
        let openRouterModels = catalogModels.filter { !Ollama.isModel($0.id) }
        let ollamaModels = catalogModels.filter { Ollama.isModel($0.id) }
        let ollamaStatus = search.isEmpty && !store.models.contains { Ollama.isModel($0.id) }
            ? store.ollamaCatalogError ?? "No installed models found. Install a model in Ollama, then refresh."
            : nil
        VStack(spacing: 0) {
            ModelPickerHeader(search: $search, refresh: { Task { await store.loadModels() } }, close: { dismiss() })
            #if os(macOS)
            Picker("Model catalog", selection: $scope) {
                Text("All Models").tag(Scope.all)
                Text("Favorites").tag(Scope.favorites)
                Text("OpenRouter").tag(Scope.openRouter)
                if store.ollamaAvailable { Text("Ollama").tag(Scope.ollama) }
            }
            .pickerStyle(.segmented)
            .controlSize(.large)
            .labelsHidden()
            .onChange(of: scope) { reordering = false }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
            #endif
            List {
                if !favoriteModels.isEmpty {
                    Section {
                        ForEach(favoriteModels) { model in modelRow(model, favorite: true) }
                    } header: {
                        HStack {
                            sectionHeading("Favorites")
                            Spacer()
                            if favorites.ids.count > 1 && search.isEmpty {
                                Button(reordering ? "Done" : "Reorder") { reordering.toggle() }
                                    .font(ChatAppearance.caption).textCase(nil)
                                    .frame(minHeight: 44)
                                    .accessibilityLabel(reordering ? "Finish reordering favorites" : "Reorder favorite models")
                            }
                        }
                    }
                }
                if (scope == .all || scope == .openRouter) &&
                    (!openRouterModels.isEmpty || store.openRouterCatalogError != nil) {
                    Section {
                        ForEach(openRouterModels) { model in modelRow(model) }
                        if let error = store.openRouterCatalogError { Text(error).font(ChatAppearance.caption).foregroundStyle(.secondary) }
                    } header: { sectionHeading("OpenRouter") }
                }
                if store.ollamaAvailable && (scope == .all || scope == .ollama) &&
                    (!ollamaModels.isEmpty || ollamaStatus != nil) {
                    Section {
                        ForEach(ollamaModels) { model in modelRow(model) }
                        if let ollamaStatus {
                            Text(ollamaStatus).font(ChatAppearance.caption).foregroundStyle(.secondary)
                        }
                    } header: { sectionHeading("Ollama · On this Mac") }
                }
            }
            .listStyle(.plain).scrollContentBackground(.hidden)
            .id(scope)
            .overlay {
                if favoriteModels.isEmpty && catalogModels.isEmpty {
                    if !search.isEmpty {
                        ContentUnavailableView.search(text: search)
                    } else if scope == .favorites {
                        ContentUnavailableView("No Favorites", systemImage: "star",
                                               description: Text("Star a model to find it here."))
                    }
                }
            }
            #if os(macOS)
            .background(.white.opacity(0.035))
            .clipShape(.rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.09)).allowsHitTesting(false))
            .padding(.horizontal, 24)
            #endif
            ModelPickerFooter(hasOllama: store.ollamaAvailable, favorites: favorites,
                              choose: choose, toggleFavorite: toggleFavorite)
        }
        .font(ChatAppearance.body)
        .background(ChatAppearance.canvas)
        .alert("Neon", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
            Button("OK") { store.error = nil }
        } message: { Text(store.error ?? "") }
        .task { if store.models.isEmpty { await store.loadModels() } }
        #if os(macOS)
        .frame(width: 640, height: 620)
        #else
        .frame(minWidth: 320, idealWidth: 560, minHeight: 500)
        #endif
    }
    private func sectionHeading(_ title: String) -> some View {
        Text(title).font(ChatAppearance.caption.weight(.semibold))
            .foregroundStyle(ChatAppearance.muted).textCase(nil)
            .accessibilityAddTraits(.isHeader)
    }
    private func modelRow(_ model: RouterModel, favorite: Bool = false) -> some View {
        let selected = model.id == store.chat(id)?.model
        let name = ChatAppearance.modelName(model.id, catalogName: model.name)
        let arranging = favorite && reordering && search.isEmpty
        return HStack(spacing: 8) {
            Button { choose(model.id) } label: {
                HStack(spacing: 10) {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selected ? ChatAppearance.accent : ChatAppearance.muted.opacity(0.4))
                        .frame(width: 20)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(name).foregroundStyle(.primary).lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                            .fixedSize(horizontal: false, vertical: true)
                            .fontWeight(selected ? .semibold : .regular)
                        Text(Ollama.isModel(model.id) ? "Ollama · " + String(model.id.dropFirst(Ollama.modelPrefix.count)) : "OpenRouter · " + model.id).font(ChatAppearance.caption2).foregroundStyle(.secondary)
                            .lineLimit(1).truncationMode(.middle)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
            if arranging {
                Button { moveFavorite(model.id, by: -1) } label: {
                    Image(systemName: "arrow.up").frame(width: 44, height: 44)
                }
                .disabled(providerFavorites(model.id).first == model.id)
                .accessibilityLabel("Move \(name) up")
                Button { moveFavorite(model.id, by: 1) } label: {
                    Image(systemName: "arrow.down").frame(width: 44, height: 44)
                }
                .disabled(providerFavorites(model.id).last == model.id)
                .accessibilityLabel("Move \(name) down")
            } else {
                ModelFavoriteButton(name: name, isFavorite: favorites.ids.contains(model.id)) {
                    toggleFavorite(model.id)
                }
            }
        }
        .buttonStyle(.borderless)
        .listRowBackground(selected ? ChatAppearance.accent.opacity(0.07) : Color.clear)
        .listRowSeparator(.hidden)
        #if os(macOS)
        .listRowInsets(EdgeInsets(top: 4, leading: 14, bottom: 4, trailing: 8))
        #else
        .listRowInsets(EdgeInsets(top: 3, leading: 20, bottom: 3, trailing: 12))
        #endif
    }
    private func providerFavorites(_ id: String) -> [String] { ModelFavorites(encoded: Ollama.isModel(id) ? savedLocalFavorites : savedFavorites).ids }
    private func moveFavorite(_ id: String, by offset: Int) {
        var updated = ModelFavorites(encoded: Ollama.isModel(id) ? savedLocalFavorites : savedFavorites)
        updated.move(id, by: offset)
        if Ollama.isModel(id) { savedLocalFavorites = updated.encoded } else { savedFavorites = updated.encoded }
    }
    private func toggleFavorite(_ model: String) {
        var updated = ModelFavorites(encoded: Ollama.isModel(model) ? savedLocalFavorites : savedFavorites)
        updated.toggle(model)
        if Ollama.isModel(model) { savedLocalFavorites = updated.encoded } else { savedFavorites = updated.encoded }
    }
    private func choose(_ model: String) {
        store.chooseModel(model, for: id)
        dismiss()
    }
}

private struct ModelPickerHeader: View {
    @Binding var search: String
    let refresh: () -> Void
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text("Models").font(.title2.weight(.semibold)).accessibilityAddTraits(.isHeader)
                Spacer()
                Button(action: refresh) {
                    Image(systemName: "arrow.clockwise").frame(width: 44, height: 44).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Refresh models")
                .help("Refresh models")
                #if os(macOS)
                Button("Done", action: close)
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .keyboardShortcut(.cancelAction)
                #else
                Button(action: close) {
                    Text("Done").frame(minWidth: 44, minHeight: 44).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .font(ChatAppearance.headline)
                .keyboardShortcut(.cancelAction)
                #endif
            }
            #if os(macOS)
            .padding(.top, 16).padding(.bottom, 12)
            #else
            .padding(.top, 12).padding(.bottom, 8)
            #endif
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary).accessibilityHidden(true)
                TextField("Search models", text: $search)
                    .textFieldStyle(.plain).autocorrectionDisabled()
                    .frame(minHeight: 44)
                    .accessibilityLabel("Search models")
                if !search.isEmpty {
                    Button { search = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                            .frame(width: 44, height: 44)
                            .contentShape(.rect)
                    }.buttonStyle(.plain).accessibilityLabel("Clear model search")
                }
            }
            .padding(.leading, 14).padding(.trailing, search.isEmpty ? 14 : 0)
            .frame(minHeight: 44)
            .background(ChatAppearance.surface, in: .rect(cornerRadius: 12))
        }
        #if os(macOS)
        .padding(.horizontal, 24).padding(.bottom, 14)
        #else
        .padding(.horizontal, 20).padding(.bottom, 12)
        #endif
    }
}

private struct ModelPickerFooter: View {
    let hasOllama: Bool
    let favorites: ModelFavorites
    let choose: (String) -> Void
    let toggleFavorite: (String) -> Void
    @State private var custom = ""
    @State private var showCustom = false

    private var customID: String { custom.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if hasOllama {
                #if os(macOS)
                Text("Switching providers starts a new chat. Drafts carry over from empty chats.")
                    .font(ChatAppearance.caption).foregroundStyle(.secondary).padding(.vertical, 12)
                #else
                Text("OpenRouter and Ollama keep separate conversations. Choosing the other provider starts a new chat and carries an unsent draft from an empty chat.")
                    .font(ChatAppearance.caption).foregroundStyle(.secondary).padding(.horizontal, 20).padding(.vertical, 8)
                #endif
            }
            Divider().overlay(.white.opacity(0.06))
            DisclosureGroup(isExpanded: $showCustom) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        TextField("provider/model-name", text: $custom)
                            .textFieldStyle(.plain).autocorrectionDisabled()
                            .padding(.horizontal, 12).frame(minHeight: 44)
                            .background(ChatAppearance.surface, in: .rect(cornerRadius: 10))
                        ModelFavoriteButton(name: customID.isEmpty ? "custom model" : customID,
                                            isFavorite: favorites.ids.contains(customID)) {
                            toggleFavorite(customID)
                        }.disabled(customID.isEmpty)
                        #if os(macOS)
                        useModelButton
                        #endif
                    }
                    #if os(iOS)
                    useModelButton
                    #endif
                }.padding(.bottom, 12)
            } label: {
                Text("Use an OpenRouter model ID").font(ChatAppearance.subheadline)
                    .foregroundStyle(.secondary).frame(minHeight: 44)
            }
            #if os(iOS)
            .padding(.horizontal, 20).padding(.bottom, 8)
            #endif
        }
        #if os(macOS)
        .padding(.horizontal, 24).padding(.bottom, 8)
        #endif
    }

    private var useModelButton: some View {
        Button("Use model ID") { choose(customID) }
            .buttonStyle(.bordered).frame(minHeight: 44).disabled(customID.isEmpty)
    }
}

private struct ModelFavoriteButton: View {
    let name: String
    let isFavorite: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isFavorite ? "star.fill" : "star")
                .foregroundStyle(isFavorite ? ChatAppearance.accent : ChatAppearance.muted)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(isFavorite ? "Remove \(name) from favorites" : "Add \(name) to favorites")
        .help(isFavorite ? "Remove from favorites" : "Add to favorites")
    }
}
