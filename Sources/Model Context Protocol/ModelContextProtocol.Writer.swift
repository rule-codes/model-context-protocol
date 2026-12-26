internal import Cardinal
internal import IETF_RFC_8259
internal import JSON_RPC

extension ModelContextProtocol {
    struct Writer {
        let version: ModelContextProtocol.Version
        private var members: [(key: String, value: IETF.RFC.`8259`.Value)] = []

        init(in version: ModelContextProtocol.Version) {
            self.version = version
            self.members.reserveCapacity(8)
        }
    }
}

extension ModelContextProtocol.Writer {
    mutating func put(_ key: String, _ value: IETF.RFC.`8259`.Value?) {
        if let value { members.append((key, value)) }
    }

    mutating func string(_ key: String, _ string: String?) {
        if let string { members.append((key, .string(string))) }
    }

    mutating func bool(_ key: String, _ bool: Bool?) {
        if let bool { members.append((key, .bool(bool))) }
    }

    mutating func int(_ key: String, _ int: Int?) {
        if let int { members.append((key, .number(IETF.RFC.`8259`.Number(int)))) }
    }

    mutating func cardinal(_ key: String, _ cardinal: Cardinal?) {
        if let cardinal { members.append((key, .number(IETF.RFC.`8259`.Number(UInt(cardinal))))) }
    }

    mutating func duration(_ key: String, _ duration: Duration?) {
        int(key, duration.map { Int(clamping: $0.attoseconds / 1_000_000_000_000_000) })
    }

    mutating func double(_ key: String, _ double: Double?) {
        guard let double else { return }
        if let int = Int(exactly: double) {
            self.int(key, int)
        } else if let number = IETF.RFC.`8259`.Number(double) {
            members.append((key, .number(number)))
        }
    }

    mutating func object(_ key: String, _ object: IETF.RFC.`8259`.Object?) {
        if let object { members.append((key, .object(object))) }
    }

    mutating func strings(_ key: String, _ strings: [String]?) {
        if let strings {
            members.append((key, .array(IETF.RFC.`8259`.Array(strings.map(IETF.RFC.`8259`.Value.string)))))
        }
    }

    mutating func node<T: ModelContextProtocol.Representable>(
        _ key: String,
        _ node: T?
    ) throws(JSON_RPC::JSONRPC.Error) {
        if let node { members.append((key, try node.value(in: version))) }
    }

    mutating func nodes<T: ModelContextProtocol.Representable>(
        _ key: String,
        _ nodes: [T]?
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard let nodes else { return }
        var values: [IETF.RFC.`8259`.Value] = []
        values.reserveCapacity(nodes.count)
        for node in nodes {
            values.append(try node.value(in: version))
        }
        members.append((key, .array(IETF.RFC.`8259`.Array(values))))
    }

    mutating func map<T: ModelContextProtocol.Representable>(
        _ key: String,
        _ map: [String: T]?
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard let map else { return }
        var values: [(key: String, value: IETF.RFC.`8259`.Value)] = []
        values.reserveCapacity(map.count)
        for (name, node) in map {
            values.append((name, try node.value(in: version)))
        }
        values.sort { $0.key < $1.key }
        members.append((key, .object(IETF.RFC.`8259`.Object(values))))
    }

    func require(
        _ first: ModelContextProtocol.Version,
        _ what: String
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard version >= first else {
            throw ModelContextProtocol.Reader.invalid("\(what) is not in revision \(version)")
        }
    }

    func require(only revision: ModelContextProtocol.Version, _ what: String) throws(JSON_RPC::JSONRPC.Error) {
        guard version == revision else {
            throw ModelContextProtocol.Reader.invalid("\(what) is not in revision \(version)")
        }
    }

    func value(keeping other: IETF.RFC.`8259`.Object) -> IETF.RFC.`8259`.Value {
        guard !other.isEmpty else { return .object(IETF.RFC.`8259`.Object(members)) }
        var all = members
        all.reserveCapacity(members.count + other.count)
        for member in other where !members.contains(where: { $0.key == member.key }) {
            all.append(member)
        }
        return .object(IETF.RFC.`8259`.Object(all))
    }
}
