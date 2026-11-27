import UIKit

/// Minimal on-device 4:5 card: type letters plus localized title and quote.
/// Replace with the 16 approved master images when they are ready.
enum CardRenderer {
    static func render(typeID: String, title: String, text: String, context: String) -> UIImage {
        let size = CGSize(width: 1080, height: 1350)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            UIColor(red: 0.06, green: 0.07, blue: 0.12, alpha: 1).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))

            UIColor.systemYellow.setFill()
            ctx.fill(CGRect(x: 108, y: 108, width: 120, height: 8))

            draw(context, in: CGRect(x: 108, y: 150, width: 864, height: 60),
                 font: .systemFont(ofSize: 36, weight: .semibold), color: .lightGray)
            draw(typeID, in: CGRect(x: 108, y: 230, width: 864, height: 260),
                 font: .systemFont(ofSize: 180, weight: .black), color: .white)
            draw(title, in: CGRect(x: 108, y: 540, width: 864, height: 140),
                 font: .boldSystemFont(ofSize: 56), color: .systemYellow)
            draw(text, in: CGRect(x: 108, y: 710, width: 864, height: 420),
                 font: .systemFont(ofSize: 42), color: .white)
            draw("fast mbti", in: CGRect(x: 108, y: 1240, width: 864, height: 50),
                 font: .systemFont(ofSize: 30, weight: .medium), color: .lightGray)
        }
    }

    private static func draw(_ string: String, in rect: CGRect, font: UIFont, color: UIColor) {
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byWordWrapping
        (string as NSString).draw(in: rect, withAttributes: [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: style
        ])
    }
}
