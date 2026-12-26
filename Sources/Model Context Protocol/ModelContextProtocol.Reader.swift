internal import Cardinal
internal import IETF_RFC_3339
internal import IETF_RFC_3986
internal import IETF_RFC_6838
internal import IETF_RFC_8259
internal import JSON_RPC

extension ModelContextProtocol {
    struct Reader {
        let version: ModelContextProtocol.Version
        private var rest: [(key: String, value: IETF.RFC.`8259`.Value)]

        init(
            _ value: IETF.RFC.`8259`.Value,
            in version: ModelContextProtocol.Version
        ) throws(JSON_RPC::JSONRPC.Error) {
            guard let object = value.object else { throw Self.invalid("expected an object") }
            self.version = version
            self.rest = .init(object)
        }
    }
}

extension ModelContextProtocol.Reader {
    static func invalid(_ message: String) -> JSON_RPC::JSONRPC.Error {
        JSON_RPC::JSONRPC.Error(code: .invalidParams, message: message)
    }

    var other: IETF.RFC.`8259`.Object {
        IETF.RFC.`8259`.Object(rest)
    }

    mutating func take(_ key: String) -> IETF.RFC.`8259`.Value? {
        guard let index = rest.firstIndex(where: { $0.key == key }) else { return nil }
        return rest.remove(at: index).value
    }

    mutating func optional<T>(
        _ key: String,
        _ read: (IETF.RFC.`8259`.Value) -> T?
    ) throws(JSON_RPC::JSONRPC.Error) -> T? {
        guard let value = take(key) else { return nil }
        guard let result = read(value) else { throw Self.invalid("invalid \(key)") }
        return result
    }

    mutating func required<T>(
        _ key: String,
        _ read: (IETF.RFC.`8259`.Value) -> T?
    ) throws(JSON_RPC::JSONRPC.Error) -> T {
        guard let result = try optional(key, read) else { throw Self.invalid("missing \(key)") }
        return result
    }

    mutating func string(_ key: String) throws(JSON_RPC::JSONRPC.Error) -> String {
        try required(key, \.string)
    }

    mutating func string(ifPresent key: String) throws(JSON_RPC::JSONRPC.Error) -> String? {
        try optional(key, \.string)
    }

    mutating func parsed<T, E: Swift::Error>(
        ifPresent key: String,
        _ parse: (String) throws(E) -> T
    ) throws(JSON_RPC::JSONRPC.Error) -> T? {
        guard let text = try string(ifPresent: key) else { return nil }
        do throws(E) {
            return try parse(text)
        } catch {
            throw Self.invalid("invalid \(key)")
        }
    }

    mutating func uri(ifPresent key: String) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`3986`.URI? {
        try parsed(ifPresent: key) { text throws(IETF.RFC.`3986`.Error) in try IETF.RFC.`3986`.URI(text) }
    }

    mutating func uri(_ key: String) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`3986`.URI {
        guard let value = try uri(ifPresent: key) else { throw Self.invalid("missing \(key)") }
        return value
    }

    mutating func mediaType(ifPresent key: String) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`6838`.MediaType? {
        try parsed(ifPresent: key) { text throws(IETF.RFC.`6838`.MediaType.Error) in try IETF.RFC.`6838`.MediaType(text) }
    }

    mutating func mediaType(_ key: String) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`6838`.MediaType {
        guard let value = try mediaType(ifPresent: key) else { throw Self.invalid("missing \(key)") }
        return value
    }

    mutating func dateTime(ifPresent key: String) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`3339`.DateTime? {
        try parsed(ifPresent: key) { text throws(IETF.RFC.`3339`.DateTime.Error) in try IETF.RFC.`3339`.DateTime(text) }
    }

    mutating func dateTime(_ key: String) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`3339`.DateTime {
        guard let value = try dateTime(ifPresent: key) else { throw Self.invalid("missing \(key)") }
        return value
    }

