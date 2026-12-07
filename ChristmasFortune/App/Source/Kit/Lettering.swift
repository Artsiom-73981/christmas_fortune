import UIKit

/// Display lettering for win callouts: gradient face, bevel rim, heavy outline.
enum Lettering {
    enum Look {
        case gold, fire, emerald, royal, rainbow

        fileprivate var face: [UIColor] {
            switch self {
            case .gold: return [rgb(0xFFF7C8), rgb(0xFFD84A), rgb(0xF59A1A), rgb(0xB85400)]
            case .fire: return [rgb(0xFFF2A8), rgb(0xFFB321), rgb(0xFF4B12), rgb(0x9E0010)]
            case .emerald: return [rgb(0xEAFFE2), rgb(0x86F56E), rgb(0x1FA544), rgb(0x0B4F22)]
            case .royal: return [rgb(0xFFE9FF), rgb(0xE38BFF), rgb(0x9B33E3), rgb(0x45068C)]
            case .rainbow: return [rgb(0xFF4D4D), rgb(0xFFB230), rgb(0xFFF05A), rgb(0x5CF07A), rgb(0x4CC9FF), rgb(0xC77DFF)]
            }
        }

        fileprivate var rim: UIColor {
            switch self {
            case .gold: return rgb(0xFFF0B0)
            case .fire: return rgb(0xFFD58A)
            case .emerald: return rgb(0xD9FFC8)
            case .royal: return rgb(0xFFD6FF)
            case .rainbow: return .white
            }
        }

        var glow: UIColor { face[1] }
    }

    private static func rgb(_ hex: UInt32) -> UIColor {
        UIColor(red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }

    static func image(_ text: String, size: CGFloat, look: Look, maxWidth: CGFloat) -> UIImage {
        var font = Palette.font(size, .black)
        var measured = (text as NSString).size(withAttributes: [.font: font])
        if measured.width > maxWidth * 0.86 {
            font = Palette.font(size * maxWidth * 0.86 / measured.width, .black)
            measured = (text as NSString).size(withAttributes: [.font: font])
        }
        let pad = font.pointSize * 0.28
        let canvas = CGSize(width: ceil(measured.width + pad * 2), height: ceil(measured.height + pad * 2))
        let origin = CGPoint(x: pad, y: pad)
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false

        let face = UIGraphicsImageRenderer(size: canvas, format: format).image { ctx in
            (text as NSString).draw(at: origin, withAttributes: [.font: font, .foregroundColor: UIColor.white])
            let cg = ctx.cgContext
            cg.setBlendMode(.sourceIn)
            let colors = look.face.map(\.cgColor) as CFArray
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: nil)!
            if look == .rainbow {
                cg.drawLinearGradient(gradient, start: CGPoint(x: pad, y: 0), end: CGPoint(x: canvas.width - pad, y: 0), options: [])
            } else {
                cg.drawLinearGradient(gradient, start: CGPoint(x: 0, y: pad), end: CGPoint(x: 0, y: canvas.height - pad), options: [])
            }
            cg.setBlendMode(.sourceAtop)
            let gloss = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                   colors: [UIColor(white: 1, alpha: 0.55).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray,
                                   locations: nil)!
            cg.drawLinearGradient(gloss, start: CGPoint(x: 0, y: pad), end: CGPoint(x: 0, y: canvas.height * 0.52), options: [])
        }

        return UIGraphicsImageRenderer(size: canvas, format: format).image { ctx in
            let cg = ctx.cgContext
            cg.saveGState()
            cg.setShadow(offset: CGSize(width: 0, height: font.pointSize * 0.07), blur: font.pointSize * 0.16,
                         color: UIColor.black.withAlphaComponent(0.85).cgColor)
            (text as NSString).draw(at: origin, withAttributes: [.font: font, .strokeColor: Palette.ink, .strokeWidth: 26])
            cg.restoreGState()
            (text as NSString).draw(at: origin, withAttributes: [.font: font, .strokeColor: look.rim, .strokeWidth: 9])
            face.draw(at: .zero)
        }
    }
}

