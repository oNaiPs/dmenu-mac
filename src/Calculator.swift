/*
 * Copyright (c) 2026 Jose Pereira <onaips@gmail.com>.
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, version 3.
 *
 * This program is distributed in the hope that it will be useful, but
 * WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU
 * General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program. If not, see <http://www.gnu.org/licenses/>.
 */

import Foundation

struct Calculator {
    private static let maxExpressionLength = 256
    private static let significantDigits = 15

    private let characters: [Character]
    private var position = 0

    static func result(for expression: String) -> String? {
        guard expression.count <= maxExpressionLength else { return nil }
        var calculator = Calculator(expression)
        guard let value = calculator.sum(), calculator.next == nil, !value.isNaN else { return nil }
        return format(value)
    }

    private init(_ expression: String) {
        characters = Array(expression)
        skipWhitespace()
    }

    private mutating func skipWhitespace() {
        position += characters[position...].prefix(while: \.isWhitespace).count
    }

    private var next: Character? {
        position < characters.count ? characters[position] : nil
    }

    private mutating func consume(_ character: Character) -> Bool {
        guard next == character else { return false }
        position += 1
        skipWhitespace()
        return true
    }

    private mutating func consumeOperator(_ operators: Set<Character>) -> Character? {
        guard let character = next, operators.contains(character), consume(character) else { return nil }
        return character
    }

    private mutating func sum() -> Decimal? {
        guard var total = product() else { return nil }
        while let symbol = consumeOperator(["+", "-"]) {
            guard let value = product() else { return nil }
            total = symbol == "+" ? total + value : total - value
        }
        return total
    }

    private mutating func product() -> Decimal? {
        guard var total = factor() else { return nil }
        while let symbol = consumeOperator(["*", "/"]) {
            guard let value = factor() else { return nil }
            if symbol == "/" && value.isZero { return nil }
            total = symbol == "*" ? total * value : total / value
        }
        return total
    }

    private mutating func factor() -> Decimal? {
        if consume("-") {
            return factor().map { 0 - $0 }
        }
        if consume("(") {
            guard let value = sum(), consume(")") else { return nil }
            return value
        }
        return number()
    }

    private mutating func number() -> Decimal? {
        let literal = characters[position...].prefix { ($0.isASCII && $0.isNumber) || $0 == "." }
        position += literal.count
        skipWhitespace()
        guard literal.contains(where: \.isNumber), literal.filter({ $0 == "." }).count <= 1 else { return nil }
        return Decimal(string: String(literal))
    }

    private static func format(_ value: Decimal) -> String {
        let integerDigits = value.significand.description.count + value.exponent
        var source = value
        var rounded = Decimal()
        NSDecimalRound(&rounded, &source, max(0, significantDigits - integerDigits), .plain)
        return rounded.description
    }
}
