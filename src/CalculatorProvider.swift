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

import Cocoa

struct Calculation {
    let result: String
}

class CalculatorProvider: ListProvider, QueryListProvider {
    let wrapped: ListProvider & QueryListProvider
    private let settings: CalculatorSettings
    private let pasteboard: NSPasteboard

    init(wrapping wrapped: ListProvider & QueryListProvider,
         settings: CalculatorSettings = CalculatorSettings(),
         pasteboard: NSPasteboard = .general) {
        self.wrapped = wrapped
        self.settings = settings
        self.pasteboard = pasteboard
    }

    func items(for query: String) -> QueryItems {
        let input = query.trimmingCharacters(in: .whitespaces)
        guard settings.enabled, input.hasSuffix("="),
              let result = Calculator.result(for: String(input.dropLast())) else {
            return wrapped.items(for: query)
        }
        return QueryItems(items: [ListItem(name: result, data: Calculation(result: result))])
    }

    func get() -> [ListItem] {
        wrapped.get()
    }

    func doAction(item: ListItem) {
        doAction(item: item, action: .open)
    }

    func doAction(item: ListItem, action: ItemAction) {
        guard let calculation = item.data as? Calculation else {
            wrapped.doAction(item: item, action: action)
            return
        }
        pasteboard.clearContents()
        pasteboard.setString(calculation.result, forType: .string)
    }

    func doAction(input: String) {
        wrapped.doAction(input: input)
    }

    func cancel() {
        wrapped.cancel()
    }
}
