import UIKit

struct YuleAutoPreset {
    var count: Int = 25
    var stopOnFeature: Bool = true
    var singleWinCap: UInt64 = 0
    var lossCap: UInt64 = 0
}

final class YuleAutoPlanner {

    private(set) var remaining = 0
    private var config = YuleAutoPreset()
    private var startCoins: UInt64 = 0

    var isRunning: Bool { remaining > 0 }

    func start(_ cfg: YuleAutoPreset, currentCoins: UInt64) {
        config = cfg
        remaining = cfg.count
        startCoins = currentCoins
    }

    func stop() {
        remaining = 0
    }

    func advance(after result: SpinFrame, currentCoins: UInt64) -> Bool {
        guard remaining > 0 else { return false }
        remaining -= 1
        if config.stopOnFeature, result.feature != Feature.none {
            remaining = 0
            return false
        }
        if config.singleWinCap > 0, result.total >= config.singleWinCap {
            remaining = 0
            return false
        }
        if config.lossCap > 0, startCoins > currentCoins, (startCoins - currentCoins) >= config.lossCap {
            remaining = 0
            return false
        }
        return remaining > 0
    }
}

@objc(YuleAutoSpinModalView)
final class YuleAutoModal: UIView {
    private let card = Card(tint: Palette.plum, border: Palette.frost, radius: 22)
    private var countBtns: [SolsticePillControl] = []
    private var winBtns: [SolsticePillControl] = []
    private var lossBtns: [SolsticePillControl] = []
    private let featBtn = SolsticePillControl(TextVault.line(Ph.optOn), size: 14, tint: Palette.green)

    private let counts = [10, 25, 50, 100]
    private let winMults: [UInt64] = [0, 10, 25, 50]
    private let lossMults: [UInt64] = [0, 10, 25, 50]

    private var selectedCount = 25
    private var stopOnFeature = true
    private var selectedWinIdx = 0
    private var selectedLossIdx = 0
    private let baseBet: UInt64
    private let onStart: (YuleAutoPreset) -> Void

    init(onStart: @escaping (YuleAutoPreset) -> Void) {
        self.onStart = onStart
        baseBet = max(100, Bank.hub().bet)
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.76)

        card.translatesAutoresizingMaskIntoConstraints = false
        addSubview(card)

        let title = Ink.goldLabel(TextVault.line(Ph.autoTitle), 25)
        let sub = Ink.make(TextVault.line(Ph.autoSub), 13, Palette.cream, weight: .semibold, lines: 2)

        let countLbl = Ink.make(TextVault.line(Ph.autoCountLabel), 13, Palette.gold, weight: .heavy, align: .left)
        let countRow = UIStackView()
        countRow.axis = .horizontal
        countRow.distribution = .fillEqually
        countRow.spacing = 6
        for c in counts {
            let b = SolsticePillControl(String(c), size: 15, tint: Palette.wine).sized(nil, 40)
            b.onTap = { [weak self] in
                self?.selectedCount = c
                self?.refresh()
            }
            countBtns.append(b)
            countRow.addArrangedSubview(b)
        }

        let featRow = UIStackView()
        featRow.axis = .horizontal
        featRow.alignment = .center
        let featLbl = Ink.make(TextVault.line(Ph.autoStopFeature), 14, Palette.cream, weight: .bold, align: .left)
        featBtn.sized(74, 34)
        featBtn.onTap = { [weak self] in
            guard let self else { return }
            self.stopOnFeature.toggle()
            self.refresh()
        }
        featRow.addArrangedSubview(featLbl)
        featRow.addArrangedSubview(featBtn)

        let winLbl = Ink.make(TextVault.line(Ph.autoStopSingleWin), 13, Palette.gold, weight: .heavy, align: .left)
        let winRow = UIStackView()
        winRow.axis = .horizontal
        winRow.distribution = .fillEqually
        winRow.spacing = 6
        for (idx, m) in winMults.enumerated() {
            let titleText = m == 0 ? TextVault.line(Ph.autoNoLimit) : TextVault.compact(baseBet * m)
            let b = SolsticePillControl(titleText, size: 12, tint: Palette.plum).sized(nil, 36)
            b.onTap = { [weak self] in
                self?.selectedWinIdx = idx
                self?.refresh()
            }
            winBtns.append(b)
            winRow.addArrangedSubview(b)
        }

        let lossLbl = Ink.make(TextVault.line(Ph.autoStopLoss), 13, Palette.gold, weight: .heavy, align: .left)
        let lossRow = UIStackView()
        lossRow.axis = .horizontal
        lossRow.distribution = .fillEqually
        lossRow.spacing = 6
        for (idx, m) in lossMults.enumerated() {
            let titleText = m == 0 ? TextVault.line(Ph.autoNoLimit) : TextVault.compact(baseBet * m)
            let b = SolsticePillControl(titleText, size: 12, tint: Palette.plum).sized(nil, 36)
            b.onTap = { [weak self] in
                self?.selectedLossIdx = idx
                self?.refresh()
            }
            lossBtns.append(b)
            lossRow.addArrangedSubview(b)
        }

        let startBtn = SolsticePillControl(TextVault.line(Ph.autoStartBtn), size: 18, tint: Palette.green).sized(nil, 48)
        startBtn.onTap = { [weak self] in self?.confirm() }

        let cancelBtn = FrostArtControl(TextVault.image(Prop.artPlaquePurple), title: TextVault.line(Ph.btnCancel), size: 15).sized(nil, 42)
        cancelBtn.onTap = { [weak self] in self?.removeFromSuperview() }

        let col = UIStackView(arrangedSubviews: [
            title, sub, countLbl, countRow, featRow, winLbl, winRow, lossLbl, lossRow, startBtn, cancelBtn,
        ])
        col.axis = .vertical
        col.spacing = 10
        col.cover(card, margin: 18)

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.90),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 375),
        ])
        refresh()
    }

    required init?(coder: NSCoder) { nil }

    private func refresh() {
        for (i, c) in counts.enumerated() {
            countBtns[i].tint(c == selectedCount ? Palette.green : Palette.plum)
        }
        featBtn.retitle(TextVault.line(stopOnFeature ? Ph.optOn : Ph.optOff), size: 14, color: Palette.gold)
        featBtn.tint(stopOnFeature ? Palette.green : Palette.wine)
        for i in winBtns.indices {
            winBtns[i].tint(i == selectedWinIdx ? Palette.green : Palette.plum)
        }
        for i in lossBtns.indices {
            lossBtns[i].tint(i == selectedLossIdx ? Palette.green : Palette.plum)
        }
    }

    private func confirm() {
        let cfg = YuleAutoPreset(
            count: selectedCount,
            stopOnFeature: stopOnFeature,
            singleWinCap: baseBet * winMults[selectedWinIdx],
            lossCap: baseBet * lossMults[selectedLossIdx]
        )
        removeFromSuperview()
        onStart(cfg)
    }

    func present(in host: UIView) {
        frame = host.bounds
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.addSubview(self)
        card.pop(0.75)
    }
}
