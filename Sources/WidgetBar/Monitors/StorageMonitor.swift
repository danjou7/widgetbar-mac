import Foundation

final class StorageMonitor: Sendable {
    func sample() -> [VolumeInfo] {
        let keys: Set<URLResourceKey> = [
            .volumeNameKey,
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey,
            .volumeIsInternalKey,
            .volumeIsRemovableKey,
            .volumeIsBrowsableKey
        ]

        guard let urls = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: Array(keys),
            options: [.skipHiddenVolumes]
        ) else {
            return []
        }

        var volumes: [VolumeInfo] = []
        var seenPaths = Set<String>()

        for url in urls {
            let path = url.path
            guard !seenPaths.contains(path) else { continue }
            guard let values = try? url.resourceValues(forKeys: keys) else { continue }

            // Skip non-browsable system snapshots/volumes except root "/"
            if path != "/", values.volumeIsBrowsable == false {
                continue
            }

            guard let total = values.volumeTotalCapacity, total > 0 else { continue }
            let available: Int64
            if let important = values.volumeAvailableCapacityForImportantUsage, important >= 0 {
                available = important
            } else if let basic = values.volumeAvailableCapacity, basic >= 0 {
                available = Int64(basic)
            } else {
                available = 0
            }

            let name = values.volumeName ?? (path == "/" ? "Macintosh HD" : url.lastPathComponent)
            let isInternal = values.volumeIsInternal ?? (path == "/")
            let isRemovable = values.volumeIsRemovable ?? !isInternal

            seenPaths.insert(path)
            volumes.append(VolumeInfo(
                id: path,
                name: name,
                mountPath: path,
                totalBytes: Int64(total),
                availableBytes: available,
                isInternal: isInternal,
                isRemovable: isRemovable
            ))
        }

        // Put root Macintosh HD first, then internal, then external sorted by name
        volumes.sort { lhs, rhs in
            if lhs.mountPath == "/" { return true }
            if rhs.mountPath == "/" { return false }
            if lhs.isInternal != rhs.isInternal { return lhs.isInternal }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }

        return volumes
    }
}
