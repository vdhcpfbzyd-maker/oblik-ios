import PhotosUI
import SwiftUI
import UIKit

private let bone = Color(red: 0.957, green: 0.945, blue: 0.918)
private let ink = Color(red: 0.078, green: 0.071, blue: 0.055)
private let canvas = Color(red: 0.035, green: 0.035, blue: 0.043)
private let card = Color(red: 0.078, green: 0.078, blue: 0.086)
private let coral = Color(red: 1, green: 0.353, blue: 0.212)

struct RootView: View {
    @State private var store = IconStore()
    @State private var showCatalog = false
    @State private var editing: String?
    @State private var showInstall = false
    @State private var notice: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    PhoneMock(items: store.items) { editing = $0 }
                    Text("Свои иконки на экран «Домой». Нажатие открывает настоящее приложение.")
                        .foregroundStyle(bone)
                    Text("Сборка 2. Если ссылка программы не открывается, ОБЛИК ищет другую или ставит команду.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 10) {
                        Button("Каталог") { showCatalog = true }
                            .buttonStyle(BoneButton(filled: false))
                        Button("Профиль") {
                            if store.items.isEmpty {
                                notice = "Сначала добавь иконку."
                                showCatalog = true
                            } else {
                                showInstall = true
                            }
                        }
                        .buttonStyle(BoneButton(filled: true))
                    }
                    if let notice {
                        Text(notice).font(.footnote).foregroundStyle(coral)
                    }
                    ForEach(store.items) { item in
                        HStack(spacing: 12) {
                            Button {
                                editing = item.id
                            } label: {
                                HStack(spacing: 12) {
                                    IconBadge(item: item, side: 48)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.label).font(.headline).foregroundStyle(bone).lineLimit(1)
                                        Text(item.url).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                    Spacer(minLength: 0)
                                }
                            }
                            .buttonStyle(.plain)
                            Button(item.dock ? "В доке" : "Док") {
                                notice = store.toggleDock(item.id)
                            }
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .frame(height: 36)
                            .background(item.dock ? bone : Color.clear)
                            .foregroundStyle(item.dock ? ink : bone)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(bone.opacity(item.dock ? 0 : 0.25), lineWidth: 1))
                        }
                        .padding(10)
                        .background(card)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    Button("Вернуть пример") {
                        store.resetExample()
                        notice = nil
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                .padding(20)
            }
            .background(canvas.ignoresSafeArea())
            .navigationTitle("ОБЛИК")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Text("\(store.items.count)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .preferredColorScheme(.dark)
        .tint(coral)
        .sheet(isPresented: $showCatalog) {
            CatalogSheet(store: store, notice: $notice)
        }
        .sheet(isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
            if let editing {
                EditorSheet(id: editing, store: store) { self.editing = nil }
            }
        }
        .sheet(isPresented: $showInstall) {
            InstallSheet(store: store)
        }
    }
}

private struct IconBadge: View {
    var item: IconItem
    var side: CGFloat

    var body: some View {
        Image(uiImage: IconKit.image(for: item, side: side * 3))
            .resizable()
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: side * 0.225, style: .continuous))
    }
}

private struct PhoneMock: View {
    var items: [IconItem]
    var onOpen: (String) -> Void

    private var dock: [IconItem] { items.filter(\.dock).prefix(4).map { $0 } }
    private var home: [IconItem] { items.filter { !$0.dock } }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(time).font(.caption.weight(.semibold)).foregroundStyle(bone)
                Spacer()
                Capsule().fill(Color.black).frame(width: 72, height: 18)
                Spacer()
                Image(systemName: "battery.100percent")
                    .font(.caption)
                    .foregroundStyle(bone)
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            ScrollView {
                if items.isEmpty {
                    Text("Здесь будут твои иконки")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.top, 40)
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 12) {
                        ForEach(home) { item in
                            Button { onOpen(item.id) } label: {
                                VStack(spacing: 4) {
                                    IconBadge(item: item, side: 48)
                                    Text(item.label)
                                        .font(.caption2)
                                        .foregroundStyle(bone)
                                        .lineLimit(1)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 16)
                }
            }
            HStack(spacing: 8) {
                ForEach(dock) { item in
                    Button { onOpen(item.id) } label: {
                        IconBadge(item: item, side: 46)
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, 10)
            Capsule().fill(bone.opacity(0.7)).frame(width: 88, height: 4).padding(.vertical, 8)
        }
        .frame(height: 460)
        .background(
            LinearGradient(colors: [Color(red: 0.16, green: 0.07, blue: 0.05), Color(red: 0.06, green: 0.06, blue: 0.07)], startPoint: .top, endPoint: .bottom)
        )
        .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
        .padding(8)
        .background(Color(red: 0.11, green: 0.11, blue: 0.12))
        .clipShape(RoundedRectangle(cornerRadius: 42, style: .continuous))
        .frame(maxWidth: 280)
        .frame(maxWidth: .infinity)
    }

    private var time: String {
        Date.now.formatted(date: .omitted, time: .shortened)
    }
}

private struct BoneButton: ButtonStyle {
    var filled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(filled ? bone : Color.white.opacity(0.04))
            .foregroundStyle(filled ? ink : bone)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(bone.opacity(filled ? 0 : 0.18), lineWidth: 1))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

private struct CatalogSheet: View {
    @Bindable var store: IconStore
    @Binding var notice: String?
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var group = "Все"
    @State private var name = ""
    @State private var url = ""
    @State private var hint: String?

