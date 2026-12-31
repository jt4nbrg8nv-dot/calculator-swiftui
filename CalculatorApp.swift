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
    @State private var tokens: [String] = []
    @State private var resultText = "0"
    @State private var justEvaluated = false
    @State private var degreeMode = true

    private var expression: String { tokens.joined() }

    private let functionKeys: [[String]] = [
        ["DEG", "(", ")", "⌫"],
        ["sin", "cos", "tan", "ln"],
        ["log", "√", "x²", "xʸ"],
        ["π", "e", "x⁻¹", "n!"]
    ]

    private let numberKeys: [[String]] = [
        ["AC", "±", "%", "÷"],
        ["7", "8", "9", "×"],
        ["4", "5", "6", "−"],
        ["1", "2", "3", "+"]
    ]

    var body: some View {
        ZStack {
            Color(red: 0.08, green: 0.09, blue: 0.12).ignoresSafeArea()

            VStack(spacing: 10) {
                displayArea

                VStack(spacing: 8) {
                    ForEach(functionKeys, id: \.self) { row in
                        HStack(spacing: 8) {
                            ForEach(row, id: \.self) { key in
                                keyButton(key)
                            }
                        }
                        .frame(maxHeight: .infinity)
                    }
                }

                VStack(spacing: 8) {
                    ForEach(numberKeys, id: \.self) { row in
                        HStack(spacing: 8) {
                            ForEach(row, id: \.self) { key in
                                keyButton(key)
                            }
                        }
                        .frame(maxHeight: .infinity)
                    }

                    HStack(spacing: 8) {
                        keyButton("0")
                        HStack(spacing: 8) {
                            keyButton(".")
                            keyButton("=")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .frame(maxHeight: .infinity)
                }
            }
            .padding(14)
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - 显示屏

    private var displayArea: some View {
        VStack(alignment: .trailing, spacing: 6) {
            Text(expression.isEmpty ? " " : expression)
                .font(.system(size: 20, weight: .regular, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, alignment: .trailing)

            Text(shownValue.isEmpty ? " " : shownValue)
                .font(.system(size: 52, weight: .light, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.35)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 8)
        .frame(maxHeight: 150)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("显示 \(shownValue)")
    }

    private var shownValue: String {
        if justEvaluated { return resultText }
        if tokens.isEmpty { return "0" }
        if let value = Evaluator(expression, degreeMode: degreeMode).evaluate() {
            return format(value)
        }
        return ""
    }

    // MARK: - 按键

    private func keyButton(_ key: String) -> some View {
        let style = styleOf(key)
        let title = key == "DEG" ? (degreeMode ? "DEG" : "RAD") : key

        return Button {
            press(key)
        } label: {
            Text(title)
                .font(.system(size: fontSizeOf(style), weight: .medium, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    colorOf(style),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spokenName(key))
    }

    private func press(_ key: String) {
        switch key {
        case "AC":
            tokens = []
            resultText = "0"
            justEvaluated = false

        case "DEG":
            degreeMode.toggle()

        case "⌫":
            if justEvaluated {
                justEvaluated = false
                tokens = []
                resultText = "0"
            } else if !tokens.isEmpty {
                tokens.removeLast()
            }

        case "=":
            evaluateNow()

        case "±":
            justEvaluated = false
            if tokens.first == "-" {
                tokens.removeFirst()
            } else {
                tokens.insert("-", at: 0)
            }

        default:
            appendToken(key)
        }
    }

    private func appendToken(_ key: String) {
        if justEvaluated {
            justEvaluated = false
            if isBinaryOperator(key) {
                tokens = [resultText]
            } else {
                tokens = []
            }
        }

        if key == "." {
            if let last = tokens.last, last.last?.isNumber == true {
                if !last.contains(".") { tokens.append(".") }
            } else {
                tokens.append("0.")
            }
            return
        }

        let map: [String: String] = [
            "sin": "sin(", "cos": "cos(", "tan": "tan(",
            "ln": "ln(", "log": "log(",
            "√": "√(", "x²": "²", "xʸ": "^",
            "x⁻¹": "⁻¹", "n!": "!", "π": "π", "e": "e"
        ]
        tokens.append(map[key] ?? key)
    }

    private func evaluateNow() {
        guard !tokens.isEmpty else { return }
        if let value = Evaluator(expression, degreeMode: degreeMode).evaluate() {
            resultText = format(value)
        } else {
            resultText = "Error"
        }
        justEvaluated = true
    }

    private func isBinaryOperator(_ key: String) -> Bool {
        ["÷", "×", "−", "+"].contains(key)
    }

    private func format(_ value: Double) -> String {
        guard value.isFinite else { return "Error" }
        if value == 0 { return "0" }

        let magnitude = abs(value)
        if magnitude >= 1e12 || magnitude < 1e-9 {
            return String(format: "%.6e", value)
        }

        var text = String(format: "%.10f", value)
        if text.contains(".") {
            while text.hasSuffix("0") { text.removeLast() }
            if text.hasSuffix(".") { text.removeLast() }
        }
        return text
    }

    private func spokenName(_ key: String) -> String {
        switch key {
        case "AC": return "全部清除"
        case "⌫": return "退格"
        case "±": return "正负号"
        case "%": return "百分号"
        case "÷": return "除"
        case "×": return "乘"
        case "−": return "减"
        case "+": return "加"
        case "=": return "等于"
        case ".": return "小数点"
        case "sin": return "正弦"
        case "cos": return "余弦"
        case "tan": return "正切"
        case "ln": return "自然对数"
        case "log": return "常用对数"
        case "√": return "平方根"
        case "x²": return "平方"
        case "xʸ": return "幂"
        case "x⁻¹": return "倒数"
        case "n!": return "阶乘"
        case "π": return "圆周率"
        case "e": return "自然常数"
        case "DEG": return "角度单位切换"
        default: return key
        }
    }

    // MARK: - 配色

    private enum KeyStyle {
        case digit, op, function, action, mode
    }

    private func styleOf(_ key: String) -> KeyStyle {
        if key == "DEG" { return .mode }
        if ["÷", "×", "−", "+", "="].contains(key) { return .op }
        if ["AC", "⌫"].contains(key) { return .action }
        if ["sin", "cos", "tan", "ln", "log", "√", "x²", "xʸ", "x⁻¹", "n!", "(", ")", "π", "e"].contains(key) {
            return .function
        }
        return .digit
    }

    private func colorOf(_ style: KeyStyle) -> Color {
        switch style {
        case .op: return Color.orange
        case .action: return Color.gray.opacity(0.45)
        case .function: return Color.white.opacity(0.20)
        case .mode: return degreeMode ? Color.green.opacity(0.65) : Color.indigo.opacity(0.75)
        case .digit: return Color.white.opacity(0.12)
        }
    }

    private func fontSizeOf(_ style: KeyStyle) -> CGFloat {
        switch style {
        case .op: return 26
        case .digit: return 24
        case .mode: return 14
        default: return 16
        }
    }

    // MARK: - 表达式求值

    private struct MathError: Error {}

    private struct Evaluator {
        private var chars: [Character]
        private var pos = 0
        private let degreeMode: Bool

        init(_ expression: String, degreeMode: Bool) {
            var text = expression
            text = text.replacingOccurrences(of: "×", with: "*")
            text = text.replacingOccurrences(of: "÷", with: "/")
            text = text.replacingOccurrences(of: "−", with: "-")
            self.chars = Array(text)
            self.degreeMode = degreeMode
        }

        func evaluate() -> Double? {
            var copy = self
            guard let value = try? copy.run(), value.isFinite else { return nil }
            return value
        }

        // MARK: 入口

        private mutating func run() throws -> Double {
            let value = try parseExpression()
            skipSpaces()
            if pos < chars.count { throw MathError() }
            return value
        }

        // MARK: 加减

        private mutating func parseExpression() throws -> Double {
            var value = try parseTerm()
            while true {
                skipSpaces()
                if match("+") {
                    value += try parseTerm()
                } else if match("-") {
                    value -= try parseTerm()
                } else {
                    break
                }
            }
            return value
        }

        // MARK: 乘除（含隐式乘法）

        private mutating func parseTerm() throws -> Double {
            var value = try parseUnary()
            while true {
                skipSpaces()
                if match("*") {
                    value *= try parseUnary()
                } else if match("/") {
                    let divisor = try parseUnary()
                    if divisor == 0 { throw MathError() }
                    value /= divisor
                } else if startsPrimary() {
                    value *= try parseUnary()
                } else {
                    break
                }
            }
            return value
        }

        // MARK: 正负号

        private mutating func parseUnary() throws -> Double {
            skipSpaces()
            if match("-") { return -(try parseUnary()) }
            if match("+") { return try parseUnary() }
            return try parsePower()
        }

        // MARK: 幂

        private mutating func parsePower() throws -> Double {
            let base = try parsePostfix()
            skipSpaces()
            if match("^") {
                let exponent = try parseUnary()
                return pow(base, exponent)
            }
            return base
        }

        // MARK: 后缀运算

        private mutating func parsePostfix() throws -> Double {
            var value = try parsePrimary()
            while true {
                skipSpaces()
                if match("²") {
                    value *= value
                } else if match("⁻¹") {
                    if value == 0 { throw MathError() }
                    value = 1 / value
                } else if match("!") {
                    value = try factorialOf(value)
                } else if match("%") {
                    value /= 100
                } else {
                    break
                }
            }
            return value
        }

        // MARK: 基础单元

        private mutating func parsePrimary() throws -> Double {
            skipSpaces()
            guard pos < chars.count else { throw MathError() }
            let current = chars[pos]

            if current == "(" {
                pos += 1
                let value = try parseExpression()
                skipSpaces()
                guard match(")") else { throw MathError() }
                return value
            }

            if current == "π" {
                pos += 1
                return Double.pi
            }

            if current == "√" {
                pos += 1
                let value: Double
                if match("(") {
                    value = try parseExpression()
                    skipSpaces()
                    guard match(")") else { throw MathError() }
                } else {
                    value = try parseUnary()
                }
                if value < 0 { throw MathError() }
                return sqrt(value)
            }

            if current.isNumber || current == "." {
                return try parseNumber()
            }

            if current.isLetter {
                return try parseIdentifier()
            }

            throw MathError()
        }

        private mutating func parseNumber() throws -> Double {
            var text = ""
            var seenDot = false
            while pos < chars.count {
                let c = chars[pos]
                if c.isNumber {
                    text.append(c)
                    pos += 1
                } else if c == "." && !seenDot {
                    seenDot = true
                    text.append(c)
                    pos += 1
                } else {
                    break
                }
            }
            guard let value = Double(text) else { throw MathError() }
            return value
        }

        private mutating func parseIdentifier() throws -> Double {
            var name = ""
            while pos < chars.count, chars[pos].isLetter {
                name.append(chars[pos])
                pos += 1
            }

            switch name.lowercased() {
            case "π", "pi":
                return Double.pi
            case "e":
                return exp(1.0)
            case "sin", "cos", "tan", "ln", "log", "sqrt":
                skipSpaces()
                guard match("(") else { throw MathError() }
                let argument = try parseExpression()
                skipSpaces()
                guard match(")") else { throw MathError() }
                return try applyFunction(name.lowercased(), argument)
            default:
                throw MathError()
            }
        }

        private func applyFunction(_ name: String, _ value: Double) throws -> Double {
            switch name {
            case "sin":
                return sin(radians(value))
            case "cos":
                return cos(radians(value))
            case "tan":
                let result = tan(radians(value))
                if abs(result) > 1e12 { throw MathError() }
                return result
            case "ln":
                if value <= 0 { throw MathError() }
                return log(value)
            case "log":
                if value <= 0 { throw MathError() }
                return log10(value)
            case "sqrt":
                if value < 0 { throw MathError() }
                return sqrt(value)
            default:
                throw MathError()
            }
        }

        private func radians(_ value: Double) -> Double {
            degreeMode ? value * Double.pi / 180 : value
        }

        private func factorialOf(_ value: Double) throws -> Double {
            guard value >= 0, value == value.rounded(), value <= 170 else { throw MathError() }
            var result = 1.0
            if value >= 2 {
                for i in 2...Int(value) { result *= Double(i) }
            }
            return result
        }

        // MARK: 扫描辅助

        private mutating func skipSpaces() {
            while pos < chars.count, chars[pos] == " " { pos += 1 }
        }

        private mutating func match(_ symbol: String) -> Bool {
            let target = Array(symbol)
            guard pos + target.count <= chars.count else { return false }
            for i in 0..<target.count where chars[pos + i] != target[i] {
                return false
            }
            pos += target.count
            return true
        }

        private func startsPrimary() -> Bool {
            guard pos < chars.count else { return false }
            let c = chars[pos]
            return c.isNumber || c == "." || c == "(" || c == "π" || c == "√" || c.isLetter
        }
    }
}