/// A short, non-blocking callout that punches in over the play area and fades away.
enum Shout {
    static func show(_ text: String, look: Lettering.Look = .gold, in host: UIView, at point: CGPoint? = nil,
                     size: CGFloat = 46, hold: Double = 0.85, spin: CGFloat = -0.14) {
        let picture = Lettering.image(text, size: size, look: look, maxWidth: host.bounds.width)
        let view = UIImageView(image: picture)
        view.isUserInteractionEnabled = false
        view.sizeToFit()
        view.center = point ?? CGPoint(x: host.bounds.midX, y: host.bounds.midY * 0.9)
        host.addSubview(view)

        let shine = CAGradientLayer()
        shine.frame = view.bounds
        shine.startPoint = CGPoint(x: 0, y: 0.3)
        shine.endPoint = CGPoint(x: 1, y: 0.7)
        shine.colors = [UIColor(white: 1, alpha: 0).cgColor, UIColor(white: 1, alpha: 0.85).cgColor, UIColor(white: 1, alpha: 0).cgColor]
        shine.locations = [-0.3, -0.15, 0]
        let cutout = CALayer()
        cutout.frame = view.bounds
        cutout.contents = picture.cgImage
        shine.mask = cutout
        view.layer.addSublayer(shine)

        sparkle(around: view.center, width: view.bounds.width, color: look.glow, in: host)

        view.alpha = 0
        view.transform = CGAffineTransform(scaleX: 2.3, y: 2.3).rotated(by: spin)
        UIView.animate(withDuration: 0.42, delay: 0, usingSpringWithDamping: 0.55, initialSpringVelocity: 0.9, options: []) {
            view.alpha = 1
            view.transform = .identity
        }
        let sweep = CABasicAnimation(keyPath: Lingo.unmask(Prop.keyLocations))
        sweep.fromValue = [-0.3, -0.15, 0]
        sweep.toValue = [1, 1.15, 1.3]
        sweep.beginTime = CACurrentMediaTime() + 0.3
        sweep.duration = 0.6
        sweep.fillMode = .forwards
        sweep.isRemovedOnCompletion = false
        shine.add(sweep, forKey: nil)

        UIView.animate(withDuration: 0.28, delay: 0.42 + hold, options: [.curveEaseIn]) {
            view.alpha = 0
            view.transform = CGAffineTransform(scaleX: 1.25, y: 1.25)
        } completion: { _ in
            view.removeFromSuperview()
        }
    }

    static func sparkle(around center: CGPoint, width: CGFloat, color: UIColor, in host: UIView, amount: Float = 70) {
        let burst = CAEmitterLayer()
        burst.emitterPosition = center
        burst.emitterShape = .line
        burst.emitterSize = CGSize(width: width * 0.7, height: 1)
        let cell = CAEmitterCell()
        cell.contents = dot.cgImage
        cell.birthRate = amount
        cell.lifetime = 1.1
        cell.lifetimeRange = 0.4
        cell.velocity = 220
        cell.velocityRange = 120
        cell.emissionRange = .pi * 2
        cell.yAcceleration = 240
        cell.scale = 0.5
        cell.scaleRange = 0.3
        cell.scaleSpeed = -0.35
        cell.alphaSpeed = -0.8
        cell.color = color.cgColor
        burst.emitterCells = [cell]
        host.layer.addSublayer(burst)
        after(0.16) { burst.birthRate = 0 }
        after(1.8) { burst.removeFromSuperlayer() }
    }

    private static let dot: UIImage = UIGraphicsImageRenderer(size: CGSize(width: 18, height: 18)).image { ctx in
        let colors = [UIColor.white.cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray
        let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.15, 1])!
        ctx.cgContext.drawRadialGradient(gradient, startCenter: CGPoint(x: 9, y: 9), startRadius: 0,
                                         endCenter: CGPoint(x: 9, y: 9), endRadius: 9, options: [])
    }
}
