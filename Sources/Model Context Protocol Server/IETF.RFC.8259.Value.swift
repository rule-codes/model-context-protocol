import IETF_RFC_8259

extension IETF.RFC.`8259`.Value {
    func marked(_ key: String, _ mark: Self) -> Self {
        guard var object else { return self }
        var meta = object["_meta"]?.object ?? IETF.RFC.`8259`.Object()
        guard meta[key] == nil else { return self }
        meta[key] = mark
        object["_meta"] = .object(meta)
        return .object(object)
    }
}