    private var list: [CatalogApp] {
        Catalog.all.filter { app in
            (group == "Все" || app.group == group)
                && (query.isEmpty
                    || app.name.localizedCaseInsensitiveContains(query)
                    || app.url.localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    TextField("Название", text: $name)
                        .textFieldStyle(.roundedBorder)
                    TextField("spotify:// или https://", text: $url)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button("Добавить своё") {
                        let trimmed = url.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !IconKit.allowed(trimmed) {
                            hint = "Нужна ссылка со схемой: spotify:// или https://"
                            return
                        }
                        if store.items.count >= 20 {
                            hint = "В одном наборе до 20 иконок."
                            return
                        }
                        if store.addCustom(name: name, url: trimmed) != nil {
                            name = ""
                            url = ""
                            hint = "Добавлено."
                            notice = nil
                        }
                    }
                    .buttonStyle(BoneButton(filled: true))
                    if let hint {
                        Text(hint).font(.footnote).foregroundStyle(.secondary)
                    }
                    TextField("Найти", text: $query)
                        .textFieldStyle(.roundedBorder)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(["Все"] + Catalog.groups, id: \.self) { item in
                                Button(item) { group = item }
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .frame(height: 32)
                                    .background(group == item ? bone : Color.clear)
                                    .foregroundStyle(group == item ? ink : bone)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(bone.opacity(0.2), lineWidth: 1))
                            }
                        }
                    }
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(list) { app in
                            let on = store.items.contains { $0.catalogId == app.id }
                            Button {
                                notice = store.toggle(app)
                            } label: {
                                HStack(spacing: 8) {
                                    Text(app.mark)
                                        .font(.caption.weight(.bold))
                                        .frame(width: 36, height: 36)
                                        .background(Color(uiColor: ui(app.color)))
                                        .foregroundStyle(inkOn(app.color, app.color2) ? ink : bone)
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    Text(app.name)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(bone)
                                        .lineLimit(2)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    if on {
                                        Image(systemName: "checkmark")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(coral)
                                    }
                                }
                                .padding(8)
                                .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                                .background(card)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(16)
            }
            .background(canvas.ignoresSafeArea())
            .navigationTitle("Каталог")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

private struct EditorSheet: View {
    let id: String
    @Bindable var store: IconStore
    var onClose: () -> Void
    @State private var photoItem: PhotosPickerItem?
    @State private var hint: String?
    @State private var busy = false
    @State private var confirmShortcut = false

    private var item: IconItem? { store.items.first { $0.id == id } }

    var body: some View {
        NavigationStack {
            if let item {
                Form {
                    Section {
                        HStack {
                            IconBadge(item: item, side: 84)
                            VStack(alignment: .leading) {
                                Text(item.label).font(.headline)
                                Text(item.url).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                            }
                        }
                    }
                    Section("Название на экране") {
                        TextField("Имя", text: binding(\.label))
                            .onChange(of: item.label) { _, value in
                                if value.count > 12 {
                                    store.update(id) { $0.label = String(value.prefix(12)) }
                                }
                            }
                    }
                    Section("Что открывать") {
                        TextField("Ссылка", text: binding(\.url))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Button(busy ? "Пробую…" : "Проверить ссылку") {
                            guard let current = store.items.first(where: { $0.id == id }) else { return }
                            Task { await check(current.url) }
                        }
                        .disabled(busy)
                        if item.catalogId == "sber" {
                            Button("Найти Сбер") {
                                Task { await huntSber() }
                            }
                            .disabled(busy)
                        }
                        Button("Через команду") { confirmShortcut = true }
                            .disabled(busy)
                        Text(hint ?? "Ссылка открывает программу напрямую. Если ссылки нет, «Через команду» открывает установленное приложение. Сверху на секунду будет плашка «Команда».")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Section("Цвет") {
                        swatches(item)
                        ColorPicker("Свой", selection: colorBinding(item), supportsOpacity: false)
                        Toggle("Градиент", isOn: Binding(
                            get: { item.color2 != nil },
                            set: { on in
                                store.update(id) { $0.color2 = on ? "#14120E" : nil }
                            }
                        ))
                        if item.color2 != nil {
                            ColorPicker("Второй", selection: color2Binding(item), supportsOpacity: false)
                        }
                    }
                    Section("Буквы") {
                        TextField("До двух", text: binding(\.glyph))
                            .onChange(of: item.glyph) { _, value in
                                if value.count > 2 {
                                    store.update(id) { $0.glyph = String(value.prefix(2)) }
                                }
                            }
                    }
                    Section("Картинка") {
                        PhotosPicker(selection: $photoItem, matching: .images) {
                            Text(item.photo == nil ? "Своё фото" : "Другое фото")
                        }
                        if item.photo != nil {
                            Button("Убрать фото") {
                                store.update(id) {
                                    $0.photo = nil
                                    $0.zoom = 1
                                    $0.panX = 0
                                    $0.panY = 0
                                }
                            }
                            VStack(alignment: .leading) {
                                Text("Масштаб")
                                Slider(value: Binding(get: { item.zoom }, set: { value in store.update(id) { $0.zoom = value } }), in: 1...2.6)
                                Text("Сдвиг")
                                Slider(value: Binding(get: { item.panX }, set: { value in store.update(id) { $0.panX = value } }), in: -1...1)
                                Slider(value: Binding(get: { item.panY }, set: { value in store.update(id) { $0.panY = value } }), in: -1...1)
                            }
                        }
                    }
                    Section {
                        Button("Убрать из набора", role: .destructive) {
                            store.remove(id)
                            onClose()
                        }
                    }
                }
                .navigationTitle("Иконка")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Готово") { onClose() }
                    }
                }
                .onChange(of: photoItem) { _, newItem in
                    guard let newItem else { return }
                    Task {
                        guard let data = try? await newItem.loadTransferable(type: Data.self),
                              let image = UIImage(data: data),
                              let jpeg = IconKit.square(image, side: 512).jpegData(compressionQuality: 0.82) else { return }
                        store.update(id) {
                            $0.photo = jpeg
                            $0.zoom = 1
                            $0.panX = 0
                            $0.panY = 0
                        }
                    }
                }
                .alert("Команда", isPresented: $confirmShortcut) {
                    Button("Открыть Команды") { bindShortcut() }
                    Button("Отмена", role: .cancel) {}
                } message: {
                    Text("Имя «\(IconKit.shortcutName(for: item.label))» скопируется. В Командах вставь его в название, добавь действие «Открыть приложение» и выбери свою программу. Потом вернись и поставь профиль.")
                }
            } else {
                Text("Иконка уже убрана")
            }
        }
        .preferredColorScheme(.dark)
    }

    private func check(_ url: String) async {
        busy = true
        hint = "Открываю…"
        let ok = await IconKit.probe(url)
        hint = ok
            ? "Ссылка открылась. Нажми «Профиль» и поставь его заново."
            : "Эта ссылка ничего не открыла."
        busy = false
    }

    private func huntSber() async {
        busy = true
        hint = "Пробую ссылки Сбера…"
        for scheme in IconKit.sberSchemes {
            if await IconKit.probe(scheme) {
                store.update(id) { $0.url = scheme }
                hint = "Нашёл. Поставь профиль заново, значок откроет Сбер."
                busy = false
                return
            }
        }
        hint = "Ссылки Сбера нет. Жми «Через команду» и выбери программу в списке."
        busy = false
    }

    private func bindShortcut() {
        guard let current = store.items.first(where: { $0.id == id }) else { return }
        let name = IconKit.shortcutName(for: current.label)
        store.update(id) { $0.url = IconKit.shortcutURL(named: name) }
        UIPasteboard.general.string = name
        hint = "Имя «\(name)» скопировано. Создай команду с этим именем."
        guard let url = URL(string: "shortcuts://create-shortcut") else { return }
        UIApplication.shared.open(url)
    }

    private func binding(_ keyPath: WritableKeyPath<IconItem, String>) -> Binding<String> {
        Binding(
            get: { store.items.first { $0.id == id }?[keyPath: keyPath] ?? "" },
            set: { value in store.update(id) { $0[keyPath: keyPath] = value } }
        )
    }

    private func swatches(_ item: IconItem) -> some View {
        let colors = ["#14120E", "#F4F1EA", "#FF5A36", "#FFCC00", "#34C759", "#0A84FF", "#5E5CE6", "#FF2D55", "#21A038", "#0077FF", "#1DB954", "#E50914"]
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
            ForEach(colors, id: \.self) { hex in
                Button {
                    store.update(id) { $0.color = hex }
                } label: {
                    Circle()
                        .fill(Color(uiColor: ui(hex)))
                        .frame(width: 32, height: 32)
                        .overlay(Circle().stroke(bone, lineWidth: item.color.lowercased() == hex.lowercased() ? 2 : 0))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func colorBinding(_ item: IconItem) -> Binding<Color> {
        Binding(
            get: { Color(uiColor: ui(item.color)) },
            set: { color in store.update(id) { $0.color = hex(color) } }
        )
    }

    private func color2Binding(_ item: IconItem) -> Binding<Color> {
        Binding(
            get: { Color(uiColor: ui(item.color2 ?? "#14120E")) },
            set: { color in store.update(id) { $0.color2 = hex(color) } }
        )
    }
}

private struct InstallSheet: View {
    @Bindable var store: IconStore
    @State private var fileURL: URL?
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Профиль ставит значки на экран «Домой». Внутри нет VPN и сертификатов.")
                        .foregroundStyle(.secondary)
                    if store.items.contains(where: { $0.url.hasPrefix("shortcuts://") }) {
                        Text("Если ссылка начинается с shortcuts://, сначала создай команду с тем же именем. Значок откроет её, она откроет программу.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    TextField("Название набора", text: $store.packName)
                        .textFieldStyle(.roundedBorder)
                    Text("То же имя заменяет прошлые значки. Другое имя оставляет старый набор, пока не удалишь его профиль.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    step(1, "Нажми «Поделиться профилем» и сохрани файл в «Файлы».")
                    step(2, "Открой файл из «Файлов». Разреши загрузку профиля.")
                    step(3, "Настройки → сверху «Профиль загружен» → Установить. Подпись будет «не проверена» — так и надо.")
                    step(4, "Оригинал убери: зажми → Удалить приложение → Удалить с экрана «Домой».")
                    step(5, "Снять значки: Настройки → Основные → VPN и управление устройством → удалить профиль.")
                    if let error {
                        Text(error).foregroundStyle(coral)
                    }
                    if let fileURL {
                        ShareLink(item: fileURL) {
                            Text("Поделиться профилем")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(BoneButton(filled: true))
                    }
                }
                .padding(20)
            }
            .background(canvas.ignoresSafeArea())
            .navigationTitle("На экран")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear(perform: rebuild)
            .onChange(of: store.packName) { _, _ in rebuild() }
        }
        .preferredColorScheme(.dark)
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(n)")
                .font(.caption.weight(.bold))
                .frame(width: 24, height: 24)
                .background(card)
                .clipShape(Circle())
            Text(text).font(.subheadline)
        }
    }

    private func rebuild() {
        let bad = store.items.filter { !IconKit.allowed($0.url) }
        if let first = bad.first {
            error = "Проверь ссылку у «\(first.label)»."
            fileURL = nil
            return
        }
        do {
            fileURL = try IconKit.profileFile(items: store.items, packName: store.packName)
            error = nil
        } catch {
            self.error = "Не удалось собрать профиль."
            fileURL = nil
        }
    }
}

private func ui(_ hex: String) -> UIColor {
    var text = hex.trimmingCharacters(in: .whitespacesAndNewlines)
    if text.hasPrefix("#") { text.removeFirst() }
    if text.count == 3 { text = text.map { "\($0)\($0)" }.joined() }
    var value: UInt64 = 0
    Scanner(string: text).scanHexInt64(&value)
    return UIColor(
        red: CGFloat((value >> 16) & 0xFF) / 255,
        green: CGFloat((value >> 8) & 0xFF) / 255,
        blue: CGFloat(value & 0xFF) / 255,
        alpha: 1
    )
}

private func inkOn(_ hex: String, _ second: String?) -> Bool {
    func luma(_ raw: String) -> Double {
        var text = raw
        if text.hasPrefix("#") { text.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: text).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF)
        let g = Double((value >> 8) & 0xFF)
        let b = Double(value & 0xFF)
        return (r * 299 + g * 587 + b * 114) / 1000
    }
    let a = luma(hex)
    let b = second.map(luma) ?? a
    return (a + b) / 2 > 155
}

private func hex(_ color: Color) -> String {
    let ui = UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark))
    var r: CGFloat = 0
    var g: CGFloat = 0
    var b: CGFloat = 0
    var a: CGFloat = 0
    guard ui.getRed(&r, green: &g, blue: &b, alpha: &a) else { return "#FF5A36" }
    return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
}