    mutating func bool(ifPresent key: String) throws(JSON_RPC::JSONRPC.Error) -> Bool? {
        try optional(key, \.bool)
    }

    static func cardinal(_ value: IETF.RFC.`8259`.Value) -> Cardinal? {
        value.number?.int.flatMap(UInt.init(exactly:)).map { Cardinal($0) }
    }

    mutating func cardinal(ifPresent key: String) throws(JSON_RPC::JSONRPC.Error) -> Cardinal? {
        try optional(key, Self.cardinal)
    }

    mutating func int(ifPresent key: String) throws(JSON_RPC::JSONRPC.Error) -> Int? {
        try optional(key) { $0.number?.int }
    }

    mutating func duration(ifPresent key: String) throws(JSON_RPC::JSONRPC.Error) -> Duration? {
        try int(ifPresent: key).map { .milliseconds($0) }
    }

    mutating func double(ifPresent key: String) throws(JSON_RPC::JSONRPC.Error) -> Double? {
        try optional(key) { $0.number?.double }
    }

    mutating func object(ifPresent key: String) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Object? {
        try optional(key, \.object)
    }

    mutating func strings(ifPresent key: String) throws(JSON_RPC::JSONRPC.Error) -> [String]? {
        try optional(key) { value in
            guard let array = value.array else { return nil }
            let strings = array.compactMap(\.string)
            return strings.count == array.count ? strings : nil
        }
    }

    mutating func strings(_ key: String) throws(JSON_RPC::JSONRPC.Error) -> [String] {
        guard let strings = try strings(ifPresent: key) else { throw Self.invalid("missing \(key)") }
        return strings
    }

    mutating func constant(_ key: String, _ expected: String) throws(JSON_RPC::JSONRPC.Error) {
        guard try string(key) == expected else { throw Self.invalid("\(key) is not \(expected)") }
    }

    mutating func node<T: ModelContextProtocol.Representable>(
        _ key: String
    ) throws(JSON_RPC::JSONRPC.Error) -> T {
        guard let value = take(key) else { throw Self.invalid("missing \(key)") }
        return try T(value, in: version)
    }

    mutating func node<T: ModelContextProtocol.Representable>(
        ifPresent key: String
    ) throws(JSON_RPC::JSONRPC.Error) -> T? {
        guard let value = take(key) else { return nil }
        return try T(value, in: version)
    }

    mutating func nodes<T: ModelContextProtocol.Representable>(
        _ key: String
    ) throws(JSON_RPC::JSONRPC.Error) -> [T] {
        guard let nodes: [T] = try nodes(ifPresent: key) else { throw Self.invalid("missing \(key)") }
        return nodes
    }

    mutating func nodes<T: ModelContextProtocol.Representable>(
        ifPresent key: String
    ) throws(JSON_RPC::JSONRPC.Error) -> [T]? {
        guard let array = try optional(key, \.array) else { return nil }
        var nodes: [T] = []
        nodes.reserveCapacity(array.count)
        for element in array {
            nodes.append(try T(element, in: version))
        }
        return nodes
    }

    mutating func map<T: ModelContextProtocol.Representable>(
        ifPresent key: String
    ) throws(JSON_RPC::JSONRPC.Error) -> [String: T]? {
        guard let object = try object(ifPresent: key) else { return nil }
        var map: [String: T] = [:]
        map.reserveCapacity(object.count)
        for member in object {
            map[member.key] = try T(member.value, in: version)
        }
        return map
    }

    func require(
        _ first: ModelContextProtocol.Version,
        _ what: String
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard version >= first else { throw Self.invalid("\(what) is not in revision \(version)") }
    }

    func require(only revision: ModelContextProtocol.Version, _ what: String) throws(JSON_RPC::JSONRPC.Error) {
        guard version == revision else { throw Self.invalid("\(what) is not in revision \(version)") }
    }
}
