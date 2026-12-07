import UIKit

struct AutoPlan {
    /// nil means spin until stopped.
    var spins: Int? = 25
    var stopOnAnyWin = false
    var stopOnBig = true
    /// Single-win target as a multiple of the bet; 0 disables it.
    var winTimes: UInt64 = 0
    /// Loss limit as a multiple of the bet; 0 disables it.
    var lossTimes: UInt64 = 20

    static var last = AutoPlan()
    static let spinChoices: [Int?] = [10, 25, 50, 100, nil]
    static let winChoices: [UInt64] = [0, 10, 25, 50]
    static let lossChoices: [UInt64] = [0, 20, 50, 100]
}

/// Modal picker for the auto-spin plan (10/25/50/100/∞ + stop on win / big win / loss limit).
final class AutoSpinDialog {
    private let dialog = Dialog(title: Lingo.line(Ph.autoTitle), width: 348)
    private var plan = AutoPlan.last
    private var spinChips = [PillButton]()
    private var winChips = [PillButton]()
    private var lossChips = [PillButton]()
    private let anyToggle = PillButton(String(), size: 14)
    private let bigToggle = PillButton(String(), size: 14)

    init(start: @escaping (AutoPlan) -> Void) {
        let column = dialog.column
        column.spacing = 8

        column.addArrangedSubview(caption(Ph.autoSpins))
        column.addArrangedSubview(chipRow(AutoPlan.spinChoices.map { $0.map(String.init) ?? Lingo.line(Ph.autoEndless) },
                                          into: &spinChips) { [unowned self] index in
            plan.spins = AutoPlan.spinChoices[index]
        })

        let anyRow = UIStackView()
        anyRow.axis = .horizontal
        anyRow.alignment = .center
        anyRow.spacing = 8
        anyRow.addArrangedSubview(Ink.make(Lingo.line(Ph.autoAny), 14, Palette.cream, weight: .bold, align: .left))
        anyToggle.widthAnchor.constraint(equalToConstant: 72).isActive = true
        anyToggle.heightAnchor.constraint(equalToConstant: 34).isActive = true
        anyToggle.onTap = { [unowned self] in
            plan.stopOnAnyWin.toggle()
            render()
        }
        anyRow.addArrangedSubview(anyToggle)
        column.addArrangedSubview(anyRow)

        let bigRow = UIStackView()
        bigRow.axis = .horizontal
        bigRow.alignment = .center
        bigRow.spacing = 8
        bigRow.addArrangedSubview(Ink.make(Lingo.line(Ph.autoBig), 14, Palette.cream, weight: .bold, align: .left))
        bigToggle.widthAnchor.constraint(equalToConstant: 72).isActive = true
        bigToggle.heightAnchor.constraint(equalToConstant: 34).isActive = true
        bigToggle.onTap = { [unowned self] in
            plan.stopOnBig.toggle()
            render()
        }
        bigRow.addArrangedSubview(bigToggle)
        column.addArrangedSubview(bigRow)

        column.addArrangedSubview(caption(Ph.autoWinLimit))
        column.addArrangedSubview(chipRow(AutoPlan.winChoices.map { $0 == 0 ? Lingo.line(Ph.autoLimitOff) : Lingo.put(Ph.autoLimitX, String($0)) },
                                          into: &winChips) { [unowned self] index in
            plan.winTimes = AutoPlan.winChoices[index]
        })

        column.addArrangedSubview(caption(Ph.autoLoss))
        column.addArrangedSubview(chipRow(AutoPlan.lossChoices.map { $0 == 0 ? Lingo.line(Ph.autoLimitOff) : Lingo.put(Ph.autoLimitX, String($0)) },
                                          into: &lossChips) { [unowned self] index in
            plan.lossTimes = AutoPlan.lossChoices[index]
        })

        column.setCustomSpacing(12, after: column.arrangedSubviews.last!)
        dialog.button(Lingo.line(Ph.autoStart)) { [self] in
            AutoPlan.last = plan
            start(plan)
        }
        dialog.button(Lingo.line(Ph.btnCancel), style: .purple)
        render()
    }

    func show(in host: UIView) {
        dialog.show(in: host) { [self] in _ = self }
    }

    private func caption(_ id: UInt16) -> UILabel {
        Ink.make(Lingo.line(id), 14, Palette.gold, weight: .heavy, align: .left)
    }

    private func chipRow(_ titles: [String], into store: inout [PillButton], pick: @escaping (Int) -> Void) -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 6
        row.distribution = .fillEqually
        for (index, title) in titles.enumerated() {
            let chip = PillButton(title, size: 13)
            chip.heightAnchor.constraint(equalToConstant: 34).isActive = true
            chip.onTap = { [unowned self] in
                pick(index)
                render()
            }
            store.append(chip)
            row.addArrangedSubview(chip)
        }
        return row
    }

    private func render() {
        let idle = UIColor(white: 0.22, alpha: 1)
        for (index, chip) in spinChips.enumerated() {
            chip.tint(AutoPlan.spinChoices[index] == plan.spins ? Palette.ruby : idle)
        }
        for (index, chip) in winChips.enumerated() {
            chip.tint(AutoPlan.winChoices[index] == plan.winTimes ? Palette.ruby : idle)
        }
        for (index, chip) in lossChips.enumerated() {
            chip.tint(AutoPlan.lossChoices[index] == plan.lossTimes ? Palette.ruby : idle)
        }
        let anyOn = plan.stopOnAnyWin
        anyToggle.retitle(Lingo.line(anyOn ? Ph.settingsOn : Ph.settingsOff), size: 14, color: anyOn ? Palette.gold : Palette.mist)
        anyToggle.tint(anyOn ? Palette.ruby : idle)

        let bigOn = plan.stopOnBig
        bigToggle.retitle(Lingo.line(bigOn ? Ph.settingsOn : Ph.settingsOff), size: 14, color: bigOn ? Palette.gold : Palette.mist)
        bigToggle.tint(bigOn ? Palette.ruby : idle)
    }
}
