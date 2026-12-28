import SwiftUI

extension Color {
    init(rgb: Int) {
        self.init(red: Double(rgb >> 16 & 255) / 255, green: Double(rgb >> 8 & 255) / 255,
                  blue: Double(rgb & 255) / 255)
    }
}

struct Companion: Identifiable, Hashable {
    let id: String
    let name: String
    private let paper: Int
    private let tint: Int

    private init(_ id: String, _ name: String, _ paper: Int, _ tint: Int) {
        self.id = id
        self.name = name
        self.paper = paper
        self.tint = tint
    }

    static let all: [Companion] = [
        .init("tomato", "番茄仔", 0xFFF7EB, 0xEB5242),
        .init("bunny", "奶油兔", 0xFFEEF2, 0xCF5079),
        .init("frog", "芽芽蛙", 0xEDF8E7, 0x398453),
        .init("cat", "橘子喵", 0xFFF3D8, 0xCF641E),
        .init("whale", "泡泡鲸", 0xE9F5FF, 0x317DB6),
        .init("bear", "抹茶熊", 0xF4F3DF, 0x467A69),
        .init("chick", "蛋黄啾", 0xFFF8D8, 0xC26A12),
        .init("panda", "糯米团", 0xEFF5EA, 0x4C7561),
        .init("berry", "草莓酱", 0xFFEFF1, 0xD04461),
        .init("penguin", "冰拿铁", 0xEEF0FA, 0x51618B),
        .init("peach", "水蜜桃", 0xFFF0E6, 0xCB5E43),
        .init("moon", "晚安星", 0xF4EEFF, 0x825DBC),
        .init("dog", "饼干汪", 0xFFF4E5, 0xA46138),
        .init("seal", "薄荷糖", 0xE3F7F4, 0x237E79),
        .init("pudding", "焦糖冻", 0xFFF5DA, 0xBA682A)
    ]

    static func find(_ id: String) -> Companion {
        all.first { $0.id == id } ?? all[0]
    }

    var image: Image { Image("Buddy-" + id) }
    var background: Color { Color(rgb: paper) }
    var accent: Color { Color(rgb: tint) }
    var ink: Color { Color(rgb: 0x3C2C27) }
    var secondary: Color { ink.opacity(0.68) }
    var track: Color { ink.opacity(0.075) }
    var card: Color { .white.opacity(0.8) }
}

struct Buddy: View {
    let skin: Companion
    var body: some View {
        skin.image.resizable().scaledToFit().accessibilityLabel(skin.name)
    }
}
