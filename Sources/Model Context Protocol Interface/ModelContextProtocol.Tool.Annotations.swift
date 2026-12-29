#if Interface
    import Model_Context_Protocol
    import Operation

    extension ModelContextProtocol.Tool.Annotations {
        init?<Head>(of operation: Head.Type, over described: Self?) {
            let isSafe = operation is any Operation::Operation.Safe.Type
            guard isSafe || operation is any Operation::Operation.Idempotent.Type else {
                guard let described else { return nil }
                self = described
                return
            }
            self = described ?? Self()
            self.readOnlyHint = isSafe
            self.idempotentHint = true
        }
    }
#endif
