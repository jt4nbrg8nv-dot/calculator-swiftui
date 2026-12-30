import SwiftUI

@main
struct CalculatorApp: App {
    var body: some Scene {
        WindowGroup {
            CalculatorView()
        }
    }
}

struct CalculatorView: View {
    @State private var display = "0"
    @State private var storedValue: Double?
    @State private var pendingOp: PendingOp?
    @State private var startsNewNumber = true

    // 前四行每行 4 个键；最后一行单独排版，让 0 占两格
    private let topRows: [[String]] = [
        ["AC", "±", "%", "÷"],
        ["7", "8", "9", "×"],
        ["4", "5", "6", "−"],
        ["1", "2", "3", "+"]
    ]

    var body: some View {
        ZStack {
            Color(red: 0.08, green: 0.09, blue: 0.12).ignoresSafeArea()

            VStack(spacing: 14) {
                Spacer(minLength: 8)

                Text(display)
                    .font(.system(size: 72, weight: .light, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.35)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.horizontal, 6)
                    .accessibilityLabel("显示 \(display)")

                VStack(spacing: 12) {
                    ForEach(topRows, id: \.self) { row in
                        HStack(spacing: 12) {
                            ForEach(row, id: \.self) { title in
                                calculatorButton(title)
                            }
                        }
                        .frame(maxHeight: .infinity)
                    }

                    // 最后一行：0 占两格，. 和 = 各占一格
                    HStack(spacing: 12) {
                        calculatorButton("0")
                        HStack(spacing: 12) {
                            calculatorButton(".")
                            calculatorButton("=")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .frame(maxHeight: .infinity)
                }
            }
            .padding(18)
        }
        .preferredColorScheme(.dark)
    }

    private func calculatorButton(_ title: String) -> some View {
        let isOperator = ["÷", "×", "−", "+", "="].contains(title)
        let isUtility = ["AC", "±", "%"].contains(title)

        return Button {
            tap(title)
        } label: {
            Text(title)
                .font(.system(size: 26, weight: .medium, design: .rounded))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    isOperator ? Color.orange : (isUtility ? Color.gray.opacity(0.45) : Color.white.opacity(0.12)),
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spokenName(title))
    }

    private func spokenName(_ title: String) -> String {
        switch title {
        case "AC": return "全部清除"
        case "±": return "正负号"
        case "%": return "百分号"
        case "÷": return "除"
        case "×": return "乘"
        case "−": return "减"
        case "+": return "加"
        case "=": return "等于"
        case ".": return "小数点"
        default: return title
        }
    }

    private func tap(_ key: String) {
        switch key {
        case "AC":
            display = "0"
            storedValue = nil
            pendingOp = nil
            startsNewNumber = true

        case "±":
            if display != "0" {
                display = display.hasPrefix("-") ? String(display.dropFirst()) : "-" + display
            }

        case "%":
            if let value = Double(display) {
                display = formatted(value / 100)
            }

        case ".":
            if startsNewNumber {
                display = "0."
                startsNewNumber = false
            } else if !display.contains(".") {
                display += "."
            }

        case "+", "−", "×", "÷":
            // 连续运算：先把上一步算出来，而不是直接用新数字覆盖掉
            if let op = pendingOp, let lhs = storedValue, !startsNewNumber, let rhs = Double(display) {
                guard let result = op.apply(lhs, rhs) else {
                    showError()
                    return
                }
                display = formatted(result)
                storedValue = result
            } else {
                storedValue = Double(display)
            }
            pendingOp = PendingOp(symbol: key)
            startsNewNumber = true

        case "=":
            guard let op = pendingOp, let lhs = storedValue, let rhs = Double(display) else { return }
            if let result = op.apply(lhs, rhs) {
                display = formatted(result)
            } else {
                display = "Error"
            }
            storedValue = nil
            pendingOp = nil
            startsNewNumber = true

        default:
            if startsNewNumber || display == "0" {
                display = key
                startsNewNumber = false
            } else if digitCount(display) < 14 {
                display += key
            }
        }
    }

    private func showError() {
        display = "Error"
        storedValue = nil
        pendingOp = nil
        startsNewNumber = true
    }

    private func digitCount(_ text: String) -> Int {
        text.filter { $0.isNumber }.count
    }

    private func formatted(_ value: Double) -> String {
        guard value.isFinite else { return "Error" }
        if value == 0 { return "0" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 8
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "0"
    }

    private struct PendingOp {
        let symbol: String

        /// 返回 nil 表示运算非法（目前只有除以 0）
        func apply(_ lhs: Double, _ rhs: Double) -> Double? {
            switch symbol {
            case "+": return lhs + rhs
            case "−": return lhs - rhs
            case "×": return lhs * rhs
            case "÷": return rhs == 0 ? nil : lhs / rhs
            default: return nil
            }
        }
    }
}
