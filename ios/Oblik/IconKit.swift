import UIKit

enum IconKit {
    static func allowed(_ url: String) -> Bool {
        let text = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (3...500).contains(text.count) else { return false }
        guard let colon = text.firstIndex(of: ":"), colon != text.startIndex else { return false }
        let scheme = text[..<colon]
        guard let first = scheme.first, first.isLetter else { return false }
        guard scheme.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "+" || $0 == "." || $0 == "-" }) else {
            return false
        }
        let lower = text.lowercased()
        for banned in ["javascript:", "data:", "file:", "blob:", "vbscript:"] {
            if lower.hasPrefix(banned) { return false }
        }
        return true
    }

    static let sberSchemes = [
        "ios-app-smartonline://",
        "sbolonline://",
        "sberpay://",
        "sbolpay://",
        "sberbankidexternallogin://",
        "sbolidexternallogin://",
        "sberid://",
        "sberbankonline://",
    ]

    static func shortcutName(for label: String) -> String {
        let clean = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = clean.isEmpty ? "App" : String(clean.prefix(12))
        return "ОБЛИК \(base)"
    }

    static func shortcutURL(named name: String) -> String {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "+&=")
        let encoded = name.addingPercentEncoding(withAllowedCharacters: allowed) ?? name
        return "shortcuts://run-shortcut?name=\(encoded)"
    }

    @MainActor
    static func probe(_ text: String) async -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard allowed(trimmed), let url = URL(string: trimmed) else { return false }
        return await withCheckedContinuation { continuation in
            UIApplication.shared.open(url, options: [:]) { ok in
                continuation.resume(returning: ok)
            }
        }
    }

    static func image(for item: IconItem, side: CGFloat = 180) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        return renderer.image { context in
            let rect = CGRect(x: 0, y: 0, width: side, height: side)
            if let second = item.color2 {
                let colors = [uiColor(item.color).cgColor, uiColor(second).cgColor] as CFArray
                if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                    context.cgContext.drawLinearGradient(
                        gradient,
                        start: .zero,
                        end: CGPoint(x: side, y: side),
                        options: [.drawsAfterEndLocation, .drawsBeforeStartLocation]
                    )
                }
            } else {
                uiColor(item.color).setFill()
                context.fill(rect)
            }

            if let data = item.photo, let photo = UIImage(data: data) {
                let zoom = max(1, item.zoom)
                let scale = max(side / photo.size.width, side / photo.size.height) * zoom
                let dw = photo.size.width * scale
                let dh = photo.size.height * scale
                let dx = (side - dw) / 2 + item.panX * max(0, dw - side) * 0.5
                let dy = (side - dh) / 2 + item.panY * max(0, dh - side) * 0.5
                photo.draw(in: CGRect(x: dx, y: dy, width: dw, height: dh))
            } else if !item.glyph.isEmpty {
                let glyph = String(item.glyph.prefix(2))
                let ink = inkColor(item.color, item.color2)
                var size = glyph.count > 1 ? side * 0.38 : side * 0.48
                var font = UIFont.systemFont(ofSize: size, weight: .bold)
                var width = (glyph as NSString).size(withAttributes: [.font: font]).width
                while width > side * 0.72 && size > 28 {
                    size -= 4
                    font = UIFont.systemFont(ofSize: size, weight: .bold)
                    width = (glyph as NSString).size(withAttributes: [.font: font]).width
                }
                let textSize = (glyph as NSString).size(withAttributes: [.font: font])
                let origin = CGPoint(x: (side - textSize.width) / 2, y: (side - textSize.height) / 2)
                (glyph as NSString).draw(at: origin, withAttributes: [
                    .font: font,
                    .foregroundColor: ink,
                ])
            }
        }
    }

    static func square(_ image: UIImage, side: CGFloat) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        return renderer.image { _ in
            let scale = max(side / image.size.width, side / image.size.height)
            let dw = image.size.width * scale
            let dh = image.size.height * scale
            image.draw(in: CGRect(x: (side - dw) / 2, y: (side - dh) / 2, width: dw, height: dh))
        }
    }

    static func profileFile(items: [IconItem], packName: String) throws -> URL {
        let xml = profileXML(items: items, packName: packName)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Oblik.mobileconfig")
        guard let data = xml.data(using: .utf8) else {
            throw CocoaError(.coderInvalidValue)
        }
        try data.write(to: url, options: .atomic)
        return url
    }

    static func profileXML(items: [IconItem], packName: String) -> String {
        let name = packName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "ОБЛИК"
            : String(packName.prefix(40))
        let slug = fnv(name.lowercased())
        let clips = items.map { clipXML($0) }.joined(separator: "\n")
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
          <key>PayloadContent</key>
          <array>
        \(clips)
          </array>
          <key>PayloadDescription</key>
          <string>Иконки на экран «Домой». Удаление профиля убирает только эти значки.</string>
          <key>PayloadDisplayName</key>
          <string>\(xml(name))</string>
          <key>PayloadIdentifier</key>
          <string>app.oblik.profile.\(slug)</string>
          <key>PayloadOrganization</key>
          <string>ОБЛИК</string>
          <key>PayloadRemovalDisallowed</key>
          <false/>
          <key>PayloadType</key>
          <string>Configuration</string>
          <key>PayloadUUID</key>
          <string>\(stableUUID("profile:" + slug))</string>
          <key>PayloadVersion</key>
          <integer>1</integer>
        </dict>
        </plist>
        """
    }

    private static func clipXML(_ item: IconItem) -> String {
        let icon = image(for: item).pngData()?.base64EncodedString() ?? ""
        let wrapped = wrap(icon)
        let bundle = item.bundleId.range(of: #"^[A-Za-z0-9.\-]{3,200}$"#, options: .regularExpression) != nil
            ? "\n      <key>TargetApplicationBundleIdentifier</key>\n      <string>\(xml(item.bundleId))</string>"
            : ""
        let uuid = item.id.range(of: #"^[0-9a-fA-F-]{36}$"#, options: .regularExpression) != nil
            ? item.id
            : stableUUID(item.id)
        let token = item.id.filter { $0.isLetter || $0.isNumber || $0 == "." || $0 == "-" }
        let ident = token.isEmpty ? "clip" : String(token.prefix(64))
        let label = item.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Icon" : String(item.label.prefix(40))
        return """
            <dict>
              <key>FullScreen</key>
              <false/>
              <key>Icon</key>
              <data>
        \(wrapped)
              </data>
              <key>IgnoreManifestScope</key>
              <true/>
              <key>IsRemovable</key>
              <true/>
              <key>Label</key>
              <string>\(xml(label))</string>
              <key>PayloadDescription</key>
              <string>Иконка на экран «Домой»</string>
              <key>PayloadDisplayName</key>
              <string>\(xml(label))</string>
              <key>PayloadIdentifier</key>
              <string>app.oblik.clip.\(xml(ident))</string>
              <key>PayloadType</key>
              <string>com.apple.webClip.managed</string>
              <key>PayloadUUID</key>
              <string>\(uuid)</string>
              <key>PayloadVersion</key>
              <integer>1</integer>
              <key>Precomposed</key>
              <true/>
              <key>URL</key>
              <string>\(xml(item.url))</string>\(bundle)
            </dict>
        """
    }

    private static func wrap(_ b64: String) -> String {
        let clean = b64.filter { !$0.isWhitespace }
        var lines: [String] = []
        var index = clean.startIndex
        while index < clean.endIndex {
            let next = clean.index(index, offsetBy: 64, limitedBy: clean.endIndex) ?? clean.endIndex
            lines.append(String(clean[index..<next]))
            index = next
        }
        return lines.joined(separator: "\n")
    }

    private static func xml(_ value: String) -> String {
        value
            .replacingOccurrences(of: "&", with: "&" + "amp;")
            .replacingOccurrences(of: "<", with: "&" + "lt;")
            .replacingOccurrences(of: ">", with: "&" + "gt;")
            .replacingOccurrences(of: "\"", with: "&" + "quot;")
    }

    private static func fnv(_ text: String) -> String {
        var hash: UInt32 = 2166136261
        for byte in text.utf8 {
            hash ^= UInt32(byte)
            hash = hash &* 16777619
        }
        return String(hash, radix: 16)
    }

    private static func stableUUID(_ seed: String) -> String {
        var hex = ""
        var hash: UInt32 = 2166136261
        let bytes = Array(seed.utf8)
        let source = bytes.isEmpty ? [UInt8(ascii: "x")] : bytes
        var step = 0
        while hex.count < 32 {
            hash ^= UInt32(source[step % source.count]) &+ UInt32(step * 17)
            hash = hash &* 16777619
            hex += String(format: "%08x", hash)
            step += 1
        }
        hex = String(hex.prefix(32))
        let a = hex.prefix(8)
        let b = hex.dropFirst(8).prefix(4)
        let c = hex.dropFirst(13).prefix(3)
        let d = hex.dropFirst(17).prefix(3)
        let e = hex.dropFirst(20).prefix(12)
        return "\(a)-\(b)-4\(c)-a\(d)-\(e)"
    }

    private static func uiColor(_ hex: String) -> UIColor {
        var text = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("#") { text.removeFirst() }
        if text.count == 3 {
            text = text.map { "\($0)\($0)" }.joined()
        }
        var value: UInt64 = 0
        Scanner(string: text).scanHexInt64(&value)
        return UIColor(
            red: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: 1
        )
    }

    private static func inkColor(_ hex: String, _ second: String?) -> UIColor {
        let a = luma(hex)
        let b = second.map(luma) ?? a
        return (a + b) / 2 > 155
            ? UIColor(red: 0.078, green: 0.071, blue: 0.055, alpha: 1)
            : UIColor(red: 0.957, green: 0.945, blue: 0.918, alpha: 1)
    }

    private static func luma(_ hex: String) -> Double {
        var text = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("#") { text.removeFirst() }
        if text.count == 3 { text = text.map { "\($0)\($0)" }.joined() }
        var value: UInt64 = 0
        Scanner(string: text).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF)
        let g = Double((value >> 8) & 0xFF)
        let b = Double(value & 0xFF)
        return (r * 299 + g * 587 + b * 114) / 1000
    }
}
