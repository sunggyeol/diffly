import Foundation

enum JSONDiffError: LocalizedError {
    case invalidUTF8
    case parseFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidUTF8:
            return "Invalid UTF-8 input."
        case .parseFailed(let message):
            return message
        }
    }
}

indirect enum JSONValue: Equatable {
    case object([String: JSONValue])
    case array([JSONValue])
    case string(String)
    case number(Double)
    case bool(Bool)
    case null

    var typeDescription: String {
        switch self {
        case .object: "object"
        case .array: "array"
        case .string: "string"
        case .number: "number"
        case .bool: "bool"
        case .null: "null"
        }
    }

    var displayValue: String {
        switch self {
        case .object(let object):
            return "{\(object.count) keys}"
        case .array(let array):
            return "[\(array.count) items]"
        case .string(let value):
            return "\"\(value)\""
        case .number(let value):
            return value.formatted()
        case .bool(let value):
            return value ? "true" : "false"
        case .null:
            return "null"
        }
    }
}

actor JSONDiffService {
    func diff(leftText: String, rightText: String) throws -> [JSONNodeDiff] {
        let left = try parseJSON(text: leftText)
        let right = try parseJSON(text: rightText)

        var nodes: [JSONNodeDiff] = []
        diff(left: left, right: right, path: "$", output: &nodes)
        return nodes
    }

    func formatted(text: String) throws -> String {
        let value = try parseJSON(text: text)
        return try format(value: value)
    }

    private func parseJSON(text: String) throws -> JSONValue {
        guard let data = text.data(using: .utf8) else {
            throw JSONDiffError.invalidUTF8
        }

        do {
            let object = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
            return try buildValue(object)
        } catch {
            throw JSONDiffError.parseFailed(error.localizedDescription)
        }
    }

    private func format(value: JSONValue) throws -> String {
        let object = makeFoundationValue(value)
        let data = try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
        return String(decoding: data, as: UTF8.self)
    }

    private func buildValue(_ raw: Any) throws -> JSONValue {
        switch raw {
        case let dict as [String: Any]:
            var mapped: [String: JSONValue] = [:]
            for key in dict.keys {
                if let rawValue = dict[key] {
                    mapped[key] = try buildValue(rawValue)
                }
            }
            return .object(mapped)
        case let array as [Any]:
            return .array(try array.map(buildValue))
        case let string as String:
            return .string(string)
        case let number as NSNumber:
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                return .bool(number.boolValue)
            }
            return .number(number.doubleValue)
        case _ as NSNull:
            return .null
        default:
            throw JSONDiffError.parseFailed("Unsupported JSON node: \(type(of: raw))")
        }
    }

    private func makeFoundationValue(_ value: JSONValue) -> Any {
        switch value {
        case .object(let object):
            var result: [String: Any] = [:]
            for key in object.keys {
                result[key] = makeFoundationValue(object[key]!)
            }
            return result
        case .array(let array):
            return array.map(makeFoundationValue)
        case .string(let text):
            return text
        case .number(let number):
            return number
        case .bool(let boolean):
            return boolean
        case .null:
            return NSNull()
        }
    }

    private func diff(left: JSONValue, right: JSONValue, path: String, output: inout [JSONNodeDiff]) {
        switch (left, right) {
        case (.object(let leftObj), .object(let rightObj)):
            let keys = Set(leftObj.keys).union(rightObj.keys).sorted()
            for key in keys {
                let nextPath = "\(path).\(key)"
                let leftValue = leftObj[key]
                let rightValue = rightObj[key]

                if let leftValue, let rightValue {
                    diff(left: leftValue, right: rightValue, path: nextPath, output: &output)
                } else if let leftValue {
                    output.append(
                        JSONNodeDiff(
                            path: nextPath,
                            kind: .removed,
                            leftValue: leftValue.displayValue,
                            rightValue: ""
                        )
                    )
                } else if let rightValue {
                    output.append(
                        JSONNodeDiff(
                            path: nextPath,
                            kind: .added,
                            leftValue: "",
                            rightValue: rightValue.displayValue
                        )
                    )
                }
            }
        case (.array(let leftArray), .array(let rightArray)):
            let count = max(leftArray.count, rightArray.count)
            for index in 0..<count {
                let nextPath = "\(path)[\(index)]"
                let leftValue = index < leftArray.count ? leftArray[index] : nil
                let rightValue = index < rightArray.count ? rightArray[index] : nil

                if let leftValue, let rightValue {
                    diff(left: leftValue, right: rightValue, path: nextPath, output: &output)
                } else if let leftValue {
                    output.append(
                        JSONNodeDiff(
                            path: nextPath,
                            kind: .removed,
                            leftValue: leftValue.displayValue,
                            rightValue: ""
                        )
                    )
                } else if let rightValue {
                    output.append(
                        JSONNodeDiff(
                            path: nextPath,
                            kind: .added,
                            leftValue: "",
                            rightValue: rightValue.displayValue
                        )
                    )
                }
            }
        default:
            if left.typeDescription != right.typeDescription {
                output.append(
                    JSONNodeDiff(
                        path: path,
                        kind: .changedType,
                        leftValue: left.displayValue,
                        rightValue: right.displayValue
                    )
                )
            } else if left != right {
                output.append(
                    JSONNodeDiff(
                        path: path,
                        kind: .changedValue,
                        leftValue: left.displayValue,
                        rightValue: right.displayValue
                    )
                )
            }
        }
    }
}
